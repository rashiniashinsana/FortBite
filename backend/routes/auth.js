const crypto = require('crypto');
const express = require('express');
const db = require('../db');

const router = express.Router();

function hashPassword(password) {
  const salt = crypto.randomBytes(16).toString('hex');
  const derived = crypto.scryptSync(password, salt, 64).toString('hex');
  return `${salt}:${derived}`;
}

function verifyPassword(password, storedHash) {
  const [salt, keyHex] = String(storedHash).split(':');
  if (!salt || !keyHex) return false;
  const derived = crypto.scryptSync(password, salt, 64);
  const keyBuffer = Buffer.from(keyHex, 'hex');
  if (derived.length !== keyBuffer.length) return false;
  return crypto.timingSafeEqual(derived, keyBuffer);
}

function buildToken(user) {
  const payload = Buffer.from(
    JSON.stringify({ id: user.id, email: user.email, role: user.role })
  ).toString('base64url');
  const sig = crypto
    .createHmac('sha256', process.env.JWT_SECRET || 'fortbite-dev-secret')
    .update(payload)
    .digest('base64url');
  return `${payload}.${sig}`;
}

router.post('/register', async (req, res, next) => {
  try {
    const { name, email, password, role } = req.body;
    if (!name || !email || !password) {
      return res.status(400).json({ message: 'Name, email, and password are required.' });
    }
    if (String(password).length < 6) {
      return res.status(400).json({ message: 'Password must be at least 6 characters.' });
    }

    const normalizedRole = role === 'vendor_admin' ? 'vendor_admin' : 'customer';
    const [existing] = await db.query('SELECT id FROM users WHERE email = ?', [email]);
    if (existing.length > 0) {
      return res.status(409).json({ message: 'An account with this email already exists.' });
    }

    const passwordHash = hashPassword(String(password));
    const [result] = await db.query(
      'INSERT INTO users (name, email, password_hash, role) VALUES (?, ?, ?, ?)',
      [String(name).trim(), String(email).trim().toLowerCase(), passwordHash, normalizedRole]
    );

    const user = {
      id: result.insertId,
      name: String(name).trim(),
      email: String(email).trim().toLowerCase(),
      role: normalizedRole,
    };

    return res.status(201).json({ token: buildToken(user), user });
  } catch (err) {
    return next(err);
  }
});

router.post('/login', async (req, res, next) => {
  try {
    const { email, password } = req.body;
    if (!email || !password) {
      return res.status(400).json({ message: 'Email and password are required.' });
    }

    const [rows] = await db.query(
      'SELECT id, name, email, password_hash, role FROM users WHERE email = ? LIMIT 1',
      [String(email).trim().toLowerCase()]
    );

    if (rows.length === 0 || !verifyPassword(String(password), rows[0].password_hash)) {
      return res.status(401).json({ message: 'Invalid email or password.' });
    }

    const user = {
      id: rows[0].id,
      name: rows[0].name,
      email: rows[0].email,
      role: rows[0].role,
    };

    return res.status(200).json({ token: buildToken(user), user });
  } catch (err) {
    return next(err);
  }
});

module.exports = router;
