const express = require('express');
const { requireAuth } = require('../middleware/auth');
const { applySyncedOrder, fetchOrder, fetchOrders } = require('../services/orderService');
const { isForeignKeyViolation } = require('../utils/dbErrors');
const { withTransaction } = require('../utils/transaction');
const { ValidationError, requireUuid } = require('../utils/validation');

module.exports = function createOrdersRouter(db) {
  const router = express.Router();
  router.use(requireAuth);

  router.post('/sync', async (req, res, next) => {
    try {
      const incoming = Array.isArray(req.body.orders) ? req.body.orders : [];
      if (incoming.length === 0 || incoming.length > 50) {
        throw new ValidationError('Provide between 1 and 50 orders to sync.');
      }

      const results = await withTransaction(db, async (client) => {
        // Lock orders in one global sequence so overlapping batches cannot deadlock.
        const sequence = incoming
          .map((raw, index) => ({ raw, index, uuid: requireUuid(raw?.order_uuid ?? raw?.orderUuid) }))
          .sort((a, b) => (a.uuid < b.uuid ? -1 : Number(a.uuid > b.uuid)));
        const applied = new Array(incoming.length);
        for (const { raw, index } of sequence) {
          applied[index] = await applySyncedOrder(client, req.user.id, raw);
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
      // A valid token for an account that no longer exists in this database.
      if (isForeignKeyViolation(err) && err.constraint === 'orders_user_id_fkey') {
        return res.status(401).json({ message: 'Sign in again to continue.' });
      }
      return next(err);
    }
  });

  router.get('/mine', async (req, res, next) => {
    try {
      const data = await fetchOrders(db, 'user_id = $1', [req.user.id]);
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

      const { result } = await withTransaction(db, (client) =>
        applySyncedOrder(client, req.user.id, {
          ...req.body,
          order_uuid: orderUuid,
          cafe_id: existing.cafe_id,
          created_at: existing.created_at,
        })
      );
      const latest = await fetchOrder(db, orderUuid);
      if (result === 'conflict') {
        return res.status(409).json({
          message: `The cafe has already started this order (${latest.status}).`,
          data: latest,
        });
      }
      return res.status(200).json({ data: latest });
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

      // Re-checks "pending" atomically in case the cafe started it just now.
      const { rowCount } = await db.query(
        `UPDATE fortbite.orders SET status = 'cancelled'
         WHERE order_uuid = $1 AND user_id = $2 AND status = 'pending'`,
        [orderUuid, req.user.id]
      );
      const latest = await fetchOrder(db, orderUuid);
      if (rowCount === 0) {
        return res.status(409).json({
          message: `Orders can only be cancelled before preparation (now ${latest.status}).`,
          data: latest,
        });
      }
      return res.status(200).json({ message: 'Order cancelled.', data: latest });
    } catch (err) {
      return next(err);
    }
  });

  return router;
};
