/**
 * Creates the demo accounts for local development: npm run db:seed:demo
 * Refuses to run in production, and on remote databases without --allow-remote.
 */
require('dotenv').config({ path: require('path').join(__dirname, '..', '.env') });

const { Client } = require('pg');
const { buildAdminConfig } = require('../config/database');
const logger = require('../utils/logger');
const { hashPassword } = require('../utils/security');

const DEMO_USERS = [
  ['Nimali Perera', 'customer@fortbite.lk', 'customer', null],
  ['Pedlar Street Roasters Admin', 'vendor@fortbite.lk', 'vendor_admin', 1],
];

async function main() {
  if (process.env.NODE_ENV === 'production') {
    throw new Error('Demo accounts must not be created in production.');
  }
  const password = process.env.DEMO_PASSWORD || '';
  if (password.length < 8) {
    throw new Error('Set DEMO_PASSWORD (8+ characters) in backend/.env first.');
  }
  const { isLocal, ...config } = buildAdminConfig();
  if (!isLocal && !process.argv.includes('--allow-remote')) {
    throw new Error(
      'This database is not local. For a development Supabase project, run: npm run db:seed:demo -- --allow-remote'
    );
  }

  const client = new Client(config);
  await client.connect();
  try {
    for (const [name, email, role, cafeId] of DEMO_USERS) {
      const { rowCount } = await client.query(
        `INSERT INTO fortbite.users (name, email, password_hash, role, cafe_id)
         VALUES ($1, $2, $3, $4, $5) ON CONFLICT (lower(email)) DO NOTHING`,
        [name, email, hashPassword(password), role, cafeId]
      );
      logger.info(rowCount ? 'Created demo account' : 'Demo account already exists', { email });
    }
  } finally {
    await client.end();
  }
}

main().catch((err) => {
  logger.error('Demo seed failed', { code: err.code, error: err.message });
  process.exit(1);
});
