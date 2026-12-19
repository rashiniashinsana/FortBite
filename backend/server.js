require('dotenv').config();

const db = require('./db');
const { createApp } = require('./app');
const logger = require('./utils/logger');

const PORT = Number(process.env.PORT || 3000);

createApp(db).listen(PORT, '0.0.0.0', () => {
  logger.info('FortBite API listening', { port: PORT });
});
