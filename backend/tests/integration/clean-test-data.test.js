const { createTestDatabase, runScript, skip } = require('./database');

const assert = require('node:assert/strict');
const { randomUUID } = require('node:crypto');
const { after, before, describe, it } = require('node:test');

describe('test data cleanup', { skip }, () => {
  let database;
  const kept = ['customer@fortbite.lk', 'live-music@example.com', 'latency-abc@example.com', 'owner@example.com'];
  const run = (...args) =>
    JSON.parse(runScript('clean-test-data.js', args, { MIGRATION_DATABASE_URL: database.url }));
  const emails = async () =>
    (await database.admin.query('SELECT email FROM fortbite.users ORDER BY id')).rows.map((row) => row.email);

  before(async () => {
    database = await createTestDatabase();
    for (const email of [...kept, `live-${randomUUID()}@example.com`, 'latency-0a1b2c3d@example.com']) {
      await database.admin.query(
        `WITH account AS (
           INSERT INTO fortbite.users (name, email, password_hash, role) VALUES ('T', $1, 'x', 'customer') RETURNING id
         ), placed AS (
           INSERT INTO fortbite.orders (order_uuid, user_id, cafe_id, cafe_name, total_amount, table_number)
           SELECT $2::uuid, id, 1, 'Cafe', 100, '1' FROM account
         ) SELECT 1`,
        [email, randomUUID()]
      );
    }
  });
  after(() => database?.drop());

  it('only lists by default', async () => {
    const result = run();
    assert.equal(result.deleted, false);
    assert.equal(result.accounts.length, 2);
    assert.equal(result.orders, 2);
    assert.equal(result.ordersKept, 4);
    assert.equal((await emails()).length, 6);
  });

  it('refuses when the number does not match, or the option is wrong', async () => {
    assert.throws(() => run('--delete=3'));
    assert.throws(() => run('--delete'));
    assert.equal((await emails()).length, 6);
  });

  it('removes test accounts and their orders, and nothing else', async () => {
    assert.equal(run('--delete=2').deleted, true);
    assert.deepEqual(await emails(), kept);
    const { rows } = await database.admin.query(
      `SELECT (SELECT count(*)::int FROM fortbite.orders) AS orders,
              (SELECT count(*)::int FROM fortbite.cafes) AS cafes,
              (SELECT count(*)::int FROM fortbite.menu_items) AS menu`
    );
    assert.deepEqual(rows[0], { orders: 4, cafes: 3, menu: 10 });
  });
});
