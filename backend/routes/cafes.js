const express = require('express');
const db = require('../db');

const router = express.Router();

function formatCafe(row, menuItems = []) {
  return {
    id: row.id,
    name: row.name,
    description: row.description,
    address: row.address,
    latitude: Number(row.latitude),
    longitude: Number(row.longitude),
    image_url: row.image_url || '',
    has_wifi: Boolean(row.has_wifi),
    has_ac: Boolean(row.has_ac),
    has_outdoor_seating: Boolean(row.has_outdoor_seating),
    dietary_badges: {
      is_vegan: Boolean(row.is_vegan),
      is_vegetarian: Boolean(row.is_vegetarian),
      is_halal: Boolean(row.is_halal),
      is_gluten_free: Boolean(row.is_gluten_free),
    },
    menu_items: menuItems,
  };
}

function formatMenuItem(item) {
  return {
    id: item.id,
    cafe_id: item.cafe_id,
    name: item.name,
    description: item.description,
    price_lkr: Number(item.price_lkr),
    category: item.category,
    image_url: item.image_url,
    is_available: Boolean(item.is_available),
    dietary_badges: {
      is_vegan: Boolean(item.is_vegan),
      is_vegetarian: Boolean(item.is_vegetarian),
      is_halal: Boolean(item.is_halal),
      is_gluten_free: Boolean(item.is_gluten_free),
    },
  };
}

router.get('/', async (req, res, next) => {
  try {
    const [cafes] = await db.query('SELECT * FROM cafes ORDER BY id ASC');
    const [items] = await db.query('SELECT * FROM menu_items ORDER BY id ASC');

    const itemsByCafe = new Map();
    for (const item of items) {
      if (!itemsByCafe.has(item.cafe_id)) {
        itemsByCafe.set(item.cafe_id, []);
      }
      itemsByCafe.get(item.cafe_id).push(formatMenuItem(item));
    }

    const data = cafes.map((cafe) => formatCafe(cafe, itemsByCafe.get(cafe.id) || []));
    return res.status(200).json({ data });
  } catch (err) {
    return next(err);
  }
});

router.get('/:id/menu', async (req, res, next) => {
  try {
    const cafeId = Number(req.params.id);
    if (!Number.isInteger(cafeId) || cafeId <= 0) {
      return res.status(400).json({ message: 'Invalid cafe ID.' });
    }

    const [cafes] = await db.query('SELECT id FROM cafes WHERE id = ? LIMIT 1', [cafeId]);
    if (cafes.length === 0) {
      return res.status(404).json({ message: 'Cafe not found.' });
    }

    const [items] = await db.query(
      'SELECT * FROM menu_items WHERE cafe_id = ? ORDER BY id ASC',
      [cafeId]
    );
    return res.status(200).json({ data: items.map(formatMenuItem) });
  } catch (err) {
    return next(err);
  }
});

router.get('/:id', async (req, res, next) => {
  try {
    const cafeId = Number(req.params.id);
    if (!Number.isInteger(cafeId) || cafeId <= 0) {
      return res.status(400).json({ message: 'Invalid cafe ID.' });
    }

    const [cafes] = await db.query('SELECT * FROM cafes WHERE id = ? LIMIT 1', [cafeId]);
    if (cafes.length === 0) {
      return res.status(404).json({ message: 'Cafe not found.' });
    }

    const [items] = await db.query(
      'SELECT * FROM menu_items WHERE cafe_id = ? ORDER BY id ASC',
      [cafeId]
    );
    return res.status(200).json({ data: formatCafe(cafes[0], items.map(formatMenuItem)) });
  } catch (err) {
    return next(err);
  }
});

module.exports = router;
