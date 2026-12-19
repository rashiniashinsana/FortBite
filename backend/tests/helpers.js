process.env.NODE_ENV = 'test';

const { createApp } = require('../app');
const { buildToken } = require('../utils/security');

/**
 * Minimal mysql2-compatible fake: each handler is [RegExp, (params, sql) => result].
 * Unmatched SQL fails loudly so tests document every query a route issues.
 */
function createFakeDb(handlers) {
  const calls = [];
  async function query(sql, params = []) {
    calls.push({ sql, params });
    const handler = handlers.find(([pattern]) => pattern.test(sql));
    if (!handler) throw new Error(`Unexpected SQL in test: ${sql}`);
    return [await handler[1](params, sql)];
  }
  const connection = {
    query,
    beginTransaction: async () => {},
    commit: async () => {},
    rollback: async () => {},
    release: () => {},
  };
  return { query, getConnection: async () => connection, calls };
}

function appWith(handlers) {
  const db = createFakeDb(handlers);
  return { app: createApp(db), db };
}

const customerToken = buildToken({ id: 7, email: 'c@fortbite.lk', role: 'customer' });
const vendorToken = buildToken({ id: 9, email: 'v@fortbite.lk', role: 'vendor_admin', cafe_id: 1 });

module.exports = { appWith, customerToken, vendorToken };
