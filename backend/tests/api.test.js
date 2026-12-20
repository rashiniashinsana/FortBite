const assert = require('node:assert/strict');
const { describe, it } = require('node:test');
const request = require('supertest');

const { appWith, customerToken, linkedVendor, vendorToken } = require('./helpers');
const { buildToken, hashPassword, verifyToken } = require('../utils/security');

const ORDER_UUID = '3f2b8c1e-9a4d-4e6b-8f0a-1c2d3e4f5a6b';

function orderRow(status = 'pending', userId = 7) {
  return {
    order_uuid: ORDER_UUID,
    user_id: userId,
    cafe_id: 1,
    cafe_name: 'Pedlar Street Roasters',
    total_amount: '2500.00',
    status,
    table_number: 'Verandah 4',
    pickup_note: null,
    created_at: '2026-12-19T10:00:00.000Z',
  };
}

const orderItemRow = {
  order_uuid: ORDER_UUID,
  menu_item_id: 1,
  name: 'Ceylon Spiced Iced Coffee',
  unit_price_lkr: '1250.00',
  quantity: 2,
  note: null,
};

describe('security tokens', () => {
  it('rejects tampered and expired tokens', () => {
    const token = buildToken({ id: 1, email: 'a@b.lk', role: 'customer' }, 1000);
    assert.equal(verifyToken(token, 1001).id, 1);
    assert.equal(verifyToken(`${token}x`, 1001), null);
    assert.equal(verifyToken(token, 1000 + 60 * 60 * 24 * 8), null);
  });
});

describe('auth routes', () => {
  it('validates the email on register', async () => {
    const { app } = appWith([]);
    const res = await request(app)
      .post('/api/v1/auth/register')
      .send({ name: 'Nimali', email: 'not-an-email', password: 'secret12' });
    assert.equal(res.status, 400);
  });

  it('refuses vendor self-registration unless explicitly enabled', async () => {
    const { app } = appWith([]);
    const res = await request(app).post('/api/v1/auth/register').send({
      name: 'Stranger',
      email: 'stranger@example.com',
      password: 'secret12',
      role: 'vendor_admin',
      cafe_id: 1,
    });
    assert.equal(res.status, 403);
  });

  it('requires a valid cafe for vendor registration', async (t) => {
    process.env.ALLOW_VENDOR_SELF_REGISTRATION = 'true';
    t.after(() => delete process.env.ALLOW_VENDOR_SELF_REGISTRATION);
    const { app } = appWith([[/FROM fortbite\.cafes WHERE id/, () => []]]);
    const res = await request(app).post('/api/v1/auth/register').send({
      name: 'Vendor',
      email: 'vendor@fortbite.lk',
      password: 'secret12',
      role: 'vendor_admin',
      cafe_id: 99,
    });
    assert.equal(res.status, 400);
    assert.match(res.body.message, /valid cafe/);
  });

  it('logs in with correct credentials and returns a usable token', async () => {
    const passwordHash = hashPassword('secret12');
    const { app } = appWith([
      [/FROM fortbite\.users WHERE lower\(email\)/, () => [
        { id: 7, name: 'Nimali', email: 'c@fortbite.lk', password_hash: passwordHash, role: 'customer', cafe_id: null },
      ]],
    ]);
    const res = await request(app)
      .post('/api/v1/auth/login')
      .send({ email: 'C@fortbite.lk', password: 'secret12', role: 'customer' });
    assert.equal(res.status, 200);
    assert.equal(verifyToken(res.body.token).id, 7);
  });

  it('rejects a wrong password', async () => {
    const passwordHash = hashPassword('secret12');
    const { app } = appWith([
      [/FROM fortbite\.users WHERE lower\(email\)/, () => [
        { id: 7, name: 'N', email: 'c@fortbite.lk', password_hash: passwordHash, role: 'customer' },
      ]],
    ]);
    const res = await request(app)
      .post('/api/v1/auth/login')
      .send({ email: 'c@fortbite.lk', password: 'wrong-pass' });
    assert.equal(res.status, 401);
  });
});

