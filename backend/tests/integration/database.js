process.env.NODE_ENV = 'test';

const { execFileSync } = require('node:child_process');
const crypto = require('node:crypto');
const path = require('node:path');
const { Client, Pool } = require('pg');

const { buildConnectionConfig } = require('../../config/database');

const adminUrl = process.env.TEST_DATABASE_URL;
const skip = adminUrl ? false : 'set TEST_DATABASE_URL to a local PostgreSQL server';

function runScript(name, args, env) {
  return execFileSync(process.execPath, [path.join(__dirname, '..', '..', 'scripts', name), ...args], {
    // Blank values stop dotenv from filling in the developer's real settings.
    env: { ...process.env, LOG_LEVEL: 'info', DATABASE_URL: '', DATABASE_CA_CERT: '', DATABASE_CA_CERT_PATH: '', ...env },
    encoding: 'utf8',
    stdio: 'pipe',
  });
}

/** Creates a throwaway database, migrated by the real script; never touches existing ones. */
async function createTestDatabase({ seed = true } = {}) {
  const { isLocal, ...server } = buildConnectionConfig(adminUrl, {});
  if (!isLocal) throw new Error('TEST_DATABASE_URL must point to a local server.');

  const name = `fortbite_test_${crypto.randomBytes(6).toString('hex')}`;
  const root = new Client(server);
  await root.connect();
  await root.query(`CREATE DATABASE ${name}`);

  const url = new URL(adminUrl);
  url.pathname = `/${name}`;
  const migrate = (args = []) => runScript('init-db.js', args, { MIGRATION_DATABASE_URL: url.href });
  try {
    // Roles are shared by the whole server, so test files must not create them at once.
    await root.query('SELECT pg_advisory_lock(20261220)');
    migrate(seed ? [] : ['--no-seed']);
    // Since PostgreSQL 16, creating a role does not imply permission to act as it.
    await root.query('GRANT fortbite_api TO CURRENT_USER');
    await root.query('SELECT pg_advisory_unlock(20261220)');
  } catch (err) {
    await root.query(`DROP DATABASE ${name} WITH (FORCE)`);
    await root.end(); // An open connection would keep the test process alive forever.
    throw err;
  }

  const config = { ...server, database: name };
  const admin = new Pool({ ...config, max: 2 });
  // The app runs with exactly the permissions it has in production.
  const api = new Pool({ ...config, max: 10, options: '-c role=fortbite_api' });

  // DROP DATABASE ... FORCE may cut connections that are still closing.
  for (const pool of [admin, api]) pool.on('error', () => {});

  return {
    admin,
    api,
    migrate,
    url: url.href,
    async drop() {
      await Promise.all([admin.end(), api.end()]);
      await root.query(`DROP DATABASE ${name} WITH (FORCE)`);
      await root.end();
    },
  };
}

module.exports = { createTestDatabase, runScript, skip };
