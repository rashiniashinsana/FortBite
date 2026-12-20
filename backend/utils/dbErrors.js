const UNAVAILABLE_HINTS = {
  // Reachability
  ECONNREFUSED: 'Nothing is listening at the DATABASE_URL host and port.',
  ECONNRESET: 'The database closed the connection.',
  EPIPE: 'The database closed the connection.',
  ENOTFOUND: 'The DATABASE_URL host does not resolve. Check the Supabase project is not paused.',
  EAI_AGAIN: 'DNS lookup for the DATABASE_URL host failed.',
  ETIMEDOUT: 'The connection timed out. Check the network and Supabase network restrictions.',
  ENETUNREACH: 'The direct Supabase host is IPv6-only. Use the Session pooler connection string.',
  EHOSTUNREACH: 'The direct Supabase host is IPv6-only. Use the Session pooler connection string.',
  // TLS
  SELF_SIGNED_CERT_IN_CHAIN: 'Set DATABASE_CA_CERT_PATH to the CA certificate from the Supabase dashboard.',
  UNABLE_TO_VERIFY_LEAF_SIGNATURE: 'Set DATABASE_CA_CERT_PATH to the CA certificate from the Supabase dashboard.',
  UNABLE_TO_GET_ISSUER_CERT_LOCALLY: 'Set DATABASE_CA_CERT_PATH to the CA certificate from the Supabase dashboard.',
  ERR_TLS_CERT_ALTNAME_INVALID: 'The certificate does not match the DATABASE_URL host.',
  CERT_HAS_EXPIRED: 'The database certificate or the configured CA certificate has expired.',
  // Authentication and setup
  '28P01': 'Wrong user or password in DATABASE_URL.',
  28000: 'The DATABASE_URL role may not log in. Run "npm run db:migrate".',
  '3D000': 'The database in DATABASE_URL does not exist.',
  '3F000': 'The fortbite schema is missing. Run "npm run db:migrate".',
  '42P01': 'A fortbite table is missing. Run "npm run db:migrate".',
  42501: 'The DATABASE_URL role lacks a permission. Run "npm run db:migrate".',
  // Capacity and restarts
  53300: 'Too many database connections. Lower DB_POOL_MAX.',
  57014: 'A query exceeded the statement timeout.',
  '57P01': 'The database is restarting.',
  '57P02': 'The database is restarting.',
  '57P03': 'The database is starting up.',
};

// Values PostgreSQL rejects but MySQL stored or coerced (e.g. NUL bytes, overflow).
const BAD_INPUT_CODES = new Set(['22001', '22003', '22021', '22P02', '22P05', '23514']);

/** Operator hint when the database is unusable, or null for other errors. Never sent to clients. */
function unavailableHint(err) {
  if (UNAVAILABLE_HINTS[err.code]) return UNAVAILABLE_HINTS[err.code];
  // pg raises these without a code; Supabase's pooler reports bad tenants as XX000.
  if (/timeout exceeded when trying to connect|Connection terminated/i.test(err.message || '')) {
    return 'The connection was lost or timed out.';
  }
  if (/tenant or user not found/i.test(err.message || '')) {
    return 'Pooler usernames must look like fortbite_api.<project-ref>.';
  }
  return null;
}

const isBadInput = (err) => BAD_INPUT_CODES.has(err.code);
const isUniqueViolation = (err) => err.code === '23505';
const isForeignKeyViolation = (err) => err.code === '23503';
const isRetryable = (err) => err.code === '40P01' || err.code === '40001';

module.exports = { isBadInput, isForeignKeyViolation, isRetryable, isUniqueViolation, unavailableHint };
