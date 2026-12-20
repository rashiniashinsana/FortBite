/**
 * Makes an existing customer account the vendor for a cafe (or moves a vendor):
 *   npm run vendor:link -- owner@example.com 2
 * The person signs up as a Customer in the app first, so nobody handles their password.
 */
require('dotenv').config({ path: require('path').join(__dirname, '..', '.env') });

const { Client } = require('pg');
const { buildAdminConfig } = require('../config/database');
const logger = require('../utils/logger');
const { requireEmail, requirePositiveInt } = require('../utils/validation');

async function main() {
  const email = requireEmail(process.argv[2]);
  const cafeId = requirePositiveInt(process.argv[3], 'Cafe ID');
  const { isLocal, ...config } = buildAdminConfig();
  const client = new Client(config);
  await client.connect();
  try {
    const cafe = await client.query('SELECT name FROM fortbite.cafes WHERE id = $1', [cafeId]);
    if (cafe.rowCount === 0) throw new Error(`Cafe ${cafeId} does not exist.`);
    const { rowCount } = await client.query(
      "UPDATE fortbite.users SET role = 'vendor_admin', cafe_id = $1 WHERE lower(email) = $2",
      [cafeId, email]
    );
    if (rowCount === 0) throw new Error('No account uses that email. Ask them to sign up as a Customer first.');
    logger.info('Vendor linked', { userEmail: email, cafe: cafe.rows[0].name });
  } finally {
    await client.end();
  }
}

main().catch((err) => {
  logger.error('Could not link vendor', { code: err.code, error: err.message });
  process.exit(1);
});
