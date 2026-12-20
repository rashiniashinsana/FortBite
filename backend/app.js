const cors = require('cors');
const express = require('express');

const createAuthRouter = require('./routes/auth');
const createCafesRouter = require('./routes/cafes');
const createOrdersRouter = require('./routes/orders');
const createVendorRouter = require('./routes/vendor');
const { isBadInput, unavailableHint } = require('./utils/dbErrors');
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
    const hint = unavailableHint(err);
    if (hint) {
      logger.error('Database unavailable during request', {
        code: err.code,
        method: req.method,
        path: req.originalUrl,
        error: err.message,
        hint,
      });
      return res.status(503).json({
        message: 'The FortBite database is temporarily unavailable. Please try again shortly.',
      });
    }
    if (isBadInput(err)) {
      return res.status(400).json({ message: 'The request contains a value that cannot be saved.' });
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
