import 'package:flutter/foundation.dart';
import 'package:lead_tracker/core/extension/future.dart';
import 'package:lead_tracker/core/instances/app_database_instance.dart';
import 'package:lead_tracker/core/instances/app_paths.dart';
import 'package:lead_tracker/core/instances/app_restarter.dart';
import 'package:lead_tracker/core/instances/document_saver.dart';
import 'package:lead_tracker/core/instances/file_picker_service.dart';
import 'package:lead_tracker/src/backup/data/backup_manifest.dart';
import 'package:lead_tracker/src/backup/services/backup_service.dart';
import 'package:lead_tracker/src/backup/services/storage_service.dart';
import 'package:lead_tracker/src/settings/providers/settings_provider.dart';
import 'package:lead_tracker/src/shared/providers/busy_operations_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'backup_providers.g.dart';

@riverpod
Future<BackupService> backupService(Ref ref) async => BackupService(
  database: ref.watch(appDatabaseProvider).requireValue,
  databaseFactory: ref.watch(sqliteFactoryProvider),
  paths: await ref.watch(appPathsProvider.future),
);

@riverpod
Future<StorageService> storageService(Ref ref) async => StorageService(
  database: ref.watch(appDatabaseProvider).requireValue,
  paths: await ref.watch(appPathsProvider.future),
);

/// What the app stores on the phone (Backup & storage screen).
@riverpod
Future<StorageUsage> storageUsage(Ref ref) async =>
    (await ref.watch(storageServiceProvider.future)).measure().guard();

sealed class BackupExportResult {
  const BackupExportResult();
}

/// Saved where the user chose.
@immutable
class BackupSaved extends BackupExportResult {
  const BackupSaved({required this.sizeBytes, required this.manifest});

  final int sizeBytes;
  final BackupManifest manifest;
}

/// The user closed the "Save to…" screen. Nothing was saved.
class BackupNotSaved extends BackupExportResult {
  const BackupNotSaved();
}

/// Backup, restore, and storage cleanup for the Backup & storage screen.
///
/// State: a short description of the running step, or null when idle.
@riverpod
class BackupController extends _$BackupController {
  @override
  String? build() => null;

  /// Builds a backup and lets the user choose where to save it.
  Future<BackupExportResult> exportBackup() async {
    state = 'Preparing backup…';
    CreatedBackup? backup;
    try {
      final service = await ref.read(backupServiceProvider.future);
      final created = await ref
          .read(busyOperationsProvider.notifier)
          .track(service.createBackup);
      backup = created;
      if (!ref.mounted) {
        return const BackupNotSaved();
      }
      state = 'Choose where to save it…';
      final saved = await ref
          .read(documentSaverProvider)
          .save(path: created.file.path, suggestedName: created.fileName)
          .guard();
      if (!saved) {
        return const BackupNotSaved();
      }
      final size = created.file.lengthSync();
      await ref
          .read(settingsProvider.notifier)
          .recordBackup(created.manifest.createdAt);
      return BackupSaved(sizeBytes: size, manifest: created.manifest);
    } finally {
      // The copy in app storage was only needed until it was saved.
      final dir = backup?.file.parent;
      if (dir != null && dir.existsSync()) {
        await dir.delete(recursive: true);
      }
      if (ref.mounted) {
        state = null;
        ref.invalidate(storageUsageProvider);
      }
    }
  }

  /// Lets the user pick a backup and checks it. Nothing changes yet.
  /// Null if the user cancelled the picker.
  Future<BackupPreview?> pickAndInspect() async {
    final picker = ref.read(filePickerServiceProvider);
    final path = await picker.pickBackupZip();
    if (path == null) {
      return null;
    }
    try {
      return await inspectFile(path);
    } finally {
      await picker.clearTemporaryFiles();
    }
  }

  /// Checks the backup at [path]. Nothing changes yet.
  Future<BackupPreview> inspectFile(String path) async {
    state = 'Checking backup…';
    try {
      final service = await ref.read(backupServiceProvider.future);
      return await service.inspect(path);
    } finally {
      if (ref.mounted) {
        state = null;
      }
    }
  }

  Future<void> discard(BackupPreview preview) async =>
      (await ref.read(backupServiceProvider.future)).discard(preview);

  /// Replaces all data with [preview], after saving a safety backup of the
  /// current data in app storage. Then restarts the app. Returns false if
  /// the app couldn't restart itself (the caller reopens the data instead).
  Future<bool> restore(BackupPreview preview) async {
    state = 'Saving a safety copy of your current data…';
    final service = await ref.read(backupServiceProvider.future);
    final paths = await ref.read(appPathsProvider.future);
    await ref.read(busyOperationsProvider.notifier).track(() async {
      await service.createBackup(into: paths.safetyBackups);
      await service.pruneSafetyBackups();
      if (ref.mounted) {
        state = 'Restoring…';
      }
      await service.applyRestore(preview);
    });
    if (ref.mounted) {
      state = 'Restarting…';
    }
    return ref.read(appRestarterProvider).restartProcess();
  }

  Future<int> removeUnusedRecordings() =>
      _cleanup((s) => s.removeUnusedRecordings());

  Future<void> deleteMigrationBackups() =>
      _cleanup((s) => s.deleteMigrationBackups().then((_) => 0));

  Future<void> deleteSafetyBackups() =>
      _cleanup((s) => s.deleteSafetyBackups().then((_) => 0));

  /// Leftover work folders and the file picker's temporary copies.
  Future<void> clearTemporaryFiles() => _cleanup((s) async {
    await s.clearWorkFolders();
    await ref.read(filePickerServiceProvider).clearTemporaryFiles();
    return 0;
  });

  Future<int> _cleanup(Future<int> Function(StorageService s) action) async {
    try {
      final service = await ref.read(storageServiceProvider.future);
      return await ref
          .read(busyOperationsProvider.notifier)
          .track(() => action(service))
          .guard();
    } finally {
      if (ref.mounted) {
        ref.invalidate(storageUsageProvider);
      }
    }
  }
}

/// Bytes as `850 KB` / `12.4 MB` / `1.2 GB`.
String formatBytes(int bytes) {
  if (bytes < 1024) {
    return '$bytes B';
  }
  if (bytes < 1024 * 1024) {
    return '${(bytes / 1024).toStringAsFixed(0)} KB';
  }
  if (bytes < 1024 * 1024 * 1024) {
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
  return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
}
