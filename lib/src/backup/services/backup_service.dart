import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter/foundation.dart';
import 'package:lead_tracker/core/database/schema.dart';
import 'package:lead_tracker/core/error/app_exception.dart';
import 'package:lead_tracker/core/extension/future.dart';
import 'package:lead_tracker/core/extension/log.dart';
import 'package:lead_tracker/core/instances/app_paths.dart';
import 'package:lead_tracker/src/backup/data/backup_manifest.dart';
import 'package:lead_tracker/src/backup/data/backup_zip.dart';
import 'package:lead_tracker/src/recordings/data/recording_storage.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// A backup zip written to app storage, ready to be saved elsewhere.
@immutable
class CreatedBackup {
  const CreatedBackup({required this.file, required this.manifest});

  final File file;
  final BackupManifest manifest;

  /// e.g. `lead_tracker_backup_2026-11-25_2214.zip`
  String get fileName => p.basename(file.path);
}

/// A backup that was opened and checked, waiting for the user to confirm.
@immutable
class BackupPreview {
  const BackupPreview({
    required this.manifest,
    required this.counts,
    required this.workDirectory,
    required this.damagedRecordings,
  });

  final BackupManifest manifest;

  /// Counted from the backup's own database (not trusted from the manifest).
  final BackupCounts counts;

  /// Where the backup was extracted; removed after restore or cancel.
  final Directory workDirectory;

  /// Recordings missing from the zip or whose checksum doesn't match. They
  /// restore as "missing" entries; everything else is intact.
  final List<String> damagedRecordings;
}

/// Creates, checks, and restores backups.
///
/// **Restore replaces all current data** with the backup (no merging). Before
/// anything is replaced, the caller makes a safety backup of the current
/// data. The swap itself stages every file first and then only renames, so
/// a failure leaves the current data in place.
class BackupService {
  BackupService({
    required Database database,
    required DatabaseFactory databaseFactory,
    required AppPaths paths,
    DateTime Function()? now,
  }) : _db = database,
       _factory = databaseFactory,
       _paths = paths,
       _now = now ?? DateTime.now;

  final Database _db;
  final DatabaseFactory _factory;
  final AppPaths _paths;
  final DateTime Function() _now;

  /// How many automatic pre-restore safety backups to keep.
  static const keepSafetyBackups = 3;

  /// Builds a backup zip in [into] (default: a work folder in the cache).
  Future<CreatedBackup> createBackup({Directory? into}) async {
    final now = _now();
    final work = await _workDirectory('backup_work');
    try {
      final snapshot = p.join(work.path, backupDatabaseName);
      await _snapshotDatabase(snapshot);

      final rows = await _db.query(
        'call_recordings',
        columns: ['relative_path', 'sha256', 'file_size_bytes'],
        orderBy: 'id',
      );
      final entries = <BackupRecordingEntry>[];
      final missing = <String>[];
      for (final row in rows) {
        final relative = row['relative_path']! as String;
        if (File(p.join(_paths.documents.path, relative)).existsSync()) {
          entries.add(
            BackupRecordingEntry(
              path: relative,
              sha256: row['sha256']! as String,
              size: row['file_size_bytes']! as int,
            ),
          );
        } else {
          missing.add(relative);
        }
      }

      final manifest = BackupManifest(
        createdAt: now.toUtc(),
        schemaVersion: currentSchemaVersion,
        counts: await _counts(_db),
        recordings: entries,
        missingRecordings: missing,
      );

      final targetDir = into ?? work;
      await targetDir.create(recursive: true);
      final zipPath = p.join(targetDir.path, backupFileName(now));
      final manifestJson = const JsonEncoder.withIndent(
        '  ',
      ).convert(manifest.toJson());
      final documents = _paths.documents.path;
      final paths = [for (final entry in entries) entry.path];
      await Isolate.run(
        () => writeBackupZip(
          zipPath: zipPath,
          databaseSnapshotPath: snapshot,
          documentsPath: documents,
          manifestJson: manifestJson,
          recordingPaths: paths,
        ),
      ).guard();
      await File(snapshot).delete();
      if (into != null) {
        await work.delete(recursive: true);
      }
      return CreatedBackup(file: File(zipPath), manifest: manifest);
    } on Exception {
      if (work.existsSync()) {
        await work.delete(recursive: true);
      }
      rethrow;
    }
  }

