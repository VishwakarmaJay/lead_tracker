# settings

**Path:** `lib/src/settings/` · **Layer:** feature

## Data

- `data/models/app_settings.dart` — `AppSettingKey` (stable table keys) and typed `AppSettings` (falls back to defaults for missing/unreadable values).
- `data/settings_repository.dart` — `SettingsRepository`: `readAll`, `read`, `write` (insert-or-replace).

## Providers

- `settingsProvider` (keepAlive, `Settings` notifier) — loaded during startup. `setThemeMode` saves optimistically and rolls back on failure.
- `appInfoProvider` — version, build, Shorebird patch number.

The theme mode (`src/theme`) reads from and saves through `settingsProvider`.

## UI

`SettingsPage` (`SettingsRoute`, tab): theme mode, **Follow-up reminders** switch, **Shared files** link, **Backup & storage** (shows the last backup time; opens `BackupRoute`), version. Later: default country code, call-history status.

`AppSettingKey.lastBackupAt` (`last_backup_at`, UTC ms) — written by `Settings.recordBackup` after a backup is saved. A new key in the key/value table; no schema change.

**Reminders switch:** `Settings.setRemindersEnabled(enabled:)` asks for the notification permission only when turning on (skipped if Android already allows it). Denied → stays off, returns `permissionDenied`, and the page explains where to allow it. On/off → saves `notification_enabled` and rebuilds all reminders. `systemNotificationsAllowedProvider` shows a warning when reminders are on but Android notifications are off for the app.

## Tests

`test/settings/settings_test.dart` (including theme persisting across sessions).