describe('order routes', () => {
  it('requires authentication', async () => {
    const { app } = appWith([]);
    const res = await request(app).get('/api/v1/orders/mine');
    assert.equal(res.status, 401);
  });

  it('creates a queued order and recomputes the total on the server', async () => {
    let insertedTotal;
    const { app } = appWith([
      [/SELECT user_id, cafe_id, status FROM fortbite\.orders/, () => []],
      [/SELECT name FROM fortbite\.cafes/, () => [{ name: 'Pedlar Street Roasters' }]],
      [/SELECT id, name, price_lkr FROM fortbite\.menu_items/, () => [
        { id: 1, name: 'Ceylon Spiced Iced Coffee', price_lkr: '1250.00' },
      ]],
      [/INSERT INTO fortbite\.orders/, (params) => { insertedTotal = params[4]; return [{}]; }],
      [/DELETE FROM fortbite\.order_items/, () => []],
      [/INSERT INTO fortbite\.order_items/, () => [{}]],
      [/SELECT \* FROM fortbite\.orders WHERE order_uuid/, () => [orderRow()]],
      [/FROM fortbite\.order_items WHERE order_uuid = ANY/, () => [orderItemRow]],
    ]);

    const res = await request(app)
      .post('/api/v1/orders/sync')
      .set('Authorization', `Bearer ${customerToken}`)
      .send({
        orders: [{
          order_uuid: ORDER_UUID,
          user_id: 'someone-else',
          cafe_id: 1,
          total_amount: 1,
          items: [{ menu_item_id: 1, name: 'Ceylon Spiced Iced Coffee', unit_price_lkr: 1, quantity: 2 }],
        }],
      });

    assert.equal(res.status, 200);
    assert.equal(insertedTotal, 2500);
    assert.equal(res.body.results[0].result, 'created');
    assert.equal(res.body.results[0].order.items.length, 1);
  });

  it('keeps the server copy when the cafe already started the order', async () => {
    const { app } = appWith([
      [/SELECT user_id, cafe_id, status FROM fortbite\.orders/, () => [{ user_id: 7, cafe_id: 1, status: 'preparing' }]],
      [/SELECT \* FROM fortbite\.orders WHERE order_uuid/, () => [orderRow('preparing')]],
      [/FROM fortbite\.order_items WHERE order_uuid = ANY/, () => [orderItemRow]],
    ]);
    const res = await request(app)
      .post('/api/v1/orders/sync')
      .set('Authorization', `Bearer ${customerToken}`)
      .send({
        orders: [{
          order_uuid: ORDER_UUID,
          cafe_id: 1,
          items: [{ menu_item_id: 1, name: 'Ceylon Spiced Iced Coffee', unit_price_lkr: 1250, quantity: 5 }],
        }],
      });
    assert.equal(res.status, 200);
    assert.equal(res.body.results[0].result, 'conflict');
    assert.equal(res.body.results[0].order.status, 'preparing');
  });

  it('refuses to cancel an order that is already being prepared', async () => {
    const { app } = appWith([
      [/SELECT \* FROM fortbite\.orders WHERE order_uuid/, () => [orderRow('preparing')]],
      [/FROM fortbite\.order_items WHERE order_uuid = ANY/, () => [orderItemRow]],
    ]);
    const res = await request(app)
      .delete(`/api/v1/orders/${ORDER_UUID}`)
      .set('Authorization', `Bearer ${customerToken}`);
    assert.equal(res.status, 409);
  });

  it('hides orders that belong to another user', async () => {
    const { app } = appWith([
      [/SELECT \* FROM fortbite\.orders WHERE order_uuid/, () => [orderRow('pending', 42)]],
      [/FROM fortbite\.order_items WHERE order_uuid = ANY/, () => [orderItemRow]],
    ]);
    const res = await request(app)
      .get(`/api/v1/orders/${ORDER_UUID}`)
      .set('Authorization', `Bearer ${customerToken}`);
    assert.equal(res.status, 404);
  });
});

describe('vendor routes', () => {
  it('forbids customers', async () => {
    const { app } = appWith([]);
    const res = await request(app)
      .get('/api/v1/vendor/menu-items')
      .set('Authorization', `Bearer ${customerToken}`);
    assert.equal(res.status, 403);
  });

  it('scopes menu items to the vendor cafe', async () => {
    const { app, db } = appWith([
      linkedVendor,
      [/FROM fortbite\.menu_items WHERE cafe_id = \$1/, () => []],
    ]);
    const res = await request(app)
      .get('/api/v1/vendor/menu-items')
      .set('Authorization', `Bearer ${vendorToken}`);
    assert.equal(res.status, 200);
    assert.deepEqual(db.calls[1].params, [1]);
  });

  it('rejects an invalid menu category', async () => {
    const { app } = appWith([linkedVendor]);
    const res = await request(app)
      .post('/api/v1/vendor/menu-items')
      .set('Authorization', `Bearer ${vendorToken}`)
      .send({ name: 'Mystery', price_lkr: 500, category: 'soup' });
    assert.equal(res.status, 400);
  });

  it('enforces the order status workflow', async () => {
    const { app } = appWith([
      linkedVendor,
      [/SELECT \* FROM fortbite\.orders WHERE order_uuid/, () => [orderRow('pending')]],
      [/FROM fortbite\.order_items WHERE order_uuid = ANY/, () => [orderItemRow]],
    ]);
    const res = await request(app)
      .patch(`/api/v1/vendor/orders/${ORDER_UUID}/status`)
      .set('Authorization', `Bearer ${vendorToken}`)
      .send({ status: 'completed' });
    assert.equal(res.status, 409);
  });
});
