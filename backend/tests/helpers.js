process.env.NODE_ENV = 'test';

const { createApp } = require('../app');
const { buildToken } = require('../utils/security');

/**
 * Minimal pg-compatible fake: each handler is [RegExp, (params, sql) => rows].
 * Unmatched SQL fails loudly so tests document every query a route issues.
 */
function createFakeDb(handlers) {
  const calls = [];
  async function query(sql, params = []) {
    if (/^(BEGIN|COMMIT|ROLLBACK|SAVEPOINT|RELEASE)\b/.test(sql)) return { rows: [], rowCount: null };
    calls.push({ sql, params });
    const handler = handlers.find(([pattern]) => pattern.test(sql));
    if (!handler) throw new Error(`Unexpected SQL in test: ${sql}`);
    const rows = await handler[1](params, sql);
    return { rows, rowCount: rows.length };
  }
  return { query, connect: async () => ({ query, release: () => {} }), calls };
}

/** The per-request lookup of a vendor's current cafe. */
const linkedVendor = [/SELECT role, cafe_id FROM fortbite\.users/, () => [{ role: 'vendor_admin', cafe_id: 1 }]];

function appWith(handlers) {
  const db = createFakeDb(handlers);
  return { app: createApp(db), db };
}

const customerToken = buildToken({ id: 7, email: 'c@fortbite.lk', role: 'customer' });
const vendorToken = buildToken({ id: 9, email: 'v@fortbite.lk', role: 'vendor_admin', cafe_id: 1 });

module.exports = { appWith, customerToken, linkedVendor, vendorToken };
