const { verifyToken } = require('../utils/security');

function requireAuth(req, res, next) {
  const header = req.headers.authorization || '';
  const token = header.startsWith('Bearer ') ? header.slice(7) : null;
  const claims = token ? verifyToken(token) : null;
  if (!claims) {
    return res.status(401).json({ message: 'Sign in again to continue.' });
  }
  req.user = claims;
  return next();
}

function requireRole(role) {
  return (req, res, next) => {
    if (!req.user || req.user.role !== role) {
      return res.status(403).json({ message: 'You do not have access to this resource.' });
    }
    return next();
  };
}

/**
 * Resolves the vendor's cafe from the database rather than the 7-day token, so
 * unlinking or reassigning a vendor takes effect immediately.
 */
function requireVendorCafe(db) {
  return async (req, res, next) => {
    try {
      const { rows } = await db.query('SELECT role, cafe_id FROM fortbite.users WHERE id = $1', [
        req.user.id,
      ]);
      if (rows.length === 0) {
        return res.status(401).json({ message: 'Sign in again to continue.' });
      }
      if (rows[0].role !== 'vendor_admin') {
        return res.status(403).json({ message: 'You do not have access to this resource.' });
      }
      if (!Number.isInteger(rows[0].cafe_id)) {
        return res.status(403).json({ message: 'This vendor account is not linked to a cafe.' });
      }
      req.user = { ...req.user, cafe_id: rows[0].cafe_id };
      return next();
    } catch (err) {
      return next(err);
    }
  };
}

module.exports = { requireAuth, requireRole, requireVendorCafe };
