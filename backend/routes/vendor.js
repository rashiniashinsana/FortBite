const express = require('express');
const db = require('../db');

const router = express.Router();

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
    is_halal: Boolean(row.is_halal),
    is_organic: Boolean(row.is_organic),
    is_plastic_free: Boolean(row.is_plastic_free),
  };
}

router.get('/menu-items', async (req, res, next) => {
  try {
    const [rows] = await db.query('SELECT * FROM menu_items ORDER BY id DESC');
    return res.status(200).json({ data: rows.map(formatVendorItem) });
  } catch (err) {
    return next(err);
  }
});

router.post('/menu-items', async (req, res, next) => {
  try {
    const {
      cafe_id = 1,
      name,
      description = '',
      price_lkr,
      category = 'coffee',
      is_in_stock = true,
      is_vegan = false,
      is_halal = false,
      is_organic = false,
      is_plastic_free = false,
    } = req.body;

    if (!name || Number(price_lkr) <= 0) {
      return res.status(400).json({
        message: 'Menu item name and a positive price_lkr are required.',
      });
    }

    const [result] = await db.query(
      `INSERT INTO menu_items
        (cafe_id, name, description, price_lkr, category, is_available, is_vegan, is_halal, is_organic, is_plastic_free)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
      [
        Number(cafe_id),
        String(name).trim(),
        String(description).trim(),
        Number(price_lkr),
        category,
        Boolean(is_in_stock),
        Boolean(is_vegan),
        Boolean(is_halal),
        Boolean(is_organic),
        Boolean(is_plastic_free),
      ]
    );

    const [rows] = await db.query('SELECT * FROM menu_items WHERE id = ?', [
      result.insertId,
    ]);
    return res.status(201).json({ data: formatVendorItem(rows[0]) });
  } catch (err) {
    return next(err);
  }
});

router.put('/menu-items/:id', async (req, res, next) => {
  try {
    const id = Number(req.params.id);
    if (!Number.isInteger(id) || id <= 0) {
      return res.status(400).json({ message: 'Invalid menu item ID.' });
    }

    const [existing] = await db.query('SELECT * FROM menu_items WHERE id = ?', [id]);
    if (existing.length === 0) {
      return res.status(404).json({ message: 'Menu item not found.' });
    }

    const current = existing[0];
    const name = req.body.name !== undefined ? String(req.body.name).trim() : current.name;
    const description =
      req.body.description !== undefined
        ? String(req.body.description).trim()
        : current.description;
    const priceLkr =
      req.body.price_lkr !== undefined ? Number(req.body.price_lkr) : current.price_lkr;
    const category = req.body.category || current.category;
    const isAvailable =
      req.body.is_in_stock !== undefined
        ? Boolean(req.body.is_in_stock)
        : Boolean(current.is_available);
    const isVegan =
      req.body.is_vegan !== undefined ? Boolean(req.body.is_vegan) : Boolean(current.is_vegan);
    const isHalal =
      req.body.is_halal !== undefined ? Boolean(req.body.is_halal) : Boolean(current.is_halal);
    const isOrganic =
      req.body.is_organic !== undefined
        ? Boolean(req.body.is_organic)
        : Boolean(current.is_organic);
    const isPlasticFree =
      req.body.is_plastic_free !== undefined
        ? Boolean(req.body.is_plastic_free)
        : Boolean(current.is_plastic_free);

    await db.query(
      `UPDATE menu_items
       SET name = ?, description = ?, price_lkr = ?, category = ?,
           is_available = ?, is_vegan = ?, is_halal = ?, is_organic = ?, is_plastic_free = ?
       WHERE id = ?`,
      [
        name,
        description,
        priceLkr,
        category,
        isAvailable,
        isVegan,
        isHalal,
        isOrganic,
        isPlasticFree,
        id,
      ]
    );

    const [rows] = await db.query('SELECT * FROM menu_items WHERE id = ?', [id]);
    return res.status(200).json({ data: formatVendorItem(rows[0]) });
  } catch (err) {
    return next(err);
  }
});

router.delete('/menu-items/:id', async (req, res, next) => {
  try {
    const id = Number(req.params.id);
    if (!Number.isInteger(id) || id <= 0) {
      return res.status(400).json({ message: 'Invalid menu item ID.' });
    }

    const [result] = await db.query('DELETE FROM menu_items WHERE id = ?', [id]);
    if (result.affectedRows === 0) {
      return res.status(404).json({ message: 'Menu item not found.' });
    }

    return res.status(200).json({ message: 'Menu item deleted.' });
  } catch (err) {
    return next(err);
  }
});

module.exports = router;
