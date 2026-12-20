const express = require('express');
const { requireAuth } = require('../middleware/auth');
const { isUniqueViolation } = require('../utils/dbErrors');
const { buildToken, hashPassword, verifyPassword } = require('../utils/security');
const { requireEmail, requirePositiveInt, requireText } = require('../utils/validation');

const EMAIL_TAKEN = 'An account with this email already exists.';

/**
 * A vendor account controls a cafe's menu and orders, so strangers must not be
 * able to create one. Operators use `npm run vendor:link`; the in-app vendor
 * sign-up only works in development, when explicitly enabled.
 */
function vendorSelfRegistrationAllowed() {
  return (
    process.env.ALLOW_VENDOR_SELF_REGISTRATION === 'true' && process.env.NODE_ENV !== 'production'
  );
}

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
        if (!vendorSelfRegistrationAllowed()) {
          return res.status(403).json({
            message:
              'Vendor accounts need approval. Sign up as a Customer, then ask FortBite to link your cafe.',
          });
        }
        cafeId = requirePositiveInt(req.body.cafe_id, 'cafe_id');
        const { rows: cafes } = await db.query('SELECT id FROM fortbite.cafes WHERE id = $1', [
          cafeId,
        ]);
        if (cafes.length === 0) {
          return res.status(400).json({ message: 'Select a valid cafe for your vendor account.' });
        }
      }

      const { rows: existing } = await db.query(
        'SELECT id FROM fortbite.users WHERE lower(email) = $1',
        [email]
      );
      if (existing.length > 0) {
        return res.status(409).json({ message: EMAIL_TAKEN });
      }

      const { rows } = await db.query(
        `INSERT INTO fortbite.users (name, email, password_hash, role, cafe_id)
         VALUES ($1, $2, $3, $4, $5)
         RETURNING id, name, email, role, cafe_id`,
        [name, email, hashPassword(password), role, cafeId]
      );

      const user = toPublicUser(rows[0]);
      return res.status(201).json({ token: buildToken(user), user });
    } catch (err) {
      // Two simultaneous sign-ups can both pass the check above.
      if (isUniqueViolation(err)) return res.status(409).json({ message: EMAIL_TAKEN });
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

      const { rows } = await db.query(
        `SELECT id, name, email, password_hash, role, cafe_id
         FROM fortbite.users WHERE lower(email) = $1`,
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
      const { rows } = await db.query(
        'SELECT id, name, email, role, cafe_id FROM fortbite.users WHERE id = $1',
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
