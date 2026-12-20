const { isBadInput } = require('../utils/dbErrors');
const {
  ValidationError,
  optionalText,
  orderTotal,
  requireOrderItems,
  requirePositiveInt,
  requireUuid,
  toTimestamp,
} = require('../utils/validation');

const STATUS_TRANSITIONS = {
  pending: ['preparing', 'cancelled'],
  preparing: ['ready', 'cancelled'],
  ready: ['completed'],
  completed: [],
  cancelled: [],
};

function formatOrder(order, items) {
  return {
    order_uuid: order.order_uuid,
    user_id: String(order.user_id),
    cafe_id: order.cafe_id,
    cafe_name: order.cafe_name,
    total_amount: Number(order.total_amount),
    status: order.status,
    is_synced: true,
    table_number: order.table_number,
    pickup_note: order.pickup_note,
    created_at: new Date(order.created_at).toISOString(),
    items: items.map((item) => ({
      menu_item_id: item.menu_item_id,
      name: item.name,
      unit_price_lkr: Number(item.unit_price_lkr),
      quantity: item.quantity,
      note: item.note,
    })),
  };
}

async function fetchOrders(db, whereSql, params) {
  const { rows: orders } = await db.query(
    `SELECT * FROM fortbite.orders WHERE ${whereSql} ORDER BY created_at DESC, id DESC LIMIT 200`,
    params
  );
  if (orders.length === 0) return [];

  const { rows: items } = await db.query(
    'SELECT * FROM fortbite.order_items WHERE order_uuid = ANY($1::uuid[]) ORDER BY id',
    [orders.map((o) => o.order_uuid)]
  );
  const itemsByOrder = new Map();
  for (const item of items) {
    if (!itemsByOrder.has(item.order_uuid)) itemsByOrder.set(item.order_uuid, []);
    itemsByOrder.get(item.order_uuid).push(item);
  }
  return orders.map((order) => formatOrder(order, itemsByOrder.get(order.order_uuid) || []));
}

async function fetchOrder(db, orderUuid) {
  const [order] = await fetchOrders(db, 'order_uuid = $1', [orderUuid]);
  return order || null;
}

function parseIncomingOrder(raw) {
  return {
    order_uuid: requireUuid(raw.order_uuid ?? raw.orderUuid),
    cafe_id: requirePositiveInt(raw.cafe_id ?? raw.cafeId, 'cafe_id'),
    items: requireOrderItems(raw.items),
    status: raw.status === 'cancelled' ? 'cancelled' : 'pending',
    table_number: optionalText(raw.table_number ?? raw.tableNumber, 'Table number', 40),
    pickup_note: optionalText(raw.pickup_note ?? raw.pickupNote, 'Pickup note', 140),
    created_at: toTimestamp(raw.created_at ?? raw.createdAt),
  };
}

/**
 * Replaces client-supplied names and prices with trusted ones. Lines already on
 * the order keep the price the customer agreed to; new lines use today's menu.
 */
async function priceOrder(client, cafeId, items, orderUuid = null) {
  const ids = [...new Set(items.map((i) => i.menu_item_id))];
  const { rows } = await client.query(
    `SELECT cafe.name AS cafe_name, menu.id,
            coalesce(agreed.name, menu.name) AS name,
            coalesce(agreed.unit_price_lkr, menu.price_lkr) AS price_lkr
     FROM fortbite.cafes cafe
     LEFT JOIN fortbite.menu_items menu ON menu.cafe_id = cafe.id AND menu.id = ANY($2::int[])
     LEFT JOIN LATERAL (
       SELECT name, unit_price_lkr FROM fortbite.order_items
       WHERE order_uuid = $3::uuid AND menu_item_id = menu.id ORDER BY id LIMIT 1
     ) agreed ON TRUE
     WHERE cafe.id = $1`,
    [cafeId, ids, orderUuid]
  );
  if (rows.length === 0) throw new ValidationError('Cafe not found for queued order.');
  const trusted = new Map(rows.filter((row) => row.id !== null).map((row) => [row.id, row]));
  if (trusted.size !== ids.length) {
    throw new ValidationError('One or more items are no longer on this cafe menu.');
  }
  return {
    cafeName: rows[0].cafe_name,
    items: items.map((item) => ({
      ...item,
      name: trusted.get(item.menu_item_id).name,
      unit_price_lkr: Number(trusted.get(item.menu_item_id).price_lkr),
    })),
  };
}

/** SQL selecting `items` as rows; parameters start at `$first`. */
function itemRows(items, first) {
  const types = ['int', 'text', 'numeric', 'int', 'text'];
  const arrays = types.map((type, index) => `$${first + index}::${type}[]`).join(', ');
  return {
    sql: `unnest(${arrays}) WITH ORDINALITY AS item (menu_item_id, name, unit_price_lkr, quantity, note, position)`,
    params: ['menu_item_id', 'name', 'unit_price_lkr', 'quantity', 'note'].map((key) =>
      items.map((item) => item[key])
    ),
  };
}

async function lockOrder(client, orderUuid) {
  const { rows } = await client.query(
    'SELECT user_id, cafe_id, status FROM fortbite.orders WHERE order_uuid = $1 FOR UPDATE',
    [orderUuid]
  );
  return rows[0];
}

