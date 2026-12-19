const express = require('express');
const { requireAuth } = require('../middleware/auth');
const { buildToken, hashPassword, verifyPassword } = require('../utils/security');
const { requireEmail, requirePositiveInt, requireText } = require('../utils/validation');

function toPublicUser(row) {
  return {
    id: row.id,
    name: row.name,
    email: row.email,
    role: row.role,
    cafe_id: row.cafe_id ?? null,
  };
}

module.exports = function createAuthRouter(db) {
  const router = express.Router();

  router.post('/register', async (req, res, next) => {
    try {
      const name = requireText(req.body.name, 'Name', { min: 2, max: 80 });
      const email = requireEmail(req.body.email);
      const password = String(req.body.password || '');
      if (password.length < 6 || password.length > 128) {
        return res.status(400).json({ message: 'Password must be 6-128 characters.' });
      }

      const role = req.body.role === 'vendor_admin' ? 'vendor_admin' : 'customer';
      let cafeId = null;
      if (role === 'vendor_admin') {
        cafeId = requirePositiveInt(req.body.cafe_id, 'cafe_id');
        const [cafes] = await db.query('SELECT id FROM cafes WHERE id = ? LIMIT 1', [cafeId]);
        if (cafes.length === 0) {
          return res.status(400).json({ message: 'Select a valid cafe for your vendor account.' });
        }
      }

      const [existing] = await db.query('SELECT id FROM users WHERE email = ?', [email]);
      if (existing.length > 0) {
        return res.status(409).json({ message: 'An account with this email already exists.' });
      }

      const [result] = await db.query(
        'INSERT INTO users (name, email, password_hash, role, cafe_id) VALUES (?, ?, ?, ?, ?)',
        [name, email, hashPassword(password), role, cafeId]
      );

      const user = { id: result.insertId, name, email, role, cafe_id: cafeId };
      return res.status(201).json({ token: buildToken(user), user });
    } catch (err) {
      return next(err);
    }
  });

  router.post('/login', async (req, res, next) => {
    try {
      const email = requireEmail(req.body.email);
      const password = String(req.body.password || '');
      if (!password) {
        return res.status(400).json({ message: 'Password is required.' });
      }

      const [rows] = await db.query(
        'SELECT id, name, email, password_hash, role, cafe_id FROM users WHERE email = ? LIMIT 1',
        [email]
      );
      if (rows.length === 0 || !verifyPassword(password, rows[0].password_hash)) {
        return res.status(401).json({ message: 'Invalid email or password.' });
      }

      const requestedRole = req.body.role;
      if (requestedRole && requestedRole !== rows[0].role) {
        const label = rows[0].role === 'vendor_admin' ? 'Cafe Vendor' : 'Customer';
        return res.status(403).json({ message: `This account is registered as a ${label}.` });
      }

      const user = toPublicUser(rows[0]);
      return res.status(200).json({ token: buildToken(user), user });
    } catch (err) {
      return next(err);
    }
  });

  router.get('/me', requireAuth, async (req, res, next) => {
    try {
      const [rows] = await db.query(
        'SELECT id, name, email, role, cafe_id FROM users WHERE id = ? LIMIT 1',
        [req.user.id]
      );
      if (rows.length === 0) {
        return res.status(404).json({ message: 'Account not found.' });
      }
      return res.status(200).json({ user: toPublicUser(rows[0]) });
    } catch (err) {
      return next(err);
    }
  });

  return router;
};
