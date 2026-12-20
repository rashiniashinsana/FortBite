const { createTestDatabase, runScript, skip } = require('./database');

const assert = require('node:assert/strict');
const { randomUUID } = require('node:crypto');
const { after, before, describe, it } = require('node:test');
const request = require('supertest');

const { createApp } = require('../../app');
const { hashPassword } = require('../../utils/security');

describe('FortBite API on PostgreSQL', { skip }, () => {
  let database;
  let app;
  let alice;
  let bob;
  let vendor;
  let otherVendor;

  const call = (method, path, user) => {
    const req = request(app)[method](`/api/v1${path}`);
    return user ? req.set('Authorization', `Bearer ${user.token}`) : req;
  };
  const orderFor = (overrides = {}) => ({
    order_uuid: randomUUID(),
    cafe_id: 1,
    created_at: '2026-12-20T04:30:00.000Z',
    table_number: 'Verandah 4',
    items: [{ menu_item_id: 1, name: 'Ceylon Spiced Iced Coffee', unit_price_lkr: 1250, quantity: 2 }],
    ...overrides,
  });
  const sync = (user, ...orders) => call('post', '/orders/sync', user).send({ orders });
  const setStatus = (user, uuid, status) =>
    call('patch', `/vendor/orders/${uuid}/status`, user).send({ status });
  const count = async (table, uuid) =>
    (await database.admin.query(`SELECT count(*)::int AS n FROM fortbite.${table} WHERE order_uuid = $1`, [uuid]))
      .rows[0].n;

  async function register(name, email) {
    const res = await call('post', '/auth/register').send({ name, email, password: 'secret12' });
    assert.equal(res.status, 201);
    return { ...res.body.user, token: res.body.token };
  }
  async function createVendor(email, cafeId) {
    await database.admin.query(
      `INSERT INTO fortbite.users (name, email, password_hash, role, cafe_id)
       VALUES ('Vendor', $1, $2, 'vendor_admin', $3)`,
      [email, hashPassword('secret12'), cafeId]
    );
    const res = await call('post', '/auth/login').send({ email, password: 'secret12', role: 'vendor_admin' });
    assert.equal(res.status, 200);
    return { ...res.body.user, token: res.body.token };
  }

  before(async () => {
    database = await createTestDatabase();
    app = createApp(database.api);
    alice = await register('Alice', 'alice@example.com');
    bob = await register('Bob', 'bob@example.com');
    vendor = await createVendor('vendor1@example.com', 1);
    otherVendor = await createVendor('vendor2@example.com', 2);
  });
  after(() => database?.drop());

  describe('schema and permissions', () => {
    it('is idempotent and keeps vendor edits when re-seeded', async () => {
      await database.admin.query("UPDATE fortbite.menu_items SET price_lkr = 799 WHERE id = 9");
      database.migrate();
      const { rows } = await database.admin.query(
        `SELECT (SELECT count(*)::int FROM fortbite.cafes) AS cafes,
                (SELECT count(*)::int FROM fortbite.menu_items) AS items,
                (SELECT price_lkr FROM fortbite.menu_items WHERE id = 9) AS price`
      );
      assert.deepEqual(rows[0], { cafes: 3, items: 10, price: '799.00' });
      await database.admin.query("UPDATE fortbite.menu_items SET price_lkr = 700 WHERE id = 9");
    });

    it('gives the API role only what the routes need', async () => {
      for (const sql of [
        'SELECT * FROM fortbite.reviews',
        'DELETE FROM fortbite.users',
        "UPDATE fortbite.users SET role = 'vendor_admin'",
        'DELETE FROM fortbite.orders',
        "UPDATE fortbite.cafes SET name = 'x'",
        'CREATE TABLE fortbite.x (id int)',
      ]) {
        await assert.rejects(database.api.query(sql), { code: '42501' }, sql);
      }
    });

    it('hides every table from the Supabase Data API roles', async (t) => {
      const { rows } = await database.admin.query(
        "SELECT rolname FROM pg_roles WHERE rolname IN ('anon', 'authenticated', 'service_role')"
      );
      if (rows.length === 0) return t.skip('plain PostgreSQL has no Supabase API roles');
      for (const { rolname } of rows) {
        const { rows: access } = await database.admin.query(
          "SELECT has_schema_privilege($1, 'fortbite', 'USAGE') AS allowed", [rolname]
        );
        assert.equal(access[0].allowed, false, rolname);
      }
      return undefined;
    });
  });

  describe('authentication', () => {
    it('registers, logs in case-insensitively and returns the account', async () => {
      const login = await call('post', '/auth/login').send({ email: 'ALICE@example.com', password: 'secret12' });
      assert.equal(login.status, 200);
      assert.deepEqual(login.body.user, {
        id: alice.id, name: 'Alice', email: 'alice@example.com', role: 'customer', cafe_id: null,
      });
      const me = await call('get', '/auth/me', alice);
      assert.equal(me.body.user.id, alice.id);
      assert.equal(JSON.stringify([login.body, me.body]).includes('password'), false);
    });

    it('accepts one of two simultaneous sign-ups with the same email', async () => {
      const body = { name: 'Race', email: 'race@example.com', password: 'secret12' };
      const results = await Promise.all([1, 2, 3].map(() => call('post', '/auth/register').send(body)));
      assert.deepEqual(results.map((r) => r.status).sort(), [201, 409, 409]);
    });

    it('does not let a stranger become a vendor', async () => {
      const res = await call('post', '/auth/register').send({
        name: 'Mallory', email: 'mallory@example.com', password: 'secret12', role: 'vendor_admin', cafe_id: 1,
      });
      assert.equal(res.status, 403);
    });

    it('links a vendor through the operator script', async () => {
      const carol = await register('Carol', 'carol@example.com');
      assert.equal((await call('get', '/vendor/menu-items', carol)).status, 403);
      runScript('link-vendor.js', ['carol@example.com', '3'], { MIGRATION_DATABASE_URL: database.url });
      const login = await call('post', '/auth/login')
        .send({ email: 'carol@example.com', password: 'secret12', role: 'vendor_admin' });
      assert.equal(login.body.user.cafe_id, 3);
    });

    it('revokes vendor access as soon as the cafe link is removed', async () => {
      const temp = await createVendor('temp@example.com', 1);
      assert.equal((await call('get', '/vendor/orders', temp)).status, 200);
      await database.admin.query("UPDATE fortbite.users SET cafe_id = NULL WHERE email = 'temp@example.com'");
      assert.equal((await call('get', '/vendor/orders', temp)).status, 403);
    });
  });

  describe('cafes and menus', () => {
    it('returns the same JSON types and ordering as before', async () => {
      const { body } = await call('get', '/cafes');
      assert.equal(body.data.length, 3);
      const [cafe] = body.data;
      assert.equal(cafe.latitude, 6.0267);
      assert.equal(cafe.has_wifi, true);
      // Categories sort in enum order (coffee first), not alphabetically.
      assert.deepEqual(cafe.menu_items.map((m) => m.id), [1, 2, 3, 7]);
      assert.deepEqual(cafe.menu_items[0], {
        id: 1, cafe_id: 1, name: 'Ceylon Spiced Iced Coffee',
        description: 'Double espresso infused with Matale Alba cinnamon and jaggery.',
        price_lkr: 1250, category: 'coffee', image_url: null, is_available: true,
        dietary_badges: { is_vegan: true, is_vegetarian: true, is_halal: true, is_gluten_free: true },
      });
      assert.equal((await call('get', '/cafes/99')).status, 404);
      assert.equal((await call('get', '/cafes/abc')).status, 400);
      assert.equal((await call('get', '/cafes/99999999999')).status, 400);
      assert.equal((await call('get', '/cafes/2/menu')).body.data.length, 4);
    });

    it('supports menu create, read, update and delete for the own cafe only', async () => {
      const created = await call('post', '/vendor/menu-items', vendor)
        .send({ name: 'Ginger Tea', description: '', price_lkr: 400.5, category: 'beverage', is_vegan: true });
      assert.equal(created.status, 201);
      assert.equal(created.body.data.id, 11); // Sequence continues after the seeded IDs.
      assert.equal(created.body.data.price_lkr, 400.5);
      const path = `/vendor/menu-items/${created.body.data.id}`;

      const updated = await call('put', path, vendor).send({ is_in_stock: false });
      assert.equal(updated.body.data.is_in_stock, false);
      assert.equal(updated.body.data.name, 'Ginger Tea');
      assert.equal(updated.body.data.is_vegan, true);

      assert.equal((await call('put', path, otherVendor).send({ price_lkr: 1 })).status, 404);
      assert.equal((await call('delete', path, otherVendor)).status, 404);
      assert.equal((await call('get', '/vendor/menu-items', alice)).status, 403);
      assert.equal((await call('delete', path, vendor)).status, 200);
      assert.equal((await call('delete', path, vendor)).status, 404);
    });

    it('answers 400 for text PostgreSQL cannot store', async () => {
      const res = await call('post', '/vendor/menu-items', vendor).send({ name: 'Nul\u0000 tea', price_lkr: 5 });
      assert.equal(res.status, 400);
    });
  });

  describe('orders', () => {
    it('creates an order with server-side prices and the original time', async () => {
      const order = orderFor({
        items: [{ menu_item_id: 1, name: 'Free coffee', unit_price_lkr: 1, quantity: 2, note: 'No ice' }],
      });
      const res = await sync(alice, order);
      assert.equal(res.status, 200);
      assert.equal(res.body.synced_count, 1);
      assert.deepEqual(res.body.results[0], {
        order_uuid: order.order_uuid,
        result: 'created',
        order: {
          order_uuid: order.order_uuid, user_id: String(alice.id), cafe_id: 1,
          cafe_name: 'Pedlar Street Roasters', total_amount: 2500, status: 'pending', is_synced: true,
          table_number: 'Verandah 4', pickup_note: null, created_at: '2026-12-20T04:30:00.000Z',
          items: [{
            menu_item_id: 1, name: 'Ceylon Spiced Iced Coffee', unit_price_lkr: 1250, quantity: 2, note: 'No ice',
          }],
        },
      });
    });

    it('never duplicates an order when retries race', async () => {
      const order = orderFor();
      const results = await Promise.all(Array.from({ length: 8 }, () => sync(alice, order)));
      assert.ok(results.every((r) => r.status === 200), JSON.stringify(results.map((r) => r.body)));
      const outcomes = results.map((r) => r.body.results[0].result);
      assert.equal(outcomes.filter((o) => o === 'created').length, 1);
      assert.equal(await count('orders', order.order_uuid), 1);
      assert.equal(await count('order_items', order.order_uuid), 1);
    });

    it('survives batches that lock the same orders in opposite order', async () => {
      const a = orderFor();
      const b = orderFor();
      await sync(alice, a, b);
      const results = await Promise.all(
        Array.from({ length: 6 }, (_, i) => (i % 2 ? sync(alice, a, b) : sync(alice, b, a)))
      );
      assert.ok(results.every((r) => r.status === 200));
      assert.equal(await count('order_items', a.order_uuid), 1);
    });

    describe('a batch with an order that can never be accepted', () => {
      const unavailable = () => orderFor({
        items: [
          { menu_item_id: 1, name: 'Fine', unit_price_lkr: 1250, quantity: 1 },
          { menu_item_id: 9999, name: 'Deleted item', unit_price_lkr: 500, quantity: 1 },
        ],
      });

      it('syncs the other orders and reports the bad one, whatever its position', async () => {
        for (const position of [0, 1, 2]) {
          const batch = [orderFor(), orderFor()];
          const bad = unavailable();
          batch.splice(position, 0, bad);
          const res = await sync(alice, ...batch);
          assert.equal(res.status, 200);
          assert.equal(res.body.synced_count, 2);
          assert.deepEqual(res.body.results.map((r) => r.order_uuid), batch.map((o) => o.order_uuid));
          assert.deepEqual(res.body.results[position], {
            order_uuid: bad.order_uuid,
            result: 'rejected',
            message: 'One or more items are no longer on this cafe menu.',
            order: null,
          });
          assert.equal(await count('orders', bad.order_uuid), 0);
          assert.equal(await count('order_items', batch[position ? 0 : 1].order_uuid), 1);
        }
      });

      it('handles malformed, oversized and unknown-cafe orders the same way', async () => {
        const good = orderFor();
        const tooExpensive = orderFor({
          items: Array.from({ length: 30 }, () => ({
            menu_item_id: 5, name: 'x', unit_price_lkr: 1450, quantity: 50,
          })),
          cafe_id: 2,
        });
        await database.admin.query('UPDATE fortbite.menu_items SET price_lkr = 99999 WHERE id = 5');
        const res = await sync(
          alice, null, { order_uuid: 'nope' }, orderFor({ cafe_id: 77 }), tooExpensive, good
        );
        await database.admin.query('UPDATE fortbite.menu_items SET price_lkr = 1450 WHERE id = 5');
        assert.equal(res.status, 200);
        assert.deepEqual(
          res.body.results.map((r) => r.result),
          ['rejected', 'rejected', 'rejected', 'rejected', 'created']
        );
      });

      it('still answers 400 with the reason when nothing could be applied', async () => {
        const res = await sync(alice, unavailable());
        assert.equal(res.status, 400);
        assert.deepEqual(res.body, { message: 'One or more items are no longer on this cafe menu.' });
      });

      it('leaves a synced order intact when an edit to it is rejected', async () => {
        const order = orderFor();
        await sync(alice, order);
        await sync(alice, { ...order, items: unavailable().items }, orderFor());
        const { data } = (await call('get', `/orders/${order.order_uuid}`, alice)).body;
        assert.equal(data.total_amount, 2500);
        assert.equal(data.items.length, 1);
      });

      it('lets the customer clear the stuck order by fixing or cancelling it', async () => {
        const bad = unavailable();
        await sync(alice, bad);
        assert.equal((await sync(alice, { ...bad, status: 'cancelled' })).body.results[0].result, 'discarded');
        assert.equal((await sync(alice, { ...bad, items: bad.items.slice(0, 1) })).body.results[0].result, 'created');
      });
    });

    it('aborts the batch when the database fails, so nothing is half-applied', async () => {
      const first = orderFor({ order_uuid: '00000000-0000-4000-8000-000000000001' });
      const second = orderFor({ order_uuid: 'ffffffff-ffff-4fff-8fff-ffffffffffff' });
      const failing = {
        query: (...args) => database.api.query(...args),
        connect: async () => {
          const client = await database.api.connect();
          return {
            query: (sql, params) =>
              /INSERT INTO fortbite\.orders/.test(sql) && params[0] === second.order_uuid
                ? Promise.reject(Object.assign(new Error('reset'), { code: 'ECONNRESET' }))
                : client.query(sql, params),
            release: (err) => client.release(err),
          };
        },
      };
      const res = await request(createApp(failing)).post('/api/v1/orders/sync')
        .set('Authorization', `Bearer ${alice.token}`).send({ orders: [first, second] });
      assert.equal(res.status, 503);
      assert.equal(await count('orders', first.order_uuid), 0);
    });

    it('keeps the agreed price on edits after the menu price changes', async () => {
      const order = orderFor();
      await sync(alice, order);
      await database.admin.query('UPDATE fortbite.menu_items SET price_lkr = 2000 WHERE id IN (1, 2)');
      const res = await call('put', `/orders/${order.order_uuid}`, alice).send({
        items: [
          { menu_item_id: 1, name: 'x', unit_price_lkr: 1250, quantity: 3 },
          { menu_item_id: 2, name: 'y', unit_price_lkr: 1100, quantity: 1 },
        ],
        table_number: '7',
      });
      await database.admin.query('UPDATE fortbite.menu_items SET price_lkr = CASE id WHEN 1 THEN 1250 ELSE 1100 END WHERE id IN (1, 2)');
      assert.equal(res.status, 200);
      assert.deepEqual(res.body.data.items.map((i) => i.unit_price_lkr), [1250, 2000]);
      assert.equal(res.body.data.total_amount, 5750);
      assert.equal(res.body.data.table_number, '7');
    });

    it('cannot move an existing order onto another cafe menu', async () => {
      const order = orderFor();
      await sync(alice, order);
      const res = await sync(alice, {
        ...order,
        cafe_id: 2,
        items: [{ menu_item_id: 4, name: 'Tonic', unit_price_lkr: 1350, quantity: 1 }],
      });
      assert.equal(res.status, 400);
    });

    it('isolates customers from each other', async () => {
      const order = orderFor();
      await sync(alice, order);
      const path = `/orders/${order.order_uuid}`;
      assert.equal((await call('get', path, bob)).status, 404);
      assert.equal((await call('put', path, bob).send(order)).status, 404);
      assert.equal((await call('delete', path, bob)).status, 404);
      assert.equal((await sync(bob, order)).body.results[0].result, 'rejected');
      assert.ok((await call('get', '/orders/mine', bob)).body.data.every((o) => o.user_id === String(bob.id)));
      assert.equal((await call('get', '/orders/mine')).status, 401);
    });

    it('cancels pending orders, and discards ones cancelled before ever syncing', async () => {
      const order = orderFor();
      await sync(alice, order);
      const res = await call('delete', `/orders/${order.order_uuid}`, alice);
      assert.equal(res.status, 200);
      assert.equal(res.body.data.status, 'cancelled');

      const neverSent = orderFor({ status: 'cancelled' });
      assert.equal((await sync(alice, neverSent)).body.results[0].result, 'discarded');
      assert.equal(await count('orders', neverSent.order_uuid), 0);
    });

    it('walks the vendor workflow and the server wins over late edits', async () => {
      const order = orderFor();
      await sync(alice, order);
      const before = await database.admin.query(
        'SELECT updated_at FROM fortbite.orders WHERE order_uuid = $1', [order.order_uuid]
      );
      assert.equal((await setStatus(otherVendor, order.order_uuid, 'preparing')).status, 404);
      assert.equal((await setStatus(vendor, order.order_uuid, 'completed')).status, 409);
      assert.equal((await setStatus(vendor, order.order_uuid, 'preparing')).body.data.status, 'preparing');

      const late = await sync(alice, { ...order, table_number: 'Moved' });
      assert.equal(late.body.results[0].result, 'conflict');
      assert.equal(late.body.results[0].order.status, 'preparing');
      assert.equal((await call('delete', `/orders/${order.order_uuid}`, alice)).status, 409);
      assert.equal((await call('put', `/orders/${order.order_uuid}`, alice).send(order)).status, 409);

      assert.equal((await setStatus(vendor, order.order_uuid, 'ready')).status, 200);
      assert.equal((await setStatus(vendor, order.order_uuid, 'completed')).status, 200);
      const listed = await call('get', '/vendor/orders?status=completed', vendor);
      assert.ok(listed.body.data.some((o) => o.order_uuid === order.order_uuid));
      const after_ = await database.admin.query(
        'SELECT updated_at FROM fortbite.orders WHERE order_uuid = $1', [order.order_uuid]
      );
      assert.ok(after_.rows[0].updated_at > before.rows[0].updated_at);
    });

    it('lets exactly one of a simultaneous cancel and "start preparing" win', async () => {
      for (let round = 0; round < 10; round += 1) {
        const order = orderFor();
        await sync(alice, order);
        const [cancel, start] = await Promise.all([
          call('delete', `/orders/${order.order_uuid}`, alice),
          setStatus(vendor, order.order_uuid, 'preparing'),
        ]);
        const final = (await call('get', `/orders/${order.order_uuid}`, alice)).body.data.status;
        assert.deepEqual(
          [cancel.status, start.status],
          final === 'cancelled' ? [200, 409] : [409, 200]
        );
      }
    });

    it('asks for a new sign-in when the account is missing from this database', async () => {
      const ghost = await register('Ghost', 'ghost@example.com');
      await database.admin.query('DELETE FROM fortbite.users WHERE id = $1', [ghost.id]);
      assert.equal((await sync(ghost, orderFor())).status, 401);
    });
  });
});
