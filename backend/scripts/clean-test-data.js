/**
 * Removes the accounts automated tests create, with their orders:
 *   npm run db:clean-test-data                  lists them, changes nothing
 *   npm run db:clean-test-data -- --delete=6    deletes them if there are exactly 6
 * Demo accounts, real customers, cafes and menus never match.
 */
require('dotenv').config({ path: require('path').join(__dirname, '..', '.env') });

const { Client } = require('pg');
const { buildAdminConfig } = require('../config/database');

// live-<uuid>: test/integration/live_backend_test.dart. latency-<8 hex>: timing checks.
const TEST_EMAIL =
  '^(live-[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}|latency-[0-9a-f]{8})@example\\.com$';

async function main() {
  const option = process.argv.slice(2);
  const expected = /^--delete=([1-9]\d*)$/.exec(option[0] || '');
  if (option.length > 1 || (option.length === 1 && !expected)) {
    throw new Error('Use no option to list test accounts, or --delete=<number listed>.');
  }
  const { isLocal, ...config } = buildAdminConfig();
  const client = new Client(config);
  await client.connect();
  try {
    await client.query(expected ? 'BEGIN' : 'BEGIN READ ONLY');
    const { rows: accounts } = await client.query(
      `SELECT id, email, role, created_at FROM fortbite.users
       WHERE email ~ $1 AND role = 'customer' ORDER BY id ${expected ? 'FOR UPDATE' : ''}`,
      [TEST_EMAIL]
    );
    const ids = accounts.map((account) => account.id);
    const count = async (where) =>
      (await client.query(`SELECT count(*)::int AS n FROM fortbite.orders WHERE ${where}`, [ids])).rows[0].n;
    const orders = await count('user_id = ANY($1::int[])');
    const summary = { accounts: accounts.map((account) => account.email), orders };

    if (!expected) {
      console.log(JSON.stringify({ deleted: false, ...summary, ordersKept: await count('user_id <> ALL($1::int[])') }, null, 2));
      return;
    }
    if (accounts.length !== Number(expected[1])) {
      throw new Error(`Found ${accounts.length} test accounts, not ${expected[1]}. Nothing was deleted.`);
    }
    await client.query('DELETE FROM fortbite.orders WHERE user_id = ANY($1::int[])', [ids]);
    await client.query('DELETE FROM fortbite.users WHERE id = ANY($1::int[])', [ids]);
    await client.query('COMMIT');
    console.log(JSON.stringify({ deleted: true, ...summary }, null, 2));
  } finally {
    await client.end(); // Anything not committed is rolled back.
  }
}

main().catch((err) => {
  console.error(JSON.stringify({ code: err.code, error: err.message }));
  process.exit(1);
});
