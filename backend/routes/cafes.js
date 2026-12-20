const express = require('express');
const { requirePositiveInt } = require('../utils/validation');

function dietaryBadges(row) {
  return {
    is_vegan: Boolean(row.is_vegan),
    is_vegetarian: Boolean(row.is_vegetarian),
    is_halal: Boolean(row.is_halal),
    is_gluten_free: Boolean(row.is_gluten_free),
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
    dietary_badges: dietaryBadges(item),
  };
}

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
    dietary_badges: dietaryBadges(row),
    menu_items: menuItems,
  };
}

module.exports = function createCafesRouter(db) {
  const router = express.Router();

  router.get('/', async (req, res, next) => {
    try {
      const { rows: cafes } = await db.query('SELECT * FROM fortbite.cafes ORDER BY id ASC');
      const { rows: items } = await db.query(
        'SELECT * FROM fortbite.menu_items ORDER BY category, id ASC'
      );

      const itemsByCafe = new Map();
      for (const item of items) {
        if (!itemsByCafe.has(item.cafe_id)) itemsByCafe.set(item.cafe_id, []);
        itemsByCafe.get(item.cafe_id).push(formatMenuItem(item));
      }

      return res.status(200).json({
        data: cafes.map((cafe) => formatCafe(cafe, itemsByCafe.get(cafe.id) || [])),
      });
    } catch (err) {
      return next(err);
    }
  });

  router.get('/:id', async (req, res, next) => {
    try {
      const cafeId = requirePositiveInt(req.params.id, 'Cafe ID');
      const { rows: cafes } = await db.query('SELECT * FROM fortbite.cafes WHERE id = $1', [cafeId]);
      if (cafes.length === 0) {
        return res.status(404).json({ message: 'Cafe not found.' });
      }
      const { rows: items } = await db.query(
        'SELECT * FROM fortbite.menu_items WHERE cafe_id = $1 ORDER BY category, id ASC',
        [cafeId]
      );
      return res.status(200).json({ data: formatCafe(cafes[0], items.map(formatMenuItem)) });
    } catch (err) {
      return next(err);
    }
  });

  router.get('/:id/menu', async (req, res, next) => {
    try {
      const cafeId = requirePositiveInt(req.params.id, 'Cafe ID');
      const { rows: cafes } = await db.query('SELECT id FROM fortbite.cafes WHERE id = $1', [cafeId]);
      if (cafes.length === 0) {
        return res.status(404).json({ message: 'Cafe not found.' });
      }
      const { rows: items } = await db.query(
        'SELECT * FROM fortbite.menu_items WHERE cafe_id = $1 ORDER BY category, id ASC',
        [cafeId]
      );
      return res.status(200).json({ data: items.map(formatMenuItem) });
    } catch (err) {
      return next(err);
    }
  });

  return router;
};

module.exports.formatMenuItem = formatMenuItem;
