const express = require('express');
const { requireAuth, requireRole, requireVendorCafe } = require('../middleware/auth');
const { canTransition, fetchOrder, fetchOrders } = require('../services/orderService');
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
  router.use(requireAuth, requireRole('vendor_admin'), requireVendorCafe);

  async function findOwnedItem(req) {
    const id = requirePositiveInt(req.params.id, 'Menu item ID');
    const [rows] = await db.query('SELECT * FROM menu_items WHERE id = ? AND cafe_id = ?', [
      id,
      req.user.cafe_id,
    ]);
    return rows[0] || null;
  }

  router.get('/menu-items', async (req, res, next) => {
    try {
      const [rows] = await db.query(
        'SELECT * FROM menu_items WHERE cafe_id = ? ORDER BY category, name',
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
      const [result] = await db.query(
        `INSERT INTO menu_items (${columns.join(', ')}) VALUES (${columns.map(() => '?').join(', ')})`,
        [req.user.cafe_id, ...Object.values(item)]
      );
      const [rows] = await db.query('SELECT * FROM menu_items WHERE id = ?', [result.insertId]);
      return res.status(201).json({ data: formatVendorItem(rows[0]) });
    } catch (err) {
      return next(err);
    }
  });

  router.put('/menu-items/:id', async (req, res, next) => {
    try {
      const current = await findOwnedItem(req);
      if (!current) return res.status(404).json({ message: 'Menu item not found.' });

      const item = parseMenuItem(req.body, current);
      const assignments = Object.keys(item).map((column) => `${column} = ?`).join(', ');
      await db.query(`UPDATE menu_items SET ${assignments} WHERE id = ?`, [
        ...Object.values(item),
        current.id,
      ]);
      const [rows] = await db.query('SELECT * FROM menu_items WHERE id = ?', [current.id]);
      return res.status(200).json({ data: formatVendorItem(rows[0]) });
    } catch (err) {
      return next(err);
    }
  });

  router.delete('/menu-items/:id', async (req, res, next) => {
    try {
      const current = await findOwnedItem(req);
      if (!current) return res.status(404).json({ message: 'Menu item not found.' });
      await db.query('DELETE FROM menu_items WHERE id = ?', [current.id]);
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
        ? await fetchOrders(db, 'cafe_id = ? AND status = ?', [req.user.cafe_id, status])
        : await fetchOrders(db, 'cafe_id = ?', [req.user.cafe_id]);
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

      await db.query('UPDATE orders SET status = ? WHERE order_uuid = ?', [nextStatus, orderUuid]);
      return res.status(200).json({ data: await fetchOrder(db, orderUuid) });
    } catch (err) {
      return next(err);
    }
  });

  return router;
};
