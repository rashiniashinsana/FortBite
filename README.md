# FortBite — Galle Fort Artisan Food Companion

An offline-first Flutter app for discovering and ordering from artisan cafes inside the Galle Fort ramparts, where thick walls create mobile dead zones. Built for CI6330 Coursework 2 (Domain 2: Food & Drink).

## Features

| Screen | Role | What it does |
| --- | --- | --- |
| Sign in / Sign up | All | Customer or Cafe Vendor accounts, plus Offline Guest Mode |
| Discover | Customer | Cafe directory with search, Vegan/Halal filters, cached for offline use |
| Cafe detail | Customer | Menu by category, custom `QuantityStepper`, add to cart |
| Cart | Customer | Validated table/note form; places the order online or queues it offline |
| Your Orders | Customer | History, counter QR pass, edit/cancel while pending, manual sync |
| Edit order | Customer | Change quantities, table and note (PUT) |
| Brew Guide | Customer | Ceylon brewing recipes |
| Passport | Customer | Loyalty stamps earned per order, redeem a free coffee |
| Your Menu | Vendor | Menu CRUD: create, edit, stock toggle, delete with confirmation |
| Incoming Orders | Vendor | Move orders pending → preparing → ready → completed |
| Profile | All | Account, pending sync count, server address, sign out |

## Quick start

