const {
  ValidationError,
  optionalText,
  orderTotal,
  requireOrderItems,
  requirePositiveInt,
  requireUuid,
  toMysqlDate,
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
  const [orders] = await db.query(
    `SELECT * FROM orders WHERE ${whereSql} ORDER BY created_at DESC LIMIT 200`,
    params
  );
  if (orders.length === 0) return [];

  const [items] = await db.query('SELECT * FROM order_items WHERE order_uuid IN (?)', [
    orders.map((o) => o.order_uuid),
  ]);
  const itemsByOrder = new Map();
  for (const item of items) {
    if (!itemsByOrder.has(item.order_uuid)) itemsByOrder.set(item.order_uuid, []);
    itemsByOrder.get(item.order_uuid).push(item);
  }
  return orders.map((order) => formatOrder(order, itemsByOrder.get(order.order_uuid) || []));
}

async function fetchOrder(db, orderUuid) {
  const [order] = await fetchOrders(db, 'order_uuid = ?', [orderUuid]);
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
    created_at: toMysqlDate(raw.created_at ?? raw.createdAt),
  };
}

async function assertItemsBelongToCafe(connection, cafeId, items) {
  const ids = [...new Set(items.map((i) => i.menu_item_id))];
  const [rows] = await connection.query(
    'SELECT id FROM menu_items WHERE cafe_id = ? AND id IN (?)',
    [cafeId, ids]
  );
  if (rows.length !== ids.length) {
    throw new ValidationError('One or more items are no longer on this cafe menu.');
  }
}

async function replaceItems(connection, orderUuid, items) {
  await connection.query('DELETE FROM order_items WHERE order_uuid = ?', [orderUuid]);
  for (const item of items) {
    await connection.query(
      `INSERT INTO order_items (order_uuid, menu_item_id, name, unit_price_lkr, quantity, note)
       VALUES (?, ?, ?, ?, ?, ?)`,
      [orderUuid, item.menu_item_id, item.name, item.unit_price_lkr, item.quantity, item.note]
    );
  }
}

/**
 * Applies one offline-queued order using a server-wins conflict policy:
 * a client edit is accepted only while the server copy is still pending.
 */
async function applySyncedOrder(connection, userId, raw) {
  const order = parseIncomingOrder(raw);
  const [existingRows] = await connection.query(
    'SELECT user_id, status FROM orders WHERE order_uuid = ? FOR UPDATE',
    [order.order_uuid]
  );
  const existing = existingRows[0];

  if (existing && String(existing.user_id) !== String(userId)) {
    return { order_uuid: order.order_uuid, result: 'rejected' };
  }

  if (!existing) {
    if (order.status === 'cancelled') {
      return { order_uuid: order.order_uuid, result: 'discarded' };
    }
    const [cafes] = await connection.query('SELECT name FROM cafes WHERE id = ? LIMIT 1', [
      order.cafe_id,
    ]);
    if (cafes.length === 0) throw new ValidationError('Cafe not found for queued order.');
    await assertItemsBelongToCafe(connection, order.cafe_id, order.items);

    await connection.query(
      `INSERT INTO orders
        (order_uuid, user_id, cafe_id, cafe_name, total_amount, status, is_synced, table_number, pickup_note, created_at)
       VALUES (?, ?, ?, ?, ?, 'pending', TRUE, ?, ?, ?)`,
      [
        order.order_uuid,
        String(userId),
        order.cafe_id,
        cafes[0].name,
        orderTotal(order.items),
        order.table_number,
        order.pickup_note,
        order.created_at,
      ]
    );
    await replaceItems(connection, order.order_uuid, order.items);
    return { order_uuid: order.order_uuid, result: 'created' };
  }

  if (existing.status !== 'pending') {
    return { order_uuid: order.order_uuid, result: 'conflict' };
  }

  if (order.status === 'cancelled') {
    await connection.query("UPDATE orders SET status = 'cancelled' WHERE order_uuid = ?", [
      order.order_uuid,
    ]);
    return { order_uuid: order.order_uuid, result: 'cancelled' };
  }

  await assertItemsBelongToCafe(connection, order.cafe_id, order.items);
  await connection.query(
    'UPDATE orders SET total_amount = ?, table_number = ?, pickup_note = ? WHERE order_uuid = ?',
    [orderTotal(order.items), order.table_number, order.pickup_note, order.order_uuid]
  );
  await replaceItems(connection, order.order_uuid, order.items);
  return { order_uuid: order.order_uuid, result: 'updated' };
}

function canTransition(from, to) {
  return (STATUS_TRANSITIONS[from] || []).includes(to);
}

module.exports = {
  STATUS_TRANSITIONS,
  applySyncedOrder,
  canTransition,
  fetchOrder,
  fetchOrders,
  parseIncomingOrder,
};
