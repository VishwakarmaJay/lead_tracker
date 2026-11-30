# core

**Path:** `lib/core/` · **Layer:** infrastructure

`core` never imports a feature. The only `src/` imports allowed are `src/theme` (for `context.dart`) and `src/shared/components` (for `async_value.dart`), the same as hedged.

## Contents

| Folder | What lives here |
| --- | --- |
| `database/schema.dart` | Schema v1 SQL (frozen), `currentSchemaVersion`, default settings rows |
| `database/migrations/migrations.dart` | `appMigrations` — one step per version above 1 (empty today) |
| `database/app_database.dart` | `openAppDatabase()` — foreign keys on, create/migrate, backup before upgrade, `DatabaseTooNewException` on downgrade |
| `database/db_value.dart` | `DbValue` enums ↔ stable strings, `DateTime.toDb()` / `dateFromDb()` (UTC ms) |
| `instances/app_database_instance.dart` | `appDatabaseProvider` (keepAlive) — opens `<databases>/lead_tracker.db` |
| `utils/phone_normalizer.dart` | `PhoneNormalizer` → E.164 or null (default `+91`) |
| `constants/keys.dart` | `scaffoldMessengerKey` so notifiers can show snack bars |
| `error/app_exception.dart` | `AppException` + `ErrorType` (`database`, `file`, `permission`, `parse`, `platform`, `other`) |
| `extension/future.dart` | `Future.guard()` — maps database (unique/foreign-key/check messages, newer-database), file, platform, and format errors to `AppException` |
| `extension/async_value.dart` | `AsyncValue.unfold()` — error → `AppError` (AppException message), data → builder (kept on screen while refreshing), else `AppLoader` |
| `extension/context.dart` | `context.colors`, `context.text`, `context.isDark` |
| `extension/log.dart` | `.logInfo()`, `.logSuccess()`, `.logWarning()`, `.logError()` |
| `instances/shorebird_instance.dart` | `shorebirdProvider` (keepAlive) — `ShorebirdCodePush` |
| `instances/app_restarter.dart` | `appRestarterProvider` (keepAlive) — restart with `RestartMode.process` |
| `instances/phone_launcher.dart` | `phoneLauncherProvider` — `openDialer` (`tel:`, never places the call) and `openWhatsApp` (`wa.me`); injectable opener for tests |
| `instances/app_paths.dart` | `appPathsProvider` → `AppPaths`: databases, documents, files, cache dirs and derived paths (db file, migration backups, recordings, share inbox, safety backups). Overridden with temp dirs in tests |
| `instances/document_saver.dart` | `documentSaverProvider` — `save(path, suggestedName)`: Android "Save to…" (SAF) via `DocumentBridge.kt`, streamed; false if the user backs out |
| `instances/app_database_instance.dart` (also) | `sqliteFactoryProvider` — the SQLite factory for opening other database files (backup checks); FFI in tests |
| `instances/notification_service.dart` | `notificationServiceProvider` (keepAlive) — `ReminderNotifications` interface + `LocalReminderNotifications` (flutter_local_notifications): initialize with tap handler, launch payload, permission check/request, schedule (inexact, UTC instant), cancel, cancelAll. Tests use `FakeNotifications` |
| `instances/file_picker_service.dart` | `filePickerServiceProvider` — `pickSpreadsheet()` (`.xlsx`/`.csv`, 20 MB cap, clears picker temp files) → `PickedFile(name, bytes)`; `pickAudio()` → `PickedAudio(path, name, size)` (not read into memory); `clearTemporaryFiles()` |
| `utils/formatters.dart` | `formatTime`, `formatDate`, `formatDateTime` (Today/Yesterday), `formatCallDuration` |
| `instances/share_bridge.dart` | `shareBridgeProvider` (keepAlive) + `SharedFilePayload` — Dart side of the Kotlin share bridge: `takePending`, `listCached` (durable inbox), `deleteCached`, `onSharesQueued` |

## Notes

- `AppRestarter` and `ShorebirdCodePush` are providers so tests can override them (`test/update/fakes.dart`).
- Share bridge channels: method `lead_tracker/share` (`takePending`, `deleteCached`), event `lead_tracker/share/events` (signal only). Kotlin: `android/app/src/main/kotlin/com/vishwakarmajay/leadtracker/ShareBridge.kt`.
