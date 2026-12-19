const express = require('express');
const { requireAuth } = require('../middleware/auth');
const { applySyncedOrder, fetchOrder, fetchOrders } = require('../services/orderService');
const { ValidationError, requireUuid } = require('../utils/validation');

async function withTransaction(db, work) {
  const connection = await db.getConnection();
  try {
    await connection.beginTransaction();
    const result = await work(connection);
    await connection.commit();
    return result;
  } catch (err) {
    await connection.rollback();
    throw err;
  } finally {
    connection.release();
  }
}

module.exports = function createOrdersRouter(db) {
  const router = express.Router();
  router.use(requireAuth);

  router.post('/sync', async (req, res, next) => {
    try {
      const incoming = Array.isArray(req.body.orders) ? req.body.orders : [];
      if (incoming.length === 0 || incoming.length > 50) {
        throw new ValidationError('Provide between 1 and 50 orders to sync.');
      }

      const results = await withTransaction(db, async (connection) => {
        const applied = [];
        for (const raw of incoming) {
          applied.push(await applySyncedOrder(connection, req.user.id, raw));
        }
        return applied;
      });

      const withServerCopies = await Promise.all(
        results.map(async (r) => ({
          ...r,
          order: r.result === 'rejected' || r.result === 'discarded'
            ? null
            : await fetchOrder(db, r.order_uuid),
        }))
      );

      return res.status(200).json({
        synced_count: results.filter((r) => r.result !== 'rejected').length,
        results: withServerCopies,
      });
    } catch (err) {
      return next(err);
    }
  });

  router.get('/mine', async (req, res, next) => {
    try {
      const data = await fetchOrders(db, 'user_id = ?', [String(req.user.id)]);
      return res.status(200).json({ data });
    } catch (err) {
      return next(err);
    }
  });

  router.get('/:orderUuid', async (req, res, next) => {
    try {
      const order = await fetchOrder(db, requireUuid(req.params.orderUuid));
      if (!order || order.user_id !== String(req.user.id)) {
        return res.status(404).json({ message: 'Order not found.' });
      }
      return res.status(200).json({ data: order });
    } catch (err) {
      return next(err);
    }
  });

  router.put('/:orderUuid', async (req, res, next) => {
    try {
      const orderUuid = requireUuid(req.params.orderUuid);
      const existing = await fetchOrder(db, orderUuid);
      if (!existing || existing.user_id !== String(req.user.id)) {
        return res.status(404).json({ message: 'Order not found.' });
      }
      if (existing.status !== 'pending') {
        return res.status(409).json({
          message: `The cafe has already started this order (${existing.status}).`,
          data: existing,
        });
      }

      await withTransaction(db, (connection) =>
        applySyncedOrder(connection, req.user.id, {
          ...req.body,
          order_uuid: orderUuid,
          cafe_id: existing.cafe_id,
          created_at: existing.created_at,
        })
      );
      return res.status(200).json({ data: await fetchOrder(db, orderUuid) });
    } catch (err) {
      return next(err);
    }
  });

  router.delete('/:orderUuid', async (req, res, next) => {
    try {
      const orderUuid = requireUuid(req.params.orderUuid);
      const existing = await fetchOrder(db, orderUuid);
      if (!existing || existing.user_id !== String(req.user.id)) {
        return res.status(404).json({ message: 'Order not found.' });
      }
      if (existing.status !== 'pending') {
        return res.status(409).json({
          message: `Orders can only be cancelled before preparation (now ${existing.status}).`,
          data: existing,
        });
      }

      await db.query("UPDATE orders SET status = 'cancelled' WHERE order_uuid = ?", [orderUuid]);
      return res.status(200).json({ message: 'Order cancelled.', data: await fetchOrder(db, orderUuid) });
    } catch (err) {
      return next(err);
    }
  });

  return router;
};
