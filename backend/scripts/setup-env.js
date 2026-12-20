/**
 * Interactive helper that writes the Supabase settings to backend/.env:
 *   npm run env:setup
 * Passwords are typed without echo, stay on this machine and are never printed.
 * Other settings in an existing .env are kept, and the old file is backed up.
 */
const crypto = require('crypto');
const fs = require('fs');
const path = require('path');
const readline = require('readline');

const ENV_PATH = path.join(__dirname, '..', '.env');
const randomSecret = (bytes) => crypto.randomBytes(bytes).toString('base64url');

/** Validates the dashboard's Session pooler string; its password part is ignored. */
function parsePoolerUrl(input) {
  const match = input.trim().match(
    /^postgres(?:ql)?:\/\/postgres\.([a-z0-9]{20}):.*@([a-z0-9.-]+\.pooler\.supabase\.com):(\d+)\/postgres(?:\?.*)?$/
  );
  if (!match) {
    throw new Error('That is not a Session pooler string (postgresql://postgres.<ref>:...@...pooler.supabase.com:5432/postgres).');
  }
  const [, projectRef, host, port] = match;
  if (port !== '5432') throw new Error('That is the Transaction pooler. Choose Session pooler (port 5432).');
  return { projectRef, host };
}

function buildSettings({ projectRef, host }, databasePassword, caPath, current) {
  const apiPassword = randomSecret(24);
  return {
    DATABASE_URL: `postgresql://fortbite_api.${projectRef}:${apiPassword}@${host}:5432/postgres`,
    MIGRATION_DATABASE_URL: `postgresql://postgres.${projectRef}:${encodeURIComponent(databasePassword)}@${host}:5432/postgres`,
    DATABASE_CA_CERT_PATH: caPath,
    JWT_SECRET: randomSecret(48),
    ...(/^DEMO_PASSWORD=.{8,}$/m.test(current) ? {} : { DEMO_PASSWORD: randomSecret(9) }),
  };
}

function mergeEnv(current, settings) {
  const kept = current
    .split(/\r?\n/)
    .filter((line) => !Object.keys(settings).some((key) => line.startsWith(`${key}=`)));
  while (kept.length && kept[kept.length - 1].trim() === '') kept.pop();
  const added = Object.entries(settings).map(([key, value]) => `${key}=${value}`);
  return `${[...kept, ...added].join('\n')}\n`;
}

function createPrompt() {
  const rl = readline.createInterface({ input: process.stdin, output: process.stdout, terminal: process.stdin.isTTY });
  const write = rl._writeToOutput?.bind(rl);
  let hidden = false;
  if (write) rl._writeToOutput = (text) => { if (!hidden) write(text); };
  const lines = rl[Symbol.asyncIterator]();
  return {
    async ask(question, { secret = false } = {}) {
      process.stdout.write(question);
      hidden = secret;
      const { value = '' } = await lines.next();
      hidden = false;
      if (secret) process.stdout.write('\n');
      return value.trim();
    },
    close: () => rl.close(),
  };
}

async function main() {
  const prompt = createPrompt();
  try {
    const project = parsePoolerUrl(await prompt.ask('Session pooler string (leave [YOUR-PASSWORD] as it is): '));
    const password = await prompt.ask('Database password (hidden): ', { secret: true });
    if (!password) throw new Error('The database password is required.');
    const caPath = (await prompt.ask('CA certificate path [supabase-ca.crt]: ')) || 'supabase-ca.crt';
    const certificate = path.resolve(__dirname, '..', caPath);
    if (!fs.existsSync(certificate) || !fs.readFileSync(certificate, 'utf8').includes('BEGIN CERTIFICATE')) {
      throw new Error(`No certificate found at ${certificate}.`);
    }

    const current = fs.existsSync(ENV_PATH) ? fs.readFileSync(ENV_PATH, 'utf8') : '';
    if (current) {
      const backup = `${ENV_PATH}.backup-${new Date().toISOString().replace(/[:.]/g, '-')}`;
      fs.writeFileSync(backup, current, { mode: 0o600 });
      console.log(`Previous settings saved to ${path.basename(backup)}`);
    }
    fs.writeFileSync(ENV_PATH, mergeEnv(current, buildSettings(project, password, caPath, current)), { mode: 0o600 });
    fs.chmodSync(ENV_PATH, 0o600);
    console.log(`Wrote backend/.env for Supabase project ${project.projectRef}. Nothing has been sent to it yet.`);
  } finally {
    prompt.close();
  }
}

if (require.main === module) {
  main().catch((err) => {
    console.error(err.message);
    process.exit(1);
  });
}

module.exports = { buildSettings, mergeEnv, parsePoolerUrl };
