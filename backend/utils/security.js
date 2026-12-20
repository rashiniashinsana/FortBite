const crypto = require('crypto');

const TOKEN_TTL_SECONDS = 60 * 60 * 24 * 7;

const MIN_SECRET_LENGTH = 32;

// Development fallback: random per process, so it can never be guessed or reused.
const ephemeralSecret = crypto.randomBytes(32).toString('hex');

function isStrongSecret(secret) {
  return secret.length >= MIN_SECRET_LENGTH && new Set(secret).size >= 10;
}

/** Call at startup so a misconfigured production server never accepts traffic. */
function assertSecretConfigured() {
  const secret = process.env.JWT_SECRET || '';
  if (process.env.NODE_ENV === 'production' && !isStrongSecret(secret)) {
    throw new Error(
      `JWT_SECRET must be a random string of at least ${MIN_SECRET_LENGTH} characters in production.`
    );
  }
}

function getSecret() {
  assertSecretConfigured();
  return process.env.JWT_SECRET || ephemeralSecret;
}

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

function sign(payload) {
  return crypto.createHmac('sha256', getSecret()).update(payload).digest('base64url');
}

function buildToken(user, nowSeconds = Math.floor(Date.now() / 1000)) {
  const payload = Buffer.from(
    JSON.stringify({
      id: user.id,
      email: user.email,
      role: user.role,
      cafe_id: user.cafe_id ?? null,
      exp: nowSeconds + TOKEN_TTL_SECONDS,
    })
  ).toString('base64url');
  return `${payload}.${sign(payload)}`;
}

function verifyToken(token, nowSeconds = Math.floor(Date.now() / 1000)) {
  const [payload, signature] = String(token || '').split('.');
  if (!payload || !signature) return null;

  const expected = Buffer.from(sign(payload));
  const actual = Buffer.from(signature);
  if (expected.length !== actual.length || !crypto.timingSafeEqual(expected, actual)) {
    return null;
  }

  try {
    const claims = JSON.parse(Buffer.from(payload, 'base64url').toString('utf8'));
    if (typeof claims.exp !== 'number' || claims.exp < nowSeconds) return null;
    return claims;
  } catch {
    return null;
  }
}

module.exports = { assertSecretConfigured, isStrongSecret, hashPassword, verifyPassword, buildToken, verifyToken };
