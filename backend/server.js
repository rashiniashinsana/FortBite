require('dotenv').config();

const db = require('./db');
const { createApp } = require('./app');
const logger = require('./utils/logger');

const PORT = Number(process.env.PORT || 3000);

async function checkDatabaseConnection() {
  try {
    await db.query('SELECT 1');
    logger.info('MySQL connection verified', {
      host: process.env.DB_HOST || '127.0.0.1',
      database: process.env.DB_NAME || 'fortbite_db',
    });
  } catch (err) {
    logger.error('MySQL connection check failed', {
      code: err.code,
      error: err.message,
      hint: 'Update DB_PASSWORD in backend/.env and run "npm run db:init".',
    });
  }
}

createApp(db).listen(PORT, '0.0.0.0', () => {
  logger.info('FortBite API listening', { port: PORT });
  checkDatabaseConnection();
});
