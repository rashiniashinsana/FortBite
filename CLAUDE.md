# FortBite Project Rules
- Architecture: Feature-First Clean Architecture (`lib/core/` and `lib/features/<feature>/` with `domain/`, `data/`, `presentation/`).
- Tech Stack: Flutter (Material 3), `flutter_riverpod`, `hive` & `hive_flutter`, `dio`, `connectivity_plus`, `fpdart` (`Either<Failure, T>`), `uuid`, `qr_flutter`, `google_fonts`.
- Theme: Colonial Galle Fort espresso-brown palette (Primary: `#6F4E37`, Accent Gold: `#D4AF37`, Terracotta: `#C05A46`, Parchment: `#FAF6F0`).
- Backend API: Node.js + Express + MySQL REST API. Android Emulator base URL MUST be `http://10.0.2.2:3000/api/v1`.
- Offline-First: Cache cafes in `cafes_box` and queue offline orders in `pending_orders_box` (`isSynced` flag) with auto-sync via `connectivity_plus`.
- Git: Work on `dev` branch only. Keep Dart code clean without bloated comments.
