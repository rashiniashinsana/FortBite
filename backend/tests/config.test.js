require('./helpers');

const assert = require('node:assert/strict');
const { describe, it } = require('node:test');
const request = require('supertest');

const { createApp } = require('../app');
const { buildConnectionConfig } = require('../config/database');
const { buildSettings, mergeEnv, parsePoolerUrl } = require('../scripts/setup-env');
const { assertSecretConfigured } = require('../utils/security');
const { withTransaction } = require('../utils/transaction');
const { toTimestamp } = require('../utils/validation');

const REMOTE = 'postgresql://fortbite_api.abc:p%40ss@db.example.com:6543/postgres';

describe('database configuration', () => {
  it('parses the URL and enforces validated TLS for remote hosts', () => {
    const config = buildConnectionConfig(REMOTE, {});
    assert.equal(config.password, 'p@ss');
    assert.equal(config.port, 6543);
    assert.equal(config.ssl.rejectUnauthorized, true);
  });

  it('cannot be downgraded by sslmode in the URL', () => {
    for (const mode of ['disable', 'no-verify', 'require']) {
      assert.equal(buildConnectionConfig(`${REMOTE}?sslmode=${mode}`, {}).ssl.rejectUnauthorized, true);
    }
  });

  it('never includes the URL in errors', () => {
    assert.throws(
      () => buildConnectionConfig('postgresql://u:hunter2@bad host/db', {}),
      (err) => !err.message.includes('hunter2')
    );
  });
});

describe('env setup', () => {
  const pooler = 'postgresql://postgres.abcdefghijklmnopqrst:[YOUR-PASSWORD]@aws-0-ap-south-1.pooler.supabase.com:5432/postgres';

  it('builds working URLs and keeps unrelated settings', () => {
    const current = 'PORT=3000\nDB_USER=root\nJWT_SECRET=old\n';
    const env = mergeEnv(current, buildSettings(parsePoolerUrl(pooler), 'p@ss/w:rd#1', 'ca.crt', current));
    const value = (key) => env.match(new RegExp(`^${key}=(.*)$`, 'm'))[1];
    assert.equal(buildConnectionConfig(value('MIGRATION_DATABASE_URL'), {}).password, 'p@ss/w:rd#1');
    assert.equal(buildConnectionConfig(value('DATABASE_URL'), {}).user, 'fortbite_api.abcdefghijklmnopqrst');
    assert.match(env, /^DB_USER=root$/m);
    assert.equal(env.match(/^JWT_SECRET=/gm).length, 1);
  });

  it('rejects the direct host and the transaction pooler', () => {
    assert.throws(() => parsePoolerUrl(pooler.replace(':5432', ':6543')), /Session pooler/);
    assert.throws(() => parsePoolerUrl('postgresql://postgres:x@db.abc.supabase.co:5432/postgres'));
  });
});

describe('production secret', () => {
  it('requires a strong JWT_SECRET', (t) => {
    const { NODE_ENV, JWT_SECRET } = process.env;
    t.after(() => {
      process.env.NODE_ENV = NODE_ENV;
      if (JWT_SECRET === undefined) delete process.env.JWT_SECRET;
      else process.env.JWT_SECRET = JWT_SECRET;
    });
    process.env.NODE_ENV = 'production';
    for (const weak of ['', 'short', 'a'.repeat(64)]) {
      process.env.JWT_SECRET = weak;
      assert.throws(assertSecretConfigured, /JWT_SECRET/);
    }
    process.env.JWT_SECRET = 'k3J9-vQz81LmXw7RtY2bNc5HsDf0GpEa';
    assert.doesNotThrow(assertSecretConfigured);
  });
});

describe('order timestamps', () => {
  it('keeps explicit offsets and reads offset-less times as Sri Lanka time', () => {
    assert.equal(toTimestamp('2026-12-20T04:30:00.000Z').toISOString(), '2026-12-20T04:30:00.000Z');
    assert.equal(toTimestamp('2026-12-20T10:00:00+05:30').toISOString(), '2026-12-20T04:30:00.000Z');
    assert.equal(toTimestamp('2026-12-20T10:00:00.123456').toISOString(), '2026-12-20T04:30:00.123Z');
  });
});

describe('database failures', () => {
  const failingWith = (error) => ({
    query: async () => { throw error; },
    connect: async () => { throw error; },
  });

  it('answers 503 without leaking connection details', async () => {
    const failures = [
      Object.assign(new Error('connect ECONNREFUSED 10.0.0.5:5432'), { code: 'ECONNREFUSED' }),
      Object.assign(new Error('password authentication failed for user "fortbite_api"'), { code: '28P01' }),
      new Error('timeout exceeded when trying to connect'),
    ];
    for (const error of failures) {
      const res = await request(createApp(failingWith(error))).get('/api/v1/cafes');
      assert.equal(res.status, 503);
      assert.doesNotMatch(res.body.message, /10\.0\.0\.5|fortbite_api|password|timeout/);
    }
  });

  it('retries a transaction that loses a deadlock, and rolls back', async () => {
    const log = [];
    const client = { query: async (sql) => { log.push(sql); }, release: () => {} };
    let attempts = 0;
    const result = await withTransaction({ connect: async () => client }, async () => {
      attempts += 1;
      if (attempts === 1) throw Object.assign(new Error('deadlock'), { code: '40P01' });
      return 'done';
    });
    assert.equal(result, 'done');
    assert.deepEqual(log, ['BEGIN', 'ROLLBACK', 'BEGIN', 'COMMIT']);
  });
});
