const { isRetryable } = require('./dbErrors');

const MAX_ATTEMPTS = 3;

async function runOnce(db, work) {
  const client = await db.connect();
  let broken;
  try {
    await client.query('BEGIN');
    const result = await work(client);
    await client.query('COMMIT');
    return result;
  } catch (err) {
    try {
      await client.query('ROLLBACK');
    } catch (rollbackError) {
      broken = rollbackError; // Connection is unusable; drop it from the pool.
    }
    throw err;
  } finally {
    client.release(broken);
  }
}

/** Runs `work` atomically, retrying when PostgreSQL picks it as a deadlock victim. */
async function withTransaction(db, work) {
  for (let attempt = 1; ; attempt += 1) {
    try {
      return await runOnce(db, work);
    } catch (err) {
      if (!isRetryable(err) || attempt >= MAX_ATTEMPTS) throw err;
    }
  }
}

module.exports = { withTransaction };
