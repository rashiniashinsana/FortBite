const { createTestDatabase, runScript, skip: skipPostgres } = require('./database');

const assert = require('node:assert/strict');
const { randomBytes } = require('node:crypto');
const fs = require('node:fs');
const path = require('node:path');
const { after, before, describe, it } = require('node:test');
const mysql = require('mysql2/promise');
const request = require('supertest');

const { createApp } = require('../../app');
const { hashPassword } = require('../../utils/security');

const { TEST_MYSQL_PORT } = process.env;
const skip = skipPostgres || (TEST_MYSQL_PORT ? false : 'set TEST_MYSQL_PORT to a local MySQL server');
const ORDER = '3f2b8c1e-9a4d-4e6b-8f0a-1c2d3e4f5a6b';

describe('MySQL to PostgreSQL data migration', { skip }, () => {
  const databaseName = `fortbite_test_${randomBytes(6).toString('hex')}`;
  const env = {
    MYSQL_HOST: '127.0.0.1',
    MYSQL_PORT: TEST_MYSQL_PORT,
    MYSQL_USER: process.env.TEST_MYSQL_USER || 'root',
    MYSQL_PASSWORD: process.env.TEST_MYSQL_PASSWORD || '',
    MYSQL_DATABASE: databaseName,
  };
  let source;
  let target;

  const migrate = (...args) =>
    runScript('migrate-from-mysql.js', args, { ...env, MIGRATION_DATABASE_URL: target.url });
  const targetCount = async (table) =>
    (await target.admin.query(`SELECT count(*)::int AS n FROM fortbite.${table}`)).rows[0].n;
  const snapshot = async () => {
    const tables = {};
    for (const table of ['cafes', 'users', 'menu_items', 'orders', 'order_items', 'reviews']) {
      [tables[table]] = await source.query(`SELECT * FROM ${table} ORDER BY id`);
    }
    return JSON.stringify(tables);
  };

  before(async () => {
    target = await createTestDatabase({ seed: false });
    source = await mysql.createConnection({
      host: env.MYSQL_HOST, port: Number(env.MYSQL_PORT), user: env.MYSQL_USER, password: env.MYSQL_PASSWORD,
      multipleStatements: true, allowPublicKeyRetrieval: true, charset: 'utf8mb4',
    });
    const schema = fs.readFileSync(path.join(__dirname, '..', '..', 'legacy-mysql', 'schema.sql'), 'utf8');
    await source.query(schema.replaceAll('fortbite_db', databaseName));
    await source.query("SET time_zone = '+05:30'");
    await source.query(
      `INSERT INTO users (id, name, email, password_hash, role, cafe_id, created_at) VALUES
         (5, 'සිංහල ☕', 'Mixed@Example.com', ?, 'customer', NULL, '2026-12-01 10:00:00'),
         (41, 'Vendor', 'vendor@example.com', ?, 'vendor_admin', 2, '2026-12-01 10:00:00')`,
      [hashPassword('secret12'), hashPassword('secret34')]
    );
    await source.query(
      `INSERT INTO orders (id, order_uuid, user_id, cafe_id, cafe_name, total_amount, status, created_at)
         VALUES (70, ?, '5', 1, 'Pedlar Street Roasters', 3450.50, 'ready', '2026-12-19 04:30:00');
       INSERT INTO order_items (order_uuid, menu_item_id, name, unit_price_lkr, quantity, note)
         VALUES (?, 1, 'Ceylon Spiced Iced Coffee', 1250.25, 2, 'No ice'), (?, 999, 'Deleted item', 950.00, 1, NULL);
       INSERT INTO reviews (cafe_id, user_id, rating, comment) VALUES (1, 5, 4, 'Lovely');`,
      [ORDER, ORDER, ORDER]
    );
  });
  after(async () => {
    await source?.query(`DROP DATABASE IF EXISTS ${databaseName}`);
    await source?.end();
    await target?.drop();
  });

  it('reports bad rows and writes nothing', async () => {
    await source.query(
      `INSERT INTO orders (id, order_uuid, user_id, cafe_id, cafe_name, total_amount)
       VALUES (71, 'not-a-uuid', '12345', 1, 'x', 1)`
    );
    assert.throws(() => migrate(), (err) => /invalid UUID/.test(err.stderr) && /12345/.test(err.stderr));
    await source.query('DELETE FROM orders WHERE id = 71');
    assert.equal(await targetCount('cafes'), 0);
  });

  it('writes nothing on a dry run', async () => {
    migrate('--dry-run');
    assert.equal(await targetCount('users'), 0);
  });

  it('copies every row, keeps logins working and leaves MySQL unchanged', async () => {
    const original = await snapshot();
    migrate();
    assert.equal(await snapshot(), original);

    assert.deepEqual(
      await Promise.all(['cafes', 'users', 'menu_items', 'orders', 'order_items', 'reviews'].map(targetCount)),
      [3, 2, 10, 1, 2, 1]
    );

    const app = createApp(target.api);
    const login = await request(app).post('/api/v1/auth/login')
      .send({ email: 'mixed@example.com', password: 'secret12' });
    assert.equal(login.status, 200);
    assert.equal(login.body.user.id, 5);
    assert.equal(login.body.user.name, 'සිංහල ☕');

    const orders = await request(app).get('/api/v1/orders/mine')
      .set('Authorization', `Bearer ${login.body.token}`);
    const [order] = orders.body.data;
    assert.equal(order.total_amount, 3450.5);
    assert.equal(order.status, 'ready');
    assert.equal(order.created_at, '2026-12-19T04:30:00.000Z');
    assert.deepEqual(order.items.map((i) => i.menu_item_id), [1, 999]);

    const { rows } = await target.admin.query('SELECT created_at FROM fortbite.users WHERE id = 5');
    assert.equal(rows[0].created_at.toISOString(), '2026-12-01T04:30:00.000Z');
  });

  it('continues IDs after the migrated ones', async () => {
    const res = await request(createApp(target.api)).post('/api/v1/auth/register')
      .send({ name: 'New', email: 'new@example.com', password: 'secret12' });
    assert.equal(res.status, 201);
    assert.equal(res.body.user.id, 42);
  });

  it('refuses to run into a database that already has data', () => {
    assert.throws(() => migrate(), (err) => /already contains rows/.test(err.stderr));
  });
});
