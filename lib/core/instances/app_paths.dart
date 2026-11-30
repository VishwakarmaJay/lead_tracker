import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:lead_tracker/core/database/schema.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:sqflite/sqflite.dart';

part 'app_paths.g.dart';

/// The app's private folders on Android, in one place so backup, restore
/// and the storage view agree with where the rest of the app writes.
@immutable
class AppPaths {
  const AppPaths({
    required this.databases,
    required this.documents,
    required this.files,
    required this.cache,
  });

  /// `getDatabasesPath()` — `lead_tracker.db` and `backups/` (pre-migration).
  final Directory databases;

  /// App documents — `recordings/`.
  final Directory documents;

  /// `filesDir` — the share inbox and safety backups.
  final Directory files;

  /// `cacheDir` — file-picker copies and backup work folders.
  final Directory cache;

  String get databaseFile => p.join(databases.path, databaseFileName);
  Directory get migrationBackups =>
      Directory(p.join(databases.path, 'backups'));
  Directory get recordings => Directory(p.join(documents.path, 'recordings'));
  Directory get shareInbox => Directory(p.join(files.path, 'shared_imports'));
  Directory get safetyBackups =>
      Directory(p.join(files.path, 'safety_backups'));
}

@riverpod
Future<AppPaths> appPaths(Ref ref) async {
  final results = await Future.wait([
    getDatabasesPath(),
    getApplicationDocumentsDirectory().then((d) => d.path),
    // On Android this is `filesDir`, where the share inbox lives.
    getApplicationSupportDirectory().then((d) => d.path),
    getTemporaryDirectory().then((d) => d.path),
  ]);
  return AppPaths(
    databases: Directory(results[0]),
    documents: Directory(results[1]),
    files: Directory(results[2]),
    cache: Directory(results[3]),
  );
}
