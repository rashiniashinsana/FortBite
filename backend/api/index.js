// Entry point on Vercel, where the platform runs the server. Elsewhere use server.js.
const { attachDatabasePool } = require('@vercel/functions');

const { createApp } = require('../app');
const { createPool } = require('../db');
const { assertSecretConfigured } = require('../utils/security');

assertSecretConfigured();

// Instances are suspended between requests, so idle connections must close first.
const db = createPool(process.env.DATABASE_URL, { max: 5, idleTimeoutMillis: 5000 });
attachDatabasePool(db);

module.exports = createApp(db);
