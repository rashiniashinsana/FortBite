require('dotenv').config();

const fs = require('fs');
const path = require('path');
const mysql = require('mysql2/promise');
const { hashPassword } = require('../utils/security');
const logger = require('../utils/logger');

const DEMO_PASSWORD = process.env.DEMO_PASSWORD || 'fortbite123';

async function main() {
  const connection = await mysql.createConnection({
    host: process.env.DB_HOST || '127.0.0.1',
    port: Number(process.env.DB_PORT || 3306),
    user: process.env.DB_USER || 'root',
    password: process.env.DB_PASSWORD || '',
    multipleStatements: true,
  });

  try {
    const sql = fs.readFileSync(path.join(__dirname, '..', 'schema.sql'), 'utf8');
    await connection.query(sql);
    logger.info('Applied schema.sql');

    const demoUsers = [
      ['Nimali Perera', 'customer@fortbite.lk', 'customer', null],
      ['Pedlar Street Roasters Admin', 'vendor@fortbite.lk', 'vendor_admin', 1],
    ];
    for (const [name, email, role, cafeId] of demoUsers) {
      await connection.query(
        'INSERT IGNORE INTO users (name, email, password_hash, role, cafe_id) VALUES (?, ?, ?, ?, ?)',
        [name, email, hashPassword(DEMO_PASSWORD), role, cafeId]
      );
    }
    logger.info('Seeded demo accounts', { emails: demoUsers.map((u) => u[1]) });
  } finally {
    await connection.end();
  }
}

main().catch((err) => {
  logger.error('Database initialisation failed', { error: err.message });
  process.exit(1);
});