/**
 * Saves the order and its items in one statement, as every round trip to a hosted
 * database is slow. Returns false if a concurrent retry already inserted the UUID.
 */
async function insertOrder(client, userId, order) {
  const { cafeName, items } = await priceOrder(client, order.cafe_id, order.items);
  const lines = itemRows(items, 9);
  const { rowCount } = await client.query(
    `WITH new_order AS (
       INSERT INTO fortbite.orders
         (order_uuid, user_id, cafe_id, cafe_name, total_amount, status, is_synced, table_number, pickup_note, created_at)
       VALUES ($1, $2, $3, $4, $5, 'pending', TRUE, $6, $7, $8)
       ON CONFLICT (order_uuid) DO NOTHING
       RETURNING order_uuid
     )
     INSERT INTO fortbite.order_items (order_uuid, menu_item_id, name, unit_price_lkr, quantity, note)
     SELECT new_order.order_uuid, item.menu_item_id, item.name, item.unit_price_lkr, item.quantity, item.note
     FROM new_order CROSS JOIN ${lines.sql}
     ORDER BY item.position`,
    [
      order.order_uuid,
      userId,
      order.cafe_id,
      cafeName,
      orderTotal(items),
      order.table_number,
      order.pickup_note,
      order.created_at,
      ...lines.params,
    ]
  );
  return rowCount > 0;
}

async function updateOrder(client, cafeId, order) {
  const { items } = await priceOrder(client, cafeId, order.items, order.order_uuid);
  const lines = itemRows(items, 5);
  await client.query(
    `WITH changed AS (
       UPDATE fortbite.orders SET total_amount = $2, table_number = $3, pickup_note = $4
       WHERE order_uuid = $1
     ), removed AS (
       DELETE FROM fortbite.order_items WHERE order_uuid = $1
     )
     INSERT INTO fortbite.order_items (order_uuid, menu_item_id, name, unit_price_lkr, quantity, note)
     SELECT $1, item.menu_item_id, item.name, item.unit_price_lkr, item.quantity, item.note
     FROM ${lines.sql}
     ORDER BY item.position`,
    [order.order_uuid, orderTotal(items), order.table_number, order.pickup_note, ...lines.params]
  );
}

/**
 * Applies one offline-queued order using a server-wins conflict policy:
 * a client edit is accepted only while the server copy is still pending.
 * Must run inside a transaction; the row lock serialises customer and cafe edits.
 */
async function applySyncedOrder(client, userId, raw) {
  const order = parseIncomingOrder(raw);
  const outcome = (result) => ({ order_uuid: order.order_uuid, result });

  let existing = await lockOrder(client, order.order_uuid);
  if (!existing) {
    if (order.status === 'cancelled') return outcome('discarded');
    if (await insertOrder(client, userId, order)) return outcome('created');
    existing = await lockOrder(client, order.order_uuid);
  }

  if (String(existing.user_id) !== String(userId)) return outcome('rejected');
  if (existing.status !== 'pending') return outcome('conflict');

  if (order.status === 'cancelled') {
    await client.query("UPDATE fortbite.orders SET status = 'cancelled' WHERE order_uuid = $1", [
      order.order_uuid,
    ]);
    return outcome('cancelled');
  }

  await updateOrder(client, existing.cafe_id, order);
  return outcome('updated');
}

/**
 * Applies a batch of queued orders, isolating each in a savepoint so one order
 * that can never be accepted (say, its item left the menu) does not block the
 * rest. Such orders are "rejected" and stay queued on the phone to edit or
 * cancel. Other errors still abort the whole batch, which is safe to retry.
 */
async function applyOrderBatch(client, userId, incoming) {
  // Lock orders in one global sequence so overlapping batches cannot deadlock.
  const sequence = incoming
    .map((raw, index) => ({ raw, index, uuid: String(raw?.order_uuid ?? raw?.orderUuid ?? '').toLowerCase() }))
    .sort((a, b) => (a.uuid < b.uuid ? -1 : Number(a.uuid > b.uuid)));

  const results = new Array(incoming.length);
  await client.query('SAVEPOINT queued_order');
  for (const { raw, index, uuid } of sequence) {
    try {
      results[index] = await applySyncedOrder(client, userId, raw ?? {});
    } catch (err) {
      if (!(err instanceof ValidationError) && !isBadInput(err)) throw err;
      await client.query('ROLLBACK TO SAVEPOINT queued_order');
      const error =
        err instanceof ValidationError
          ? err
          : new ValidationError('The order contains a value that cannot be saved.');
      results[index] = { order_uuid: uuid, result: 'rejected', error };
    }
    await client.query('RELEASE SAVEPOINT queued_order; SAVEPOINT queued_order');
  }
  return results;
}

function canTransition(from, to) {
  return (STATUS_TRANSITIONS[from] || []).includes(to);
}

module.exports = {
  STATUS_TRANSITIONS,
  applyOrderBatch,
  applySyncedOrder,
  canTransition,
  fetchOrder,
  fetchOrders,
  parseIncomingOrder,
};