  /// Opens and checks a backup zip without changing anything.
  Future<BackupPreview> inspect(String zipPath) async {
    final work = await _workDirectory('restore_work');
    try {
      final manifestJson = await Isolate.run(
        () => extractBackupZip(zipPath, work.path),
      ).guard();
      final BackupManifest manifest;
      try {
        manifest = BackupManifest.fromJson(
          jsonDecode(manifestJson) as Map<String, Object?>,
        );
      } on FormatException {
        throw _invalid('This backup is damaged and cannot be restored.');
      }
      if (manifest.format != backupFormat) {
        throw _invalid('This is not a Lead Tracker backup.');
      }
      if (manifest.formatVersion > backupFormatVersion ||
          manifest.schemaVersion > currentSchemaVersion) {
        throw _invalid(
          'This backup was made by a newer version of Lead Tracker. '
          'Install the latest release, then restore it.',
        );
      }

      final dbPath = p.join(work.path, backupDatabaseName);
      final backupDb = await _factory.openDatabase(
        dbPath,
        options: OpenDatabaseOptions(readOnly: true, singleInstance: false),
      );
      final BackupCounts counts;
      final List<Map<String, Object?>> recordings;
      try {
        final check = await backupDb.rawQuery('PRAGMA quick_check');
        if (check.isEmpty || check.first.values.first != 'ok') {
          throw _invalid('The database inside this backup is damaged.');
        }
        final version = await backupDb.getVersion();
        if (version < 1 || version > currentSchemaVersion) {
          throw _invalid('This backup has an unsupported database version.');
        }
        final tables = (await backupDb.query(
          'sqlite_master',
          columns: ['name'],
          where: "type = 'table'",
        )).map((row) => row['name']).toSet();
        const required = {
          'leads',
          'call_logs',
          'follow_ups',
          'call_recordings',
          'app_settings',
        };
        if (!tables.containsAll(required)) {
          throw _invalid('This backup is missing Lead Tracker data.');
        }
        counts = await _counts(backupDb);
        recordings = await backupDb.query(
          'call_recordings',
          columns: ['relative_path', 'sha256'],
        );
      } finally {
        await backupDb.close();
      }

      final damaged = <String>[];
      for (final row in recordings) {
        final relative = row['relative_path']! as String;
        final file = File(p.join(work.path, relative));
        if (!file.existsSync() ||
            await sha256OfFile(file.path) != row['sha256']) {
          damaged.add(relative);
        }
      }

      return BackupPreview(
        manifest: manifest,
        counts: counts,
        workDirectory: work,
        damagedRecordings: damaged,
      );
    } on Exception catch (e) {
      if (work.existsSync()) {
        await work.delete(recursive: true);
      }
      if (e is AppException && e.type == ErrorType.parse) {
        throw _invalid(
          e.message == 'The file is not in the expected format.'
              ? 'This file is not a Lead Tracker backup.'
              : e.message,
        );
      }
      rethrow;
    }
  }

