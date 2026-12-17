# Fieldbook — Architecture

## Stack and constraints
Flutter stable installed locally, Dart, Material 3 with bespoke theme, Riverpod (without code generation), sqflite + path, connectivity_plus, uuid. Add flutter_svg or lottie only if actual local assets need them. Use flutter_test; optionally sqflite_common_ffi for real SQLite tests on desktop if environment supports it. Check installed SDK and compatible package APIs before choosing versions. Commit pubspec.lock. Android emulator is primary target; do not claim web support (sqflite mobile setup is not web-ready) or tested iOS support without running it.

## Lightweight layout
```
lib/
  main.dart
  app.dart
  core/theme/
  features/visits/
    model/visit.dart
    data/visit_database.dart
    data/visit_repository.dart
    data/fake_visit_api.dart
    sync/sync_service.dart
    presentation/visit_providers.dart
    presentation/today_screen.dart
    presentation/log_visit_screen.dart
    presentation/widgets/
assets/
  illustrations/
  icons/
  animations/
test/
```
Adjust filenames for clarity; avoid empty scaffolding, generated boilerplate and unnecessary use-case layers.

## Responsibilities
UI observes repository-derived state through providers. Repository owns all durable mutations and publishes updates after committed writes. Database is the single source of truth, not a second in-memory visit list. Sync service depends on repository, API, connectivity signal, clock/retry scheduling abstraction as needed for deterministic tests. Fake API is injected. Initialize SQLite once, initialize and dispose subscriptions/timers with app lifecycle, handle async errors and avoid setState after disposal. Use parameterized SQL.

## Data model (SQLite v1)
`visits`: id TEXT PRIMARY KEY (UUID v4), shop_name TEXT NOT NULL, outcome TEXT NOT NULL, note TEXT NOT NULL DEFAULT '', created_at INTEGER NOT NULL (UTC epoch ms), sync_status TEXT NOT NULL (pending/synced), attempt_count INTEGER NOT NULL DEFAULT 0, next_retry_at INTEGER NULL, synced_at INTEGER NULL, last_error TEXT NULL. Optional photo_path only if implemented. Index created_at and pending retry lookup if useful. Persist pending/synced only; derive syncing and retry-pending UI from active IDs and retry metadata. This avoids stranded persistent syncing states after crashes.

Today query uses local midnight and next local calendar midnight converted to epoch ms (not a fixed 24h interval). Sync query covers all pending rows independent of date. Stable order by creation time and ID. Use transactions for related updates. Never delete records on sync success or failure.

## Setup
In an empty project directory: `flutter create --project-name fieldbook --org com.example .` (do not overwrite existing source). `flutter run` automatically resolves dependencies; requires configured Flutter SDK and running device/emulator. Tests: `flutter test`; static checks: `flutter analyze`; formatting: `dart format lib test`. No API keys, network service or build-time secret required. Initial SDK/package download may require internet.
