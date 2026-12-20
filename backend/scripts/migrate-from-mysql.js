/**
 * Copies an existing FortBite MySQL database into Supabase PostgreSQL.
 *
 *   npm run db:migrate-mysql -- --dry-run   check the data, write nothing
 *   npm run db:migrate-mysql                copy, verify, then commit
 *
 * MySQL is only ever read, inside a READ ONLY transaction. The PostgreSQL side is
 * a single transaction: if any check fails, nothing is written.
 */
require('dotenv').config({ path: require('path').join(__dirname, '..', '.env') });

const fs = require('fs');
const { Client } = require('pg');
const { buildAdminConfig } = require('../config/database');
const { unavailableHint } = require('../utils/dbErrors');
const logger = require('../utils/logger');

const BATCH_SIZE = 500;
const UUID_PATTERN = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const FLAGS = ['is_vegan', 'is_vegetarian', 'is_halal', 'is_gluten_free'];

// Parents before children, so foreign keys hold at every step.
const TABLES = {
  cafes: ['id', 'name', 'description', 'address', 'latitude', 'longitude', 'image_url', 'has_wifi',
    'has_ac', 'has_outdoor_seating', ...FLAGS, 'created_at', 'updated_at'],
  users: ['id', 'name', 'email', 'password_hash', 'role', 'cafe_id', 'created_at', 'updated_at'],
  menu_items: ['id', 'cafe_id', 'name', 'description', 'price_lkr', 'category', 'image_url',
    'is_available', ...FLAGS, 'is_organic', 'is_plastic_free', 'created_at', 'updated_at'],
  orders: ['id', 'order_uuid', 'user_id', 'cafe_id', 'cafe_name', 'total_amount', 'status',
    'is_synced', 'table_number', 'pickup_note', 'created_at', 'updated_at'],
  order_items: ['id', 'order_uuid', 'menu_item_id', 'name', 'unit_price_lkr', 'quantity', 'note'],
  reviews: ['id', 'cafe_id', 'user_id', 'rating', 'comment', 'created_at'],
};

function mysqlConfig(env = process.env) {
  // Falls back to the DB_* names used before the migration, so an old .env works.
  const host = env.MYSQL_HOST || env.DB_HOST || '127.0.0.1';
  const isLocal = ['127.0.0.1', 'localhost', '::1'].includes(host);
  return {
    host,
    port: Number(env.MYSQL_PORT || env.DB_PORT || 3306),
    user: env.MYSQL_USER || env.DB_USER,
    password: env.MYSQL_PASSWORD ?? env.DB_PASSWORD,
    database: env.MYSQL_DATABASE || env.DB_NAME || 'fortbite_db',
    dateStrings: true, // Keep exact values; never shift them through the local timezone.
    ...(isLocal
      ? { allowPublicKeyRetrieval: true } // Loopback only, so no one can intercept the key.
      : {
          ssl: {
            rejectUnauthorized: true,
            ...(env.MYSQL_CA_CERT_PATH ? { ca: fs.readFileSync(env.MYSQL_CA_CERT_PATH) } : {}),
          },
        }),
  };
}

async function readMysql() {
  let mysql;
  try {
    mysql = require('mysql2/promise');
  } catch {
    throw new Error('mysql2 is a development dependency. Run "npm install" without --omit=dev.');
  }
  const connection = await mysql.createConnection(mysqlConfig());
  try {
    await connection.query("SET time_zone = '+00:00'");
    await connection.query('START TRANSACTION WITH CONSISTENT SNAPSHOT, READ ONLY');
    const data = {};
    for (const table of Object.keys(TABLES)) {
      const [rows] = await connection.query(`SELECT * FROM \`${table}\` ORDER BY id`);
      data[table] = rows;
    }
    return data;
  } finally {
    await connection.end();
  }
}

/** The old API stored UTC in orders.created_at; TIMESTAMPs are UTC via SET time_zone. */
function toUtc(value) {
  return value ? `${value.replace(' ', 'T')}Z` : new Date().toISOString();
}

function convertRow(table, row) {
  const converted = {};
  for (const column of TABLES[table]) {
    if (column === 'created_at') converted[column] = toUtc(row.created_at);
    else if (column === 'updated_at') converted[column] = toUtc(row.updated_at || row.created_at);
    else converted[column] = row[column] ?? null; // Older schemas lack users.cafe_id.
  }
  if (table === 'cafes') converted.image_url ??= '';
  return converted;
}