  /// Replaces all data with [preview]. Closes the live database; the app
  /// must restart (or reopen the database) afterwards.
  Future<void> applyRestore(BackupPreview preview) async {
    final work = preview.workDirectory;
    final liveDb = File(_paths.databaseFile);
    final stagedDb = File('${liveDb.path}.restore');
    final oldDb = File('${liveDb.path}.old');
    final liveRecordings = _paths.recordings;
    final stagedRecordings = Directory('${liveRecordings.path}.restore');
    final oldRecordings = Directory('${liveRecordings.path}.old');

    // 1. Stage everything next to the live data (same filesystem).
    for (final leftover in [stagedDb, oldDb]) {
      if (leftover.existsSync()) {
        await leftover.delete();
      }
    }
    for (final leftover in [stagedRecordings, oldRecordings]) {
      if (leftover.existsSync()) {
        await leftover.delete(recursive: true);
      }
    }
    await File(
      p.join(work.path, backupDatabaseName),
    ).copy(stagedDb.path).guard();
    final extractedRecordings = Directory(p.join(work.path, 'recordings'));
    if (extractedRecordings.existsSync()) {
      await _moveDirectory(extractedRecordings, stagedRecordings);
    } else {
      await stagedRecordings.create(recursive: true);
    }

    // 2. Swap by renaming only; undo on any failure.
    await _db.close();
    var dbSwapped = false;
    try {
      for (final suffix in const ['-wal', '-shm', '-journal']) {
        final sidecar = File('${liveDb.path}$suffix');
        if (sidecar.existsSync()) {
          await sidecar.delete();
        }
      }
      if (liveDb.existsSync()) {
        await liveDb.rename(oldDb.path);
      }
      await stagedDb.rename(liveDb.path);
      dbSwapped = true;
      if (liveRecordings.existsSync()) {
        await liveRecordings.rename(oldRecordings.path);
      }
      await stagedRecordings.rename(liveRecordings.path);
    } on FileSystemException catch (e) {
      'Restore swap failed, rolling back: ${e.osError?.errorCode}'.logError();
      if (dbSwapped && liveDb.existsSync()) {
        await liveDb.delete();
      }
      if (oldDb.existsSync()) {
        await oldDb.rename(liveDb.path);
      }
      if (oldRecordings.existsSync() && !liveRecordings.existsSync()) {
        await oldRecordings.rename(liveRecordings.path);
      }
      throw AppException(
        message: 'Restore failed. Your current data was kept.',
        type: ErrorType.file,
      );
    }

    // 3. Clean up.
    for (final leftover in [oldDb]) {
      if (leftover.existsSync()) {
        await leftover.delete();
      }
    }
    for (final leftover in [oldRecordings, work]) {
      if (leftover.existsSync()) {
        await leftover.delete(recursive: true);
      }
    }
  }

  /// Removes an inspected backup that won't be restored.
  Future<void> discard(BackupPreview preview) async {
    if (preview.workDirectory.existsSync()) {
      await preview.workDirectory.delete(recursive: true);
    }
  }

  /// Keeps the newest [keepSafetyBackups] safety backups.
  Future<void> pruneSafetyBackups() async {
    final dir = _paths.safetyBackups;
    if (!dir.existsSync()) {
      return;
    }
    final files = dir.listSync().whereType<File>().toList()
      ..sort((a, b) => b.path.compareTo(a.path)); // Names sort by time.
    for (final old in files.skip(keepSafetyBackups)) {
      await old.delete();
    }
  }

  Future<void> _snapshotDatabase(String target) async {
    final quoted = target.replaceAll("'", "''");
    try {
      // A consistent copy even while the app is open (SQLite 3.27+).
      await _db.execute("VACUUM INTO '$quoted'");
    } on DatabaseException {
      // Older SQLite: flush and copy the file.
      await _db.rawQuery('PRAGMA wal_checkpoint(TRUNCATE)');
      await File(_paths.databaseFile).copy(target);
    }
  }

  Future<Directory> _workDirectory(String prefix) async {
    final dir = Directory(
      p.join(_paths.cache.path, '${prefix}_${_now().microsecondsSinceEpoch}'),
    );
    await dir.create(recursive: true);
    return dir;
  }

  static Future<BackupCounts> _counts(Database db) async {
    Future<int> count(String sql) async =>
        (await db.rawQuery(sql)).first.values.first! as int;
    return BackupCounts(
      leads: await count('SELECT COUNT(*) FROM leads WHERE deleted_at IS NULL'),
      calls: await count('SELECT COUNT(*) FROM call_logs'),
      followUps: await count('SELECT COUNT(*) FROM follow_ups'),
      recordings: await count('SELECT COUNT(*) FROM call_recordings'),
    );
  }

  static Future<void> _moveDirectory(Directory from, Directory to) async {
    try {
      await from.rename(to.path);
    } on FileSystemException {
      // Different filesystem: copy, then remove the source.
      await to.create(recursive: true);
      await for (final entity in from.list(recursive: true)) {
        final relative = p.relative(entity.path, from: from.path);
        if (entity is File) {
          final target = File(p.join(to.path, relative));
          await target.parent.create(recursive: true);
          await entity.copy(target.path);
        }
      }
      await from.delete(recursive: true);
    }
  }

  static AppException _invalid(String message) =>
      AppException(message: message, type: ErrorType.parse);
}

/// `lead_tracker_backup_2026-11-25_2214.zip` (local time).
String backupFileName(DateTime at) {
  final t = at.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return 'lead_tracker_backup_${t.year}-${two(t.month)}-${two(t.day)}_'
      '${two(t.hour)}${two(t.minute)}.zip';
}
