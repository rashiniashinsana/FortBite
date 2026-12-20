/**
 * Read-only look at the database the db:* scripts would change: npm run db:check
 */
require('dotenv').config({ path: require('path').join(__dirname, '..', '.env') });

const { Client } = require('pg');
const { buildAdminConfig } = require('../config/database');
const { unavailableHint } = require('../utils/dbErrors');

async function main() {
  const { isLocal, ...config } = buildAdminConfig();
  const client = new Client(config);
  await client.connect();
  try {
    await client.query('BEGIN READ ONLY');
    const { rows: server } = await client.query(
      `SELECT current_setting('server_version') AS version,
              to_regnamespace('fortbite') IS NOT NULL AS fortbite,
              to_regclass('supabase_migrations.schema_migrations') IS NOT NULL AS history`
    );
    const { rows: tables } = await client.query(
      `SELECT schemaname || '.' || relname AS name, n_live_tup::int AS approximate_rows
       FROM pg_stat_user_tables
       WHERE schemaname IN ('public', 'fortbite') ORDER BY 1`
    );
    const { rows: migrations } = server[0].history
      ? await client.query('SELECT version, name FROM supabase_migrations.schema_migrations ORDER BY 1')
      : { rows: [] };
    console.log(JSON.stringify({
      project: config.user.split('.')[1] || '(not a pooler user)',
      host: config.host,
      database: config.database,
      certificateValidated: !isLocal,
      postgres: server[0].version,
      fortbiteSchemaExists: server[0].fortbite,
      appTables: tables,
      appliedMigrations: migrations,
    }, null, 2));
  } finally {
    await client.end();
  }
}

main().catch((err) => {
  console.error(JSON.stringify({ code: err.code, error: err.message, hint: unavailableHint(err) || undefined }));
  process.exit(1);
});
