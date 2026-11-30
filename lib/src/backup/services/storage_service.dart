import 'dart:io';
import 'dart:isolate';

import 'package:flutter/foundation.dart';
import 'package:lead_tracker/core/instances/app_paths.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Files and bytes in one place.
@immutable
class FolderUsage {
  const FolderUsage({this.files = 0, this.bytes = 0});

  final int files;
  final int bytes;

  FolderUsage operator +(FolderUsage other) =>
      FolderUsage(files: files + other.files, bytes: bytes + other.bytes);
}

/// What the app stores on the phone.
@immutable
class StorageUsage {
  const StorageUsage({
    required this.database,
    required this.recordings,
    required this.unusedRecordings,
    required this.shareInbox,
    required this.migrationBackups,
    required this.safetyBackups,
    required this.temporary,
  });

  /// `lead_tracker.db` and its journal files.
  final FolderUsage database;

  /// Recording files that belong to a saved recording.
  final FolderUsage recordings;

  /// Recording files no saved recording points to (safe to remove).
  final FolderUsage unusedRecordings;

  /// Shared recordings waiting to be saved to a lead.
  final FolderUsage shareInbox;

  /// Copies of the database made before schema upgrades.
  final FolderUsage migrationBackups;

  /// Copies of all data made before a restore.
  final FolderUsage safetyBackups;

  /// Leftover backup / restore work folders.
  final FolderUsage temporary;

  int get totalBytes => [
    database,
    recordings,
    unusedRecordings,
    shareInbox,
    migrationBackups,
    safetyBackups,
    temporary,
  ].fold(0, (sum, usage) => sum + usage.bytes);
}

/// Measures storage and removes only what is safe to remove: files nothing
/// refers to, old automatic copies, and leftover work folders. Saved
/// recordings are deleted only from the player, one at a time.
class StorageService {
  StorageService({required Database database, required AppPaths paths})
    : _db = database,
      _paths = paths;

  final Database _db;
  final AppPaths _paths;

  /// Files changed more recently than this are never treated as unused: an
  /// import may be between copying the file and saving its row.
  static const unusedGrace = Duration(minutes: 10);

  Future<StorageUsage> measure() async {
    final referenced = await _referencedRecordings();
    final paths = _paths;
    return Isolate.run(() => _measure(paths, referenced));
  }

  /// Deletes unused recording files. Returns how many were removed.
  Future<int> removeUnusedRecordings() async {
    final referenced = await _referencedRecordings();
    final unused = _unusedRecordingFiles(_paths, referenced, DateTime.now());
    for (final file in unused) {
      await file.delete();
    }
    await _removeEmptyFolders(_paths.recordings);
    return unused.length;
  }

  Future<void> deleteMigrationBackups() =>
      _deleteContents(_paths.migrationBackups);

  Future<void> deleteSafetyBackups() => _deleteContents(_paths.safetyBackups);

  /// Removes leftover backup / restore work folders from the cache.
  Future<void> clearWorkFolders() async {
    for (final dir in _workFolders(_paths)) {
      await dir.delete(recursive: true);
    }
  }

  Future<Set<String>> _referencedRecordings() async {
    final rows = await _db.query('call_recordings', columns: ['relative_path']);
    return {
      for (final row in rows) p.normalize(row['relative_path']! as String),
    };
  }

  static Future<void> _deleteContents(Directory dir) async {
    if (!dir.existsSync()) {
      return;
    }
    await for (final entity in dir.list()) {
      await entity.delete(recursive: true);
    }
  }

  static Future<void> _removeEmptyFolders(Directory root) async {
    if (!root.existsSync()) {
      return;
    }
    for (final dir in root.listSync().whereType<Directory>()) {
      if (dir.listSync().isEmpty) {
        await dir.delete();
      }
    }
  }
}

StorageUsage _measure(AppPaths paths, Set<String> referenced) {
  final now = DateTime.now();
  final unused = _unusedRecordingFiles(paths, referenced, now);
  final unusedPaths = {for (final file in unused) file.path};
  final allRecordings = _files(
    paths.recordings,
  ).where((file) => !file.path.endsWith('.part')).toList();

  return StorageUsage(
    database: _usage([
      for (final suffix in const ['', '-wal', '-shm', '-journal'])
        File('${paths.databaseFile}$suffix'),
    ]),
    recordings: _usage(
      allRecordings.where((file) => !unusedPaths.contains(file.path)),
    ),
    unusedRecordings: _usage(unused),
    shareInbox: _usage(
      _files(paths.shareInbox).where((file) => !file.path.endsWith('.json')),
    ),
    migrationBackups: _usage(_files(paths.migrationBackups)),
    safetyBackups: _usage(_files(paths.safetyBackups)),
    temporary: _usage([for (final dir in _workFolders(paths)) ..._files(dir)]),
  );
}

List<File> _unusedRecordingFiles(
  AppPaths paths,
  Set<String> referenced,
  DateTime now,
) {
  return [
    for (final file in _files(paths.recordings))
      if (!file.path.endsWith('.part') &&
          !referenced.contains(
            p.normalize(p.relative(file.path, from: paths.documents.path)),
          ) &&
          now.difference(file.lastModifiedSync()) > StorageService.unusedGrace)
        file,
  ];
}

Iterable<Directory> _workFolders(AppPaths paths) {
  if (!paths.cache.existsSync()) {
    return const [];
  }
  return paths.cache.listSync().whereType<Directory>().where((dir) {
    final name = p.basename(dir.path);
    return name.startsWith('backup_work_') || name.startsWith('restore_work_');
  });
}

List<File> _files(Directory dir) {
  if (!dir.existsSync()) {
    return const [];
  }
  return dir.listSync(recursive: true).whereType<File>().toList();
}

FolderUsage _usage(Iterable<File> files) {
  var count = 0;
  var bytes = 0;
  for (final file in files) {
    if (file.existsSync()) {
      count++;
      bytes += file.lengthSync();
    }
  }
  return FolderUsage(files: count, bytes: bytes);
}