With a Supabase project and `backend/.env` already set up (see [Database](#database-supabase-postgresql)):

```bash
cd backend
npm install
npm run db:check    # optional: shows which database is in use
npm start           # keep this running
```

Then, with an Android emulator open, in a second terminal at the repository root:

```bash
flutter pub get
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000
```

Demo sign-ins, created by `npm run db:seed:demo`, use the `DEMO_PASSWORD` in your `backend/.env`:

| Role | Email |
| --- | --- |
| Customer | `customer@fortbite.lk` |
| Cafe Vendor (Pedlar Street Roasters) | `vendor@fortbite.lk` |

To demonstrate offline ordering: sign in, turn on airplane mode, place an order, then turn airplane mode off. The order changes from **Queued** to **Synced** by itself.

## Architecture

Feature-first Clean Architecture with Riverpod:

```
lib/
  core/            constants, theme, network (Dio + error mapping), storage (Hive), widgets, validators
  features/<name>/
    data/          datasources (remote: Dio, local: Hive), models, repository implementations
    domain/        entities, repository contracts, use cases (Either<Failure, T>)
    presentation/  providers (Riverpod Notifiers), screens, widgets
```

Features: `auth`, `food_directory`, `orders`, `vendor_admin`, `loyalty`, `brew_guide`.

### Offline behaviour

- Cafes and menus are cached in Hive; the directory works with no signal.
- Orders are saved to Hive first, shown as a QR counter pass, and pushed to `POST /api/v1/orders/sync` when online. Reconnecting, signing in or reopening the app sends the queue automatically, five orders at a time.
- Conflicts: the server wins. A customer edit or cancellation is applied only while the order is still `pending`; otherwise the app keeps the cafe's version and says so.
- Each order has a UUID made on the phone, so retries never create duplicates. The server sets item prices from the menu; edits keep the price already agreed.
- Queued orders sync independently: one that cannot be accepted (for example, its item left the menu) stays queued to edit or cancel, and the rest go through.
- Guest orders stay on the device and are moved to your account when you sign in.
- Customers see vendor menu changes after pulling to refresh or reopening the app.
- The vendor menu is readable offline; changes to it need a connection.

## Database: Supabase PostgreSQL

```
Flutter app ── HTTPS ──> Express API (/api/v1) ── TLS ──> Supabase PostgreSQL
   └─ Hive (offline cache + order queue)
```

The app never connects to the database. Tables live in a private `fortbite` schema that the Supabase Data API does not expose; row level security and grants limit access to one role, `fortbite_api`. Supabase Auth is not used.

### 1. Create the project

1. Create a project at [supabase.com/dashboard](https://supabase.com/dashboard) and save the database password.
2. Choose **Connect** and copy the **Session pooler** connection string (port 5432). The direct host is IPv6-only on most plans.
3. In the database settings, under **SSL Configuration**, turn on **Enforce SSL** and download the CA certificate, for example to `backend/supabase-ca.crt`.

### 2. Configure the backend

Requirements: Node.js 18+.

```bash
cd backend
npm install
npm run env:setup   # asks for the pooler string and password, writes backend/.env
npm run db:check    # read-only: shows which project you are about to change
```

Or copy `.env.example` to `backend/.env` (git-ignored) and fill it in by hand:

| Variable | Purpose |
| --- | --- |
| `DATABASE_URL` | API connection. The session pooler string with the user changed to `fortbite_api.<project-ref>` and a **new** password you choose (16+ letters and digits) |
| `MIGRATION_DATABASE_URL` | The session pooler string as copied (user `postgres.<project-ref>`). Used only by the `db:*` and `vendor:link` scripts |
| `DATABASE_CA_CERT_PATH` | Path to the downloaded certificate, relative to `backend/` (or `DATABASE_CA_CERT` with the PEM text) |
| `JWT_SECRET` | Session signing key. Production refuses to start without 32+ random characters |
| `DB_POOL_MAX` | Optional, default 10 |

Percent-encode special characters in passwords (`@` becomes `%40`).

### 3. Create the tables and start

```bash
npm run db:init      # migrations, API role login, 3 sample cafes and 10 menu items
npm start            # http://localhost:3000
```

| Command | What it does |
| --- | --- |
| `npm run db:init` | Migrations plus sample data. Safe to repeat; never overwrites existing rows |
| `npm run db:migrate` | Migrations only |
| `npm run db:seed:demo` | Development only: creates `customer@fortbite.lk` and `vendor@fortbite.lk` with your `DEMO_PASSWORD`. Add `-- --allow-remote` for a development Supabase project |
| `npm run db:migrate-mysql` | Copies an existing MySQL database (below) |
| `npm run db:clean-test-data` | Lists accounts left by automated tests; deletes nothing (below) |
| `npm run vendor:link -- <email> <cafe-id>` | Makes an existing account the vendor for a cafe |

Migrations are in `supabase/migrations/` and share the Supabase CLI's history table, so `supabase db push` also works. Never run `supabase db reset --linked`: it erases the database.

### Vendor accounts

Anyone could previously register as the vendor of any cafe. Now the cafe owner signs up as a **Customer**, an operator runs `npm run vendor:link`, and the owner signs in again as **Cafe Vendor**. For development, `ALLOW_VENDOR_SELF_REGISTRATION=true` restores in-app vendor sign-up; it is ignored when `NODE_ENV=production`.

### Moving existing MySQL data

MySQL is only read, never changed. Start from an empty project:

```bash
npm run db:migrate                      # not db:init: the sample rows would clash
npm run db:migrate-mysql -- --dry-run   # checks the data, writes nothing
npm run db:migrate-mysql
```

Set `MYSQL_*` in `.env` first (old `DB_*` values are also recognised). Stop the old API so no orders arrive mid-copy. The script keeps IDs, password hashes and relationships, checks row counts and order totals, continues the ID sequences, and commits only if everything matches.

### Removing test data

Live sync tests create throwaway accounts (`live-…@example.com`, `latency-…@example.com`). To remove them:

1. Run `npm run db:check` and confirm the project, then take a backup if it holds real data.
2. Run `npm run db:clean-test-data` and read the list. Nothing is changed.
3. Run `npm run db:clean-test-data -- --delete=<number of accounts listed>`.

The deletion is permanent and all-or-nothing, and stops if the number differs. Demo accounts and their orders, other customers, cafes and menus are never matched.

### Deploying

The API runs at `https://fortbite-galle.vercel.app` on Vercel's free Hobby plan (non-commercial use only), in Dublin beside the database, in the project owner's Vercel account (`rashini-vithanages-projects`). `api/index.js` is the entry point there, `vercel.json` holds the settings, and `.vercelignore` keeps everything but the API code out of GitHub builds.

The project's root directory on Vercel is `backend`. Automatic deployments from GitHub are switched off (Settings > Git > Ignored Build Step is `exit 0`), so pushing to `main` does not change the live API.

Deploy from a separate clean clone, **never from your working folder**: the command uploads the whole folder, which there includes `.env` and the Android signing passwords. The separate sign-in folder keeps other Vercel accounts on the computer out of it.

Once per computer:

```bash
alias fortbite-vercel='vercel --global-config ~/.vercel-fortbite --scope rashini-vithanages-projects'
fortbite-vercel login
git clone https://github.com/rashiniashinsana/FortBite.git ~/fortbite-deploy
cd ~/fortbite-deploy
fortbite-vercel link --project fortbite-galle
```

To deploy what is on `main`, from the top of that clone:

```bash
git pull
fortbite-vercel deploy --prod --local-config backend/vercel.json
curl https://fortbite-galle.vercel.app/api/v1/health
```

To undo a bad deployment, run `fortbite-vercel rollback <previous deployment URL>`. After a rollback, new deployments do not go live by themselves: run `fortbite-vercel promote <new deployment URL>` once they are ready.

Production settings are stored in Vercel as secrets:

| Variable | Value |
| --- | --- |
| `DATABASE_URL` | The `fortbite_api` connection through the **transaction** pooler: the same string with port `6543` |
| `DATABASE_CA_CERT` | The text of the Supabase certificate |
| `JWT_SECRET` | Random, and different from the local one. Changing it signs everyone out |

A firewall rule allows 20 sign-in or sign-up requests a minute from each internet address.

Never store `MIGRATION_DATABASE_URL` or `DEMO_PASSWORD` there. Run migrations from your own machine before deploying.

On any other Node.js host, set the same variables plus `NODE_ENV=production`, install with `npm ci --omit=dev` and start with `npm start`. Keep `DB_POOL_MAX` × instances below your Supabase connection limit.

Free Supabase projects pause after about a week of low activity; resume them from the dashboard.

### Troubleshooting

The API answers `503` while the database is unusable and logs a `hint` with the cause.

| Log code | Fix |
| --- | --- |
| `SELF_SIGNED_CERT_IN_CHAIN`, `UNABLE_TO_VERIFY_LEAF_SIGNATURE` | Set `DATABASE_CA_CERT_PATH` |
| `ENETUNREACH`, `EHOSTUNREACH`, `ENOTFOUND` | Use the session pooler host; check the project is not paused |
| `28P01`, `28000` | Check the `DATABASE_URL` password, then run `npm run db:migrate` to set it on the role |
| `tenant or user not found` | Pooler users need the suffix: `fortbite_api.<project-ref>` |
| `42P01`, `3F000`, `42501` | Run `npm run db:migrate` |
| `53300` | Lower `DB_POOL_MAX` |

### Rolling back

The MySQL database is left untouched, so rolling back means running the previous code against it:

1. Copy `backend/.env` somewhere safe: older commits contain that file, so checking one out overwrites yours.
2. Stop the API and check out the last commit before the migration (`3cf62f2`).
3. Run `npm install`, restore the old `DB_*` settings, and `npm start`.
4. Point the app back via Profile → Server address if the URL changed.

Orders placed on Supabase after the switch are not copied back; export them first. Keep the Supabase project until you are sure.

### Backend tests

```bash
npm test
```

The integration tests need a **local** PostgreSQL server (such as `supabase start`). Each run creates and drops its own temporary database, and creates the `fortbite_api` role on that server.

```bash
TEST_DATABASE_URL=postgresql://postgres:postgres@127.0.0.1:54322/postgres npm run test:integration
```

Add `TEST_MYSQL_PORT` (and `TEST_MYSQL_USER`, `TEST_MYSQL_PASSWORD`) to include the MySQL migration test.

## Running the app

```bash
flutter pub get
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000
```

`10.0.2.2` is the host machine from the Android emulator. On a physical phone use your PC's LAN IP (for example `http://192.168.1.20:3000`). The address can also be changed at runtime in Profile → Server address.

### Building the release APK

Release builds use the hosted API and accept only HTTPS addresses. Signing details go in `android/key.properties` (git-ignored):

```properties
storeFile=/absolute/path/to/fortbite-release.jks
storePassword=...
keyAlias=fortbite
keyPassword=...
```

```bash
flutter build apk --release
```

The APK is written to `build/app/outputs/flutter-apk/app-release.apk`. Raise `version` in `pubspec.yaml` for each update. Back up the keystore and its password: updates signed with another key cannot be installed over the existing app. Without `key.properties` the build uses debug keys and must not be distributed.

To use another backend, add `--dart-define=API_BASE_URL=https://<your-api-host>`.

Requires a Flutter release with Dart 3.13.5 or newer (see `pubspec.yaml`).

Tests: `flutter test` · Static analysis: `flutter analyze`

To also test offline sync against a running development backend: `flutter test test/integration --dart-define=LIVE_API_URL=http://localhost:3000`

## API

All routes are under `/api/v1`. Authenticated routes need `Authorization: Bearer <token>`.

| Method | Path | Auth | Purpose |
| --- | --- | --- | --- |
| POST | `/auth/register` | – | Create a customer account (vendor: see above) |
| POST | `/auth/login` | – | Sign in, returns token |
| GET | `/auth/me` | user | Current account |
| GET | `/cafes` | – | Cafes with menus |
| GET | `/cafes/:id` | – | One cafe |
| GET | `/cafes/:id/menu` | – | Cafe menu |
| POST | `/orders/sync` | user | Upload queued orders (create, edit, cancel) |
| GET | `/orders/mine` | user | Order history |
| GET | `/orders/:uuid` | user | One order |
| PUT | `/orders/:uuid` | user | Edit a pending order |
| DELETE | `/orders/:uuid` | user | Cancel a pending order |
| GET | `/vendor/menu-items` | vendor | Own cafe menu |
| POST | `/vendor/menu-items` | vendor | Add menu item |
| PUT | `/vendor/menu-items/:id` | vendor | Update menu item |
| DELETE | `/vendor/menu-items/:id` | vendor | Delete menu item |
| GET | `/vendor/orders` | vendor | Orders for own cafe (`?status=`) |
| PATCH | `/vendor/orders/:uuid/status` | vendor | Advance order status |
