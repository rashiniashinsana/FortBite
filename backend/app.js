const cors = require('cors');
const express = require('express');

const createAuthRouter = require('./routes/auth');
const createCafesRouter = require('./routes/cafes');
const createOrdersRouter = require('./routes/orders');
const createVendorRouter = require('./routes/vendor');
const logger = require('./utils/logger');

function createApp(db) {
  const app = express();

  app.use(cors());
  app.use(express.json({ limit: '200kb' }));

  app.get('/api/v1/health', (req, res) => {
    res.status(200).json({ status: 'ok', service: 'FortBite API' });
  });

  app.use('/api/v1/auth', createAuthRouter(db));
  app.use('/api/v1/cafes', createCafesRouter(db));
  app.use('/api/v1/orders', createOrdersRouter(db));
  app.use('/api/v1/vendor', createVendorRouter(db));

  app.use((req, res) => {
    res.status(404).json({ message: `Route ${req.method} ${req.originalUrl} not found.` });
  });

  app.use((err, req, res, _next) => {
    if (err.type === 'entity.parse.failed') {
      return res.status(400).json({ message: 'Request body must be valid JSON.' });
    }
    const dbErrorMessages = {
      ER_ACCESS_DENIED_ERROR:
        'Database authentication failed. Check DB_USER and DB_PASSWORD in backend/.env.',
      ECONNREFUSED:
        'Cannot connect to MySQL. Ensure MySQL Server is running on DB_HOST:DB_PORT.',
      ER_BAD_DB_ERROR:
        'Database fortbite_db does not exist. Run "npm run db:init" in backend/.',
      ER_NO_SUCH_TABLE:
        'Database tables are missing. Run "npm run db:init" in backend/.',
    };

    if (err.code && dbErrorMessages[err.code]) {
      logger.error('Database error during request', {
        code: err.code,
        method: req.method,
        path: req.originalUrl,
        error: err.message,
      });
      return res.status(503).json({ message: dbErrorMessages[err.code] });
    }

    const statusCode = err.statusCode || 500;
    if (statusCode >= 500) {
      logger.error('Unhandled request error', {
        method: req.method,
        path: req.originalUrl,
        error: err.message,
      });
    }
    return res.status(statusCode).json({
      message: statusCode >= 500 ? 'Internal server error.' : err.message,
    });
  });

  return app;
}

module.exports = { createApp };
