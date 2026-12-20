const express = require('express');
const { requireAuth, requireRole, requireVendorCafe } = require('../middleware/auth');
const { canTransition, fetchOrder, fetchOrders } = require('../services/orderService');
const { withTransaction } = require('../utils/transaction');
const {
  MENU_CATEGORIES,
  ORDER_STATUSES,
  ValidationError,
  requirePositiveInt,
  requirePrice,
  requireText,
  requireUuid,
} = require('../utils/validation');

const FLAG_FIELDS = [
  ['is_in_stock', 'is_available'],
  ['is_vegan', 'is_vegan'],
  ['is_vegetarian', 'is_vegetarian'],
  ['is_halal', 'is_halal'],
  ['is_gluten_free', 'is_gluten_free'],
  ['is_organic', 'is_organic'],
  ['is_plastic_free', 'is_plastic_free'],
];

function formatVendorItem(row) {
  return {
    id: row.id,
    cafe_id: row.cafe_id,
    name: row.name,
    description: row.description,
    price_lkr: Number(row.price_lkr),
    category: row.category,
    is_in_stock: Boolean(row.is_available),
    is_vegan: Boolean(row.is_vegan),
    is_vegetarian: Boolean(row.is_vegetarian),
    is_halal: Boolean(row.is_halal),
    is_gluten_free: Boolean(row.is_gluten_free),
    is_organic: Boolean(row.is_organic),
    is_plastic_free: Boolean(row.is_plastic_free),
  };
}

function parseMenuItem(body, current) {
  const pick = (key) => (body[key] !== undefined ? body[key] : undefined);
  const category = pick('category') ?? current?.category ?? 'coffee';
  if (!MENU_CATEGORIES.includes(category)) {
    throw new ValidationError(`category must be one of: ${MENU_CATEGORIES.join(', ')}.`);
  }

  const item = {
    name: requireText(pick('name') ?? current?.name, 'Item name', { min: 2, max: 100 }),
    description: pick('description') !== undefined
      ? requireText(String(body.description ?? ''), 'Description', { min: 0, max: 300 })
      : current?.description ?? '',
    price_lkr: requirePrice(pick('price_lkr') ?? current?.price_lkr),
    category,
  };
  for (const [apiKey, column] of FLAG_FIELDS) {
    const fallback = current ? Boolean(current[column]) : apiKey === 'is_in_stock';
    item[column] = body[apiKey] !== undefined ? body[apiKey] === true : fallback;
  }
  return item;
}

module.exports = function createVendorRouter(db) {
  const router = express.Router();
  router.use(requireAuth, requireRole('vendor_admin'), requireVendorCafe(db));

  router.get('/menu-items', async (req, res, next) => {
    try {
      const { rows } = await db.query(
        'SELECT * FROM fortbite.menu_items WHERE cafe_id = $1 ORDER BY category, lower(name), id',
        [req.user.cafe_id]
      );
      return res.status(200).json({ data: rows.map(formatVendorItem) });
    } catch (err) {
      return next(err);
    }
  });

  router.post('/menu-items', async (req, res, next) => {
    try {
      const item = parseMenuItem(req.body);
      const columns = ['cafe_id', ...Object.keys(item)];
      const placeholders = columns.map((_, index) => `$${index + 1}`).join(', ');
      const { rows } = await db.query(
        `INSERT INTO fortbite.menu_items (${columns.join(', ')}) VALUES (${placeholders}) RETURNING *`,
        [req.user.cafe_id, ...Object.values(item)]
      );
      return res.status(201).json({ data: formatVendorItem(rows[0]) });
    } catch (err) {
      return next(err);
    }
  });

  router.put('/menu-items/:id', async (req, res, next) => {
    try {
      const id = requirePositiveInt(req.params.id, 'Menu item ID');
      // Locked because partial updates merge with the current row.
      const updated = await withTransaction(db, async (client) => {
        const { rows: currentRows } = await client.query(
          'SELECT * FROM fortbite.menu_items WHERE id = $1 AND cafe_id = $2 FOR UPDATE',
          [id, req.user.cafe_id]
        );
        if (currentRows.length === 0) return null;

        const item = parseMenuItem(req.body, currentRows[0]);
        const assignments = Object.keys(item)
          .map((column, index) => `${column} = $${index + 3}`)
          .join(', ');
        const { rows } = await client.query(
          `UPDATE fortbite.menu_items SET ${assignments} WHERE id = $1 AND cafe_id = $2 RETURNING *`,
          [id, req.user.cafe_id, ...Object.values(item)]
        );
        return rows[0];
      });
      if (!updated) return res.status(404).json({ message: 'Menu item not found.' });
      return res.status(200).json({ data: formatVendorItem(updated) });
    } catch (err) {
      return next(err);
    }
  });

  router.delete('/menu-items/:id', async (req, res, next) => {
    try {
      const id = requirePositiveInt(req.params.id, 'Menu item ID');
      const { rowCount } = await db.query(
        'DELETE FROM fortbite.menu_items WHERE id = $1 AND cafe_id = $2',
        [id, req.user.cafe_id]
      );
      if (rowCount === 0) return res.status(404).json({ message: 'Menu item not found.' });
      return res.status(200).json({ message: 'Menu item deleted.' });
    } catch (err) {
      return next(err);
    }
  });

  router.get('/orders', async (req, res, next) => {
    try {
      const status = req.query.status;
      if (status && !ORDER_STATUSES.includes(status)) {
        throw new ValidationError('Unknown order status filter.');
      }
      const data = status
        ? await fetchOrders(db, 'cafe_id = $1 AND status = $2', [req.user.cafe_id, status])
        : await fetchOrders(db, 'cafe_id = $1', [req.user.cafe_id]);
      return res.status(200).json({ data });
    } catch (err) {
      return next(err);
    }
  });

  router.patch('/orders/:orderUuid/status', async (req, res, next) => {
    try {
      const orderUuid = requireUuid(req.params.orderUuid);
      const nextStatus = req.body.status;
      if (!ORDER_STATUSES.includes(nextStatus)) {
        throw new ValidationError('Unknown order status.');
      }

      const order = await fetchOrder(db, orderUuid);
      if (!order || order.cafe_id !== req.user.cafe_id) {
        return res.status(404).json({ message: 'Order not found.' });
      }
      if (!canTransition(order.status, nextStatus)) {
        return res.status(409).json({
          message: `Cannot move an order from ${order.status} to ${nextStatus}.`,
          data: order,
        });
      }

      // Applies only if nobody changed the status since it was read above.
      const { rowCount } = await db.query(
        `UPDATE fortbite.orders SET status = $1
         WHERE order_uuid = $2 AND cafe_id = $3 AND status = $4`,
        [nextStatus, orderUuid, req.user.cafe_id, order.status]
      );
      const latest = await fetchOrder(db, orderUuid);
      if (rowCount === 0) {
        return res.status(409).json({
          message: `Cannot move an order from ${latest?.status ?? order.status} to ${nextStatus}.`,
          data: latest,
        });
      }
      return res.status(200).json({ data: latest });
    } catch (err) {
      return next(err);
    }
  });

  return router;
};
