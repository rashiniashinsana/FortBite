require('dotenv').config();

const { Pool } = require('pg');
const { buildConnectionConfig } = require('./config/database');
const logger = require('./utils/logger');

function createPool(connectionString = process.env.DATABASE_URL) {
  const pool = new Pool({
    ...buildConnectionConfig(connectionString),
    max: Number(process.env.DB_POOL_MAX || 10),
    idleTimeoutMillis: 30000,
    application_name: 'fortbite-api',
  });
  // Without a listener, a dropped idle connection would crash the process.
  pool.on('error', (err) => {
    logger.warn('Idle database connection lost', { code: err.code, error: err.message });
  });
  return pool;
}

module.exports = { createPool };
