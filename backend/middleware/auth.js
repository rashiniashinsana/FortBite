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

function requireVendorCafe(req, res, next) {
  if (!Number.isInteger(req.user?.cafe_id)) {
    return res.status(403).json({ message: 'This vendor account is not linked to a cafe.' });
  }
  return next();
}

module.exports = { requireAuth, requireRole, requireVendorCafe };
