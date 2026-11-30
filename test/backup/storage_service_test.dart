import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lead_tracker/core/instances/app_paths.dart';
import 'package:lead_tracker/src/backup/services/storage_service.dart';
import 'package:lead_tracker/src/recordings/data/call_recording_repository.dart';
import 'package:lead_tracker/src/recordings/data/models/call_recording.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers/fixtures.dart';
import '../helpers/test_database.dart';

void main() {
  late Database db;
  late AppPaths paths;
  late StorageService storage;

  File write(String path, int bytes, {Duration age = Duration.zero}) {
    return File(path)
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(List.filled(bytes, 1))
      ..setLastModifiedSync(DateTime.now().subtract(age));
  }

  setUp(() async {
    final testDb = await TestDatabase.create();
    db = await testDb.open();
    final root = testDb.directory.path;
    paths = AppPaths(
      databases: testDb.directory,
      documents: Directory(p.join(root, 'documents')),
      files: Directory(p.join(root, 'files')),
      cache: Directory(p.join(root, 'cache')),
    );
    storage = StorageService(database: db, paths: paths);

    final leadId = await insertLead(db);
    const saved = 'recordings/lead_1/saved.m4a';
    write(
      p.join(paths.documents.path, saved),
      1000,
      age: const Duration(days: 2),
    );
    await CallRecordingRepository(db).createRecording(
      const CallRecordingDraft(
        leadId: 1,
        storedFilename: 'saved.m4a',
        relativePath: saved,
        mimeType: 'audio/mp4',
        fileSizeBytes: 1000,
        sha256: 'abc',
        importSource: RecordingImportSource.filePicker,
      ),
    );
    expect(leadId, 1);
    // Unused, old enough to remove.
    write(
      p.join(paths.recordings.path, 'lead_1', 'orphan.m4a'),
      300,
      age: const Duration(days: 1),
    );
    // Unused but brand new: an import may be about to save its row.
    write(p.join(paths.recordings.path, 'lead_1', 'fresh.m4a'), 200);
    // Half-written copy.
    write(
      p.join(paths.recordings.path, 'lead_1', 'x.m4a.part'),
      50,
      age: const Duration(days: 1),
    );
    write(p.join(paths.shareInbox.path, 'a.m4a'), 400);
    write(p.join(paths.shareInbox.path, 'a.json'), 10);
    write(p.join(paths.migrationBackups.path, 'lead_tracker_v1_1.db'), 500);
    write(p.join(paths.safetyBackups.path, 'b.zip'), 600);
    write(p.join(paths.cache.path, 'backup_work_1', 'x'), 70);
    write(p.join(paths.cache.path, 'other_cache', 'keep'), 80);
  });

  test('measures each kind of storage', () async {
    final usage = await storage.measure();

    expect(usage.recordings.files, 2); // saved + fresh (within grace)
    expect(usage.recordings.bytes, 1200);
    expect(usage.unusedRecordings.files, 1);
    expect(usage.unusedRecordings.bytes, 300);
    expect(usage.shareInbox.files, 1); // sidecar not counted
    expect(usage.migrationBackups.bytes, 500);
    expect(usage.safetyBackups.bytes, 600);
    expect(usage.temporary.bytes, 70); // only our own work folders
    expect(usage.database.bytes, greaterThan(0));
  });

  test('removes only old, unreferenced recording files', () async {
    final removed = await storage.removeUnusedRecordings();

    expect(removed, 1);
    final dir = p.join(paths.recordings.path, 'lead_1');
    expect(File(p.join(dir, 'saved.m4a')).existsSync(), isTrue);
    expect(File(p.join(dir, 'fresh.m4a')).existsSync(), isTrue);
    expect(File(p.join(dir, 'x.m4a.part')).existsSync(), isTrue);
    expect(File(p.join(dir, 'orphan.m4a')).existsSync(), isFalse);
  });

  test('cleanup actions touch only their own folders', () async {
    await storage.deleteMigrationBackups();
    await storage.deleteSafetyBackups();
    await storage.clearWorkFolders();

    expect(paths.migrationBackups.listSync(), isEmpty);
    expect(paths.safetyBackups.listSync(), isEmpty);
    expect(
      Directory(p.join(paths.cache.path, 'backup_work_1')).existsSync(),
      isFalse,
    );
    expect(
      File(p.join(paths.cache.path, 'other_cache', 'keep')).existsSync(),
      isTrue,
    );
    expect(File(paths.databaseFile).existsSync(), isTrue);
  });
}
