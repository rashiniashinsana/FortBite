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
- Orders are saved to Hive first, shown as a QR counter pass, and pushed to `POST /api/orders/sync` when online. Reconnecting triggers an automatic sync.
- Conflicts: the server wins. A customer edit or cancellation is applied only while the order is still `pending`; otherwise the app keeps the cafe's version and says so.
- Guest orders stay on the device and are moved to your account when you sign in.
- The vendor menu is readable offline; changes to it need a connection.

## Running the backend

Requirements: Node.js 18+ and MySQL 8.

```powershell
cd backend
npm install
copy .env.example .env      # then fill in DB_* and JWT_SECRET
npm run db:init             # creates tables, seed cafes/menu and demo users
npm start                   # http://localhost:3000
```

If you already created the database from an older `schema.sql`, run `migrations/001_vendor_cafe_link.sql` once instead of `db:init`.

Demo accounts (password is `DEMO_PASSWORD` from `.env`, default `fortbite123`):

- `customer@fortbite.lk` — Customer
- `vendor@fortbite.lk` — Cafe Vendor for Pedlar Street Roasters

Backend tests: `npm test` (uses an in-memory fake database, no MySQL needed).

## Running the app

```powershell
flutter pub get
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000
```

`10.0.2.2` is the host machine from the Android emulator. On a physical phone use your PC's LAN IP (for example `http://192.168.1.20:3000`). The address can also be changed at runtime in Profile → Server address.

Build the APK: `flutter build apk --release --dart-define=API_BASE_URL=http://<your-ip>:3000`

Tests: `flutter test` · Static analysis: `flutter analyze`

## API

All routes are under `/api`. Authenticated routes need `Authorization: Bearer <token>`.

| Method | Path | Auth | Purpose |
| --- | --- | --- | --- |
| POST | `/auth/register` | – | Create customer or vendor account |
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
