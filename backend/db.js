require('dotenv').config();

const { Pool } = require('pg');
const { buildConnectionConfig } = require('./config/database');
const logger = require('./utils/logger');

function createPool(connectionString = process.env.DATABASE_URL, overrides = {}) {
  const pool = new Pool({
    ...buildConnectionConfig(connectionString),
    max: Number(process.env.DB_POOL_MAX || 10),
    // Opening a TLS connection to a distant region takes over a second; reuse them.
    idleTimeoutMillis: 5 * 60 * 1000,
    keepAlive: true,
    application_name: 'fortbite-api',
    ...overrides,
  });
  // Without a listener, a dropped idle connection would crash the process.
  pool.on('error', (err) => {
    logger.warn('Idle database connection lost', { code: err.code, error: err.message });
  });
  return pool;
}

module.exports = { createPool };
