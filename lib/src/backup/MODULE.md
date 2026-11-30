# backup

**Path:** `lib/src/backup/` · **Layer:** feature · **Status:** Milestone 7 done

Backup, restore, and storage usage — Settings → **Backup & storage** (`BackupRoute`, `ui/backup_page.dart`).

## Backup file

One `.zip` named `lead_tracker_backup_<date>_<time>.zip`:

- `manifest.json` — format + version, created at, schema version, counts, each recording's path / SHA-256 / size, recordings already missing.
- `lead_tracker.db` — a consistent snapshot via `VACUUM INTO` (fallback: checkpoint + copy on old SQLite).
- `recordings/lead_<id>/…` — every saved recording, stored uncompressed (audio is already compressed). Streamed from disk; never all in memory.

**Back up now** builds it in the cache, then Android's "Save to…" screen (`DocumentSaver` → `DocumentBridge.kt`, Storage Access Framework) streams it where the user chooses — Downloads, Drive, a USB stick. No storage permission. The cache copy is deleted afterwards; `last_backup_at` is saved.

## Restore

**Restore from a backup…** → pick a `.zip` → `BackupService.inspect` checks, without changing anything:

- it is a zip with `manifest.json` + `lead_tracker.db`; no entry escapes the folder (`..`, absolute paths);
- format and schema version are not newer than this app;
- the database passes `PRAGMA quick_check` and has every table;
- every recording file exists and matches its SHA-256 (mismatches are listed, not fatal).

The user then confirms **replacing all data** (no merging). `BackupController.restore`:

1. saves a **safety backup** of the current data in `filesDir/safety_backups` (newest 3 kept);
2. `applyRestore` stages the database and recordings next to the live ones, closes the database, and swaps by **renaming only** — any failure renames everything back;
3. restarts the app (`RestartMode.process`), which reopens/migrates the database and rebuilds reminders. If the restart is refused, the screen reopens the data in place.

## Storage

`StorageService.measure()`: database, saved recordings, **unused recording files** (no row points to them), shared recordings waiting, safety copies, pre-upgrade database copies, temporary work folders. Cleanups: remove unused recording files (never `.part` files or files changed in the last 10 minutes — an import may be mid-way), delete safety / upgrade copies, clear temporary files. All cleanups are disabled while an import or recording save runs. Saved recordings are only deleted from the player.

## Providers

`backupServiceProvider`, `storageServiceProvider`, `storageUsageProvider`, `backupControllerProvider` (state = current step text) — `exportBackup`, `pickAndInspect`, `inspectFile`, `discard`, `restore`, cleanups. `formatBytes`.

## Depends on

`core/instances/app_paths.dart`, `document_saver.dart`, `app_restarter.dart`, `file_picker_service.dart`, `settings` (`recordBackup`), `recordings` (`sha256OfFile`).

## Tests

`test/backup/` — round trip, restore on a fresh install, missing / damaged recordings, not-a-backup and newer-version rejections, zip-slip, safety-backup pruning, storage measuring and safe cleanup, controller (save / cancel / restore with safety copy and restart).
