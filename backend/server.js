require('dotenv').config();

const { createPool } = require('./db');
const { createApp } = require('./app');
const { unavailableHint } = require('./utils/dbErrors');
const logger = require('./utils/logger');
const { assertSecretConfigured, isStrongSecret } = require('./utils/security');

const PORT = Number(process.env.PORT || 3000);

async function checkDatabaseConnection(db) {
  try {
    await db.query('SELECT 1 FROM fortbite.cafes LIMIT 1');
    logger.info('PostgreSQL connection verified');
  } catch (err) {
    logger.error('PostgreSQL connection check failed', {
      code: err.code,
      error: err.message,
      hint: unavailableHint(err) || 'Check DATABASE_URL in backend/.env.',
    });
  }
}

function main() {
  assertSecretConfigured();
  if (!isStrongSecret(process.env.JWT_SECRET || '')) {
    logger.warn('JWT_SECRET is missing or weak. Production requires 32+ random characters.');
  }

  const db = createPool();
  const server = createApp(db).listen(PORT, '0.0.0.0', () => {
    logger.info('FortBite API listening', { port: PORT });
    checkDatabaseConnection(db);
  });

  for (const signal of ['SIGTERM', 'SIGINT']) {
    process.once(signal, () => {
      server.close(() => db.end().finally(() => process.exit(0)));
    });
  }
}

try {
  main();
} catch (err) {
  logger.error('FortBite API could not start', { error: err.message });
  process.exit(1);
}
