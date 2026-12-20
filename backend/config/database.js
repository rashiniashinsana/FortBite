const fs = require('fs');
const path = require('path');

const LOCAL_HOSTS = new Set(['localhost', '127.0.0.1', '::1', '[::1]']);

function loadCaCertificate(env) {
  // Hosts without a filesystem can pass the PEM inline, with \n escapes.
  if (env.DATABASE_CA_CERT) return env.DATABASE_CA_CERT.replace(/\\n/g, '\n');
  if (env.DATABASE_CA_CERT_PATH) {
    return fs.readFileSync(path.resolve(__dirname, '..', env.DATABASE_CA_CERT_PATH), 'utf8');
  }
  return undefined;
}

/**
 * Turns a connection string into pg options. TLS with certificate and hostname
 * validation is mandatory for every non-local host and cannot be switched off.
 */
function buildConnectionConfig(connectionString, env = process.env) {
  if (!connectionString) {
    throw new Error('DATABASE_URL is not set. Copy backend/.env.example to backend/.env.');
  }
  let url;
  try {
    url = new URL(connectionString);
  } catch {
    // Never echo the value: it contains the password.
    throw new Error('The database URL is malformed. Percent-encode special characters in the password.');
  }
  if (!['postgres:', 'postgresql:'].includes(url.protocol)) {
    throw new Error('The database URL must start with postgresql://');
  }

  const ca = loadCaCertificate(env);
  const isLocal = LOCAL_HOSTS.has(url.hostname);
  return {
    host: url.hostname.replace(/^\[|\]$/g, ''),
    port: Number(url.port || 5432),
    user: decodeURIComponent(url.username),
    password: decodeURIComponent(url.password),
    database: decodeURIComponent(url.pathname.slice(1)) || 'postgres',
    // Query parameters are ignored on purpose: ?sslmode=no-verify would
    // otherwise silently disable certificate validation.
    ssl: isLocal && !ca ? false : { rejectUnauthorized: true, ...(ca ? { ca } : {}) },
    connectionTimeoutMillis: 5000,
    isLocal,
  };
}

/** Privileged connection for migrations and seeds; never used by the API server. */
function buildAdminConfig(env = process.env) {
  if (!env.MIGRATION_DATABASE_URL) {
    throw new Error('MIGRATION_DATABASE_URL is not set. See backend/.env.example.');
  }
  return buildConnectionConfig(env.MIGRATION_DATABASE_URL, env);
}

module.exports = { buildAdminConfig, buildConnectionConfig };
