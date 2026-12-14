const express = require('express');
const db = require('../db');

const router = express.Router();

router.post('/sync', async (req, res, next) => {
  const connection = await db.getConnection();
  try {
    const incoming = Array.isArray(req.body.orders)
      ? req.body.orders
      : req.body && req.body.order_uuid
        ? [req.body]
        : [];

    if (incoming.length === 0) {
      return res.status(400).json({ message: 'Provide at least one order to sync.' });
    }

    await connection.beginTransaction();

    let syncedCount = 0;
    for (const order of incoming) {
      const orderUuid = order.order_uuid || order.orderUuid;
      const userId = String(order.user_id || order.userId || '');
      const cafeId = Number(order.cafe_id || order.cafeId);
      const cafeName = String(order.cafe_name || order.cafeName || '');
      const totalAmount = Number(order.total_amount ?? order.totalAmount ?? 0);
      const status = order.status || 'pending';
      const tableNumber = order.table_number ?? order.tableNumber ?? null;
      const pickupNote = order.pickup_note ?? order.pickupNote ?? null;
      const createdAt = order.created_at
        ? new Date(order.created_at).toISOString().slice(0, 19).replace('T', ' ')
        : new Date().toISOString().slice(0, 19).replace('T', ' ');

      if (!orderUuid || !userId || !Number.isInteger(cafeId) || cafeId <= 0) {
        await connection.rollback();
        return res.status(400).json({
          message: 'Each order requires order_uuid, user_id, and a valid cafe_id.',
        });
      }

      const [insertResult] = await connection.query(
        `INSERT IGNORE INTO orders
          (order_uuid, user_id, cafe_id, cafe_name, total_amount, status, is_synced, table_number, pickup_note, created_at)
         VALUES (?, ?, ?, ?, ?, ?, TRUE, ?, ?, ?)`,
        [
          orderUuid,
          userId,
          cafeId,
          cafeName,
          totalAmount,
          status,
          tableNumber,
          pickupNote,
          createdAt,
        ]
      );

      if (insertResult.affectedRows > 0 && Array.isArray(order.items)) {
        for (const item of order.items) {
          await connection.query(
            `INSERT INTO order_items (order_uuid, menu_item_id, name, unit_price_lkr, quantity, note)
             VALUES (?, ?, ?, ?, ?, ?)`,
            [
              orderUuid,
              Number(item.menu_item_id || item.menuItemId || 0),
              String(item.name || ''),
              Number(item.unit_price_lkr ?? item.unitPriceLkr ?? 0),
              Number(item.quantity || 1),
              item.note || null,
            ]
          );
        }
      }

      syncedCount += 1;
    }

    await connection.commit();
    return res.status(200).json({
      synced_count: syncedCount,
      message: `Synced ${syncedCount} order(s) successfully.`,
    });
  } catch (err) {
    await connection.rollback();
    return next(err);
  } finally {
    connection.release();
  }
});

router.get('/user/:userId', async (req, res, next) => {
  try {
    const userId = String(req.params.userId || '').trim();
    if (!userId) {
      return res.status(400).json({ message: 'userId is required.' });
    }

    const [orders] = await db.query(
      'SELECT * FROM orders WHERE user_id = ? ORDER BY created_at DESC',
      [userId]
    );

    if (orders.length === 0) {
      return res.status(200).json({ data: [] });
    }

    const uuids = orders.map((o) => o.order_uuid);
    const [items] = await db.query(
      'SELECT * FROM order_items WHERE order_uuid IN (?)',
      [uuids]
    );

    const itemsByOrder = new Map();
    for (const item of items) {
      if (!itemsByOrder.has(item.order_uuid)) {
        itemsByOrder.set(item.order_uuid, []);
      }
      itemsByOrder.get(item.order_uuid).push({
        menu_item_id: item.menu_item_id,
        name: item.name,
        unit_price_lkr: Number(item.unit_price_lkr),
        quantity: item.quantity,
        note: item.note,
      });
    }

    const data = orders.map((order) => ({
      order_uuid: order.order_uuid,
      user_id: order.user_id,
      cafe_id: order.cafe_id,
      cafe_name: order.cafe_name,
      total_amount: Number(order.total_amount),
      status: order.status,
      is_synced: Boolean(order.is_synced),
      table_number: order.table_number,
      pickup_note: order.pickup_note,
      created_at: new Date(order.created_at).toISOString(),
      items: itemsByOrder.get(order.order_uuid) || [],
    }));

    return res.status(200).json({ data });
  } catch (err) {
    return next(err);
  }
});

router.delete('/:orderId', async (req, res, next) => {
  try {
    const orderId = String(req.params.orderId || '').trim();
    if (!orderId) {
      return res.status(400).json({ message: 'orderId is required.' });
    }

    const [result] = await db.query(
      "UPDATE orders SET status = 'cancelled' WHERE order_uuid = ? OR id = ?",
      [orderId, Number(orderId) || 0]
    );

    if (result.affectedRows === 0) {
      return res.status(404).json({ message: 'Order not found.' });
    }

    return res.status(200).json({ message: 'Order cancelled.' });
  } catch (err) {
    return next(err);
  }
});

module.exports = router;
