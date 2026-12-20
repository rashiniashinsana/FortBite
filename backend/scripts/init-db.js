/**
 * Applies supabase/migrations in order, gives the API role its login, and loads
 * the sample cafes. Re-runnable and non-destructive: nothing is dropped.
 *
 *   npm run db:init      migrations + sample cafes and menu
 *   npm run db:migrate   migrations only
 */
require('dotenv').config({ path: require('path').join(__dirname, '..', '.env') });

const crypto = require('crypto');
const fs = require('fs');
const path = require('path');
const { Client } = require('pg');
const { buildAdminConfig, buildConnectionConfig } = require('../config/database');
const { unavailableHint } = require('../utils/dbErrors');
const logger = require('../utils/logger');

const SUPABASE_DIR = path.join(__dirname, '..', '..', 'supabase');
const API_ROLE = 'fortbite_api';
const MIN_ROLE_PASSWORD_LENGTH = 16;

/** Same history table as the Supabase CLI, so `supabase db push` stays interchangeable. */
async function applyMigrations(client) {
  await client.query('CREATE SCHEMA IF NOT EXISTS supabase_migrations');
  await client.query(
    `CREATE TABLE IF NOT EXISTS supabase_migrations.schema_migrations (
       version text NOT NULL PRIMARY KEY, statements text[], name text)`
  );
  const { rows } = await client.query('SELECT version FROM supabase_migrations.schema_migrations');
  const applied = new Set(rows.map((row) => row.version));

  const directory = path.join(SUPABASE_DIR, 'migrations');
  const files = fs.readdirSync(directory).filter((file) => /^\d+_.+\.sql$/.test(file)).sort();
  for (const file of files) {
    const [, version, name] = file.match(/^(\d+)_(.+)\.sql$/);
    if (applied.has(version)) continue;
    const sql = fs.readFileSync(path.join(directory, file), 'utf8');
    await client.query('BEGIN');
    try {
      await client.query(sql);
      await client.query(
        'INSERT INTO supabase_migrations.schema_migrations (version, name, statements) VALUES ($1, $2, $3)',
        [version, name, [sql]]
      );
      await client.query('COMMIT');
    } catch (err) {
      await client.query('ROLLBACK');
      err.message = `${file}: ${err.message}`;
      throw err;
    }
    logger.info('Applied migration', { file });
  }
}

/** SCRAM verifier, so the plaintext password never reaches the server or its DDL log. */
function scramVerifier(password) {
  const iterations = 4096;
  const salt = crypto.randomBytes(16);
  const salted = crypto.pbkdf2Sync(password, salt, iterations, 32, 'sha256');
  const hmac = (message) => crypto.createHmac('sha256', salted).update(message).digest();
  const storedKey = crypto.createHash('sha256').update(hmac('Client Key')).digest('base64');
  const serverKey = hmac('Server Key').toString('base64');
  return `SCRAM-SHA-256$${iterations}:${salt.toString('base64')}$${storedKey}:${serverKey}`;
}

/** Enables login for the API role with the password from DATABASE_URL. */
async function configureApiRole(client) {
  if (!process.env.DATABASE_URL) {
    logger.warn('DATABASE_URL is not set, so the API role still has no login.');
    return;
  }
  const { user, password } = buildConnectionConfig(process.env.DATABASE_URL);
  // Supabase's pooler appends the project ref: fortbite_api.<project-ref>
  if (user.split('.')[0] !== API_ROLE) {
    logger.warn(`DATABASE_URL does not use the least-privileged "${API_ROLE}" role.`);
    return;
  }
  // Printable ASCII only: anything else needs SASLprep normalisation.
  if (password.length < MIN_ROLE_PASSWORD_LENGTH || !/^[\x21-\x7e]+$/.test(password)) {
    throw new Error(
      `The ${API_ROLE} password in DATABASE_URL must be at least ${MIN_ROLE_PASSWORD_LENGTH} ASCII characters.`
    );
  }
  await client.query(`ALTER ROLE ${API_ROLE} LOGIN PASSWORD '${scramVerifier(password)}'`);
  logger.info('API role login configured', { role: API_ROLE });
}

async function main() {
  const { isLocal, ...config } = buildAdminConfig();
  const client = new Client(config);
  await client.connect();
  try {
    await applyMigrations(client);
    await configureApiRole(client);
    if (!process.argv.includes('--no-seed')) {
      await client.query(fs.readFileSync(path.join(SUPABASE_DIR, 'seed.sql'), 'utf8'));
      logger.info('Sample cafes and menu are in place');
    }
  } finally {
    await client.end();
  }
}

main().catch((err) => {
  logger.error('Database initialisation failed', {
    code: err.code,
    error: err.message,
    hint: unavailableHint(err) || undefined,
  });
  process.exit(1);
});