/** Finds rows PostgreSQL would reject, so they can all be fixed in one go. */
function findProblems(data) {
  const problems = [];
  const userIds = new Set(data.users.map((u) => String(u.id)));
  const emails = new Map();
  for (const user of data.users) {
    const email = user.email.toLowerCase();
    if (emails.has(email)) problems.push(`users ${emails.get(email)} and ${user.id} share an email`);
    emails.set(email, user.id);
    if (user.role !== 'vendor_admin' && user.cafe_id) {
      problems.push(`user ${user.id} is a customer but is linked to cafe ${user.cafe_id}`);
    }
  }
  for (const item of data.menu_items) {
    if (Number(item.price_lkr) <= 0) problems.push(`menu item ${item.id} has no positive price`);
  }
  for (const order of data.orders) {
    if (!UUID_PATTERN.test(order.order_uuid)) problems.push(`order ${order.id} has an invalid UUID`);
    if (!userIds.has(order.user_id)) {
      problems.push(`order ${order.id} belongs to a user that does not exist (${order.user_id})`);
    }
  }
  for (const item of data.order_items) {
    if (Number(item.unit_price_lkr) <= 0 || item.quantity <= 0) {
      problems.push(`order item ${item.id} has no positive price or quantity`);
    }
  }
  return problems;
}

async function copyTable(client, table, rows) {
  const columns = TABLES[table].join(', ');
  for (let start = 0; start < rows.length; start += BATCH_SIZE) {
    const batch = rows.slice(start, start + BATCH_SIZE).map((row) => convertRow(table, row));
    await client.query(
      `INSERT INTO fortbite.${table} (${columns})
       SELECT ${columns} FROM jsonb_populate_recordset(NULL::fortbite.${table}, $1::jsonb)`,
      [JSON.stringify(batch)]
    );
  }
}

const sum = (rows, value) => rows.reduce((total, row) => total + Math.round(value(row) * 100), 0);

async function verify(client, data) {
  for (const [table, rows] of Object.entries(data)) {
    const { rows: result } = await client.query(
      `SELECT count(*)::int AS count, coalesce(sum(id), 0)::text AS ids FROM fortbite.${table}`
    );
    const expectedIds = rows.reduce((total, row) => total + BigInt(row.id), 0n).toString();
    if (result[0].count !== rows.length || result[0].ids !== expectedIds) {
      throw new Error(`${table}: expected ${rows.length} rows with matching IDs, found ${result[0].count}.`);
    }
    logger.info('Verified table', { table, rows: rows.length });
  }
  const { rows: money } = await client.query(
    `SELECT (SELECT coalesce(sum(total_amount) * 100, 0)::bigint::text FROM fortbite.orders) AS orders,
            (SELECT coalesce(sum(unit_price_lkr * quantity) * 100, 0)::bigint::text
             FROM fortbite.order_items) AS items`
  );
  if (
    money[0].orders !== String(sum(data.orders, (o) => Number(o.total_amount))) ||
    money[0].items !== String(sum(data.order_items, (i) => i.unit_price_lkr * i.quantity))
  ) {
    throw new Error('Order totals differ between MySQL and PostgreSQL.');
  }
}

async function resetSequences(client) {
  for (const table of Object.keys(TABLES)) {
    await client.query(
      `SELECT setval(pg_get_serial_sequence('fortbite.${table}', 'id'), max(id))
       FROM fortbite.${table} HAVING max(id) IS NOT NULL`
    );
  }
}

async function writePostgres(data) {
  const { isLocal, ...config } = buildAdminConfig();
  const client = new Client(config);
  await client.connect();
  try {
    await client.query('BEGIN');
    const names = Object.keys(TABLES).map((table) => `fortbite.${table}`);
    await client.query(`LOCK TABLE ${names.join(', ')} IN SHARE ROW EXCLUSIVE MODE`);
    for (const name of names) {
      const { rowCount } = await client.query(`SELECT 1 FROM ${name} LIMIT 1`);
      if (rowCount > 0) {
        throw new Error(
          `${name} already contains rows. Migrate into an empty database: run "npm run db:migrate" ` +
            '(without the sample data from db:init) on a new Supabase project.'
        );
      }
    }
    for (const [table, rows] of Object.entries(data)) await copyTable(client, table, rows);
    await verify(client, data);
    await resetSequences(client);
    await client.query('COMMIT');
  } catch (err) {
    await client.query('ROLLBACK').catch(() => {});
    throw err;
  } finally {
    await client.end();
  }
}

async function main() {
  const data = await readMysql();
  logger.info('Read MySQL', Object.fromEntries(Object.entries(data).map(([t, r]) => [t, r.length])));

  const problems = findProblems(data);
  if (problems.length > 0) {
    logger.error('MySQL data needs attention before it can be migrated', { problems });
    throw new Error(`Found ${problems.length} problem(s). Nothing was written.`);
  }
  if (process.argv.includes('--dry-run')) {
    logger.info('Dry run passed. Nothing was written.');
    return;
  }
  await writePostgres(data);
  logger.info('Migration complete. The MySQL database was not modified.');
}

main().catch((err) => {
  logger.error('MySQL migration failed', {
    code: err.code,
    error: err.message,
    hint: unavailableHint(err) || undefined,
  });
  process.exit(1);
});
