import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lead_tracker/core/database/app_database.dart';
import 'package:lead_tracker/core/error/app_exception.dart';
import 'package:lead_tracker/core/instances/app_paths.dart';
import 'package:lead_tracker/src/backup/data/backup_manifest.dart';
import 'package:lead_tracker/src/backup/data/backup_zip.dart';
import 'package:lead_tracker/src/backup/services/backup_service.dart';
import 'package:lead_tracker/src/calls/data/call_log_repository.dart';
import 'package:lead_tracker/src/calls/data/models/call_log.dart';
import 'package:lead_tracker/src/leads/data/lead_repository.dart';
import 'package:lead_tracker/src/leads/data/models/lead.dart';
import 'package:lead_tracker/src/recordings/data/call_recording_repository.dart';
import 'package:lead_tracker/src/recordings/data/models/call_recording.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers/test_database.dart';
import '../recordings/recording_test_env.dart' show sha256Of;

/// A fake app: database file + documents/files/cache folders in a temp dir.
class _App {
  _App(this.testDb, this.paths, this.db);

  final TestDatabase testDb;
  final AppPaths paths;
  Database db;

  static Future<_App> create() async {
    final testDb = await TestDatabase.create();
    final root = testDb.directory.path;
    final paths = AppPaths(
      databases: testDb.directory,
      documents: await Directory(p.join(root, 'documents')).create(),
      files: await Directory(p.join(root, 'files')).create(),
      cache: await Directory(p.join(root, 'cache')).create(),
    );
    return _App(testDb, paths, await testDb.open());
  }

  BackupService get service => BackupService(
    database: db,
    databaseFactory: databaseFactoryFfi,
    paths: paths,
    now: () => DateTime.utc(2026, 11, 25, 16, 44),
  );

  Future<Database> reopen() async {
    db = await openAppDatabase(
      factory: databaseFactoryFfi,
      path: paths.databaseFile,
      migrations: const {},
    );
    addTearDown(db.close);
    return db;
  }

  /// A lead with one call and one recording file on disk.
  Future<(int, String, List<int>)> seed() async {
    final leadId = await LeadRepository(
      db,
    ).createLead(const LeadDraft(name: 'Asha', phone: '9876543210'));
    await CallLogRepository(db).createCallLog(
      CallLogDraft(leadId: leadId, calledAt: DateTime.utc(2026, 11, 24)),
    );
    final bytes = List<int>.generate(5000, (i) => i % 256);
    final relative = p.join('recordings', 'lead_$leadId', 'rec1.m4a');
    final file = File(p.join(paths.documents.path, relative));
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes);
    await CallRecordingRepository(db).createRecording(
      CallRecordingDraft(
        leadId: leadId,
        storedFilename: 'rec1.m4a',
        relativePath: relative,
        mimeType: 'audio/mp4',
        fileSizeBytes: bytes.length,
        sha256: sha256Of(bytes),
        importSource: RecordingImportSource.googlePhoneShare,
      ),
    );
    return (leadId, relative, bytes);
  }
}

Matcher _appException(String containing) => throwsA(
  isA<AppException>().having((e) => e.message, 'message', contains(containing)),
);

void main() {
  test('backup → restore brings back the database and recordings', () async {
    final app = await _App.create();
    final (_, relative, bytes) = await app.seed();

    final backup = await app.service.createBackup();
    expect(backup.fileName, startsWith('lead_tracker_backup_2026-11-25_'));
    expect(backup.manifest.counts.leads, 1);
    expect(backup.manifest.counts.recordings, 1);
    expect(backup.manifest.recordings.single.path, relative);

    // Change things after the backup.
    await LeadRepository(
      app.db,
    ).createLead(const LeadDraft(name: 'Later', phone: '1'));
    await File(p.join(app.paths.documents.path, relative)).delete();

    final preview = await app.service.inspect(backup.file.path);
    expect(preview.counts.leads, 1);
    expect(preview.counts.calls, 1);
    expect(preview.damagedRecordings, isEmpty);

    await app.service.applyRestore(preview);
    final db = await app.reopen();

    final leads = await LeadRepository(db).searchLeads(const LeadQuery());
    expect(leads.map((l) => l.name), ['Asha']);
    expect(
      await File(p.join(app.paths.documents.path, relative)).readAsBytes(),
      bytes,
    );
    // Nothing left behind.
    expect(File('${app.paths.databaseFile}.old').existsSync(), isFalse);
    expect(Directory('${app.paths.recordings.path}.old').existsSync(), isFalse);
    expect(preview.workDirectory.existsSync(), isFalse);
  });

  test('restore works on a fresh install (no recordings folder yet)', () async {
    final source = await _App.create();
    await source.seed();
    final backup = await source.service.createBackup();

    final fresh = await _App.create();
    final preview = await fresh.service.inspect(backup.file.path);
    await fresh.service.applyRestore(preview);
    final db = await fresh.reopen();

    expect(
      await LeadRepository(db).searchLeads(const LeadQuery()),
      hasLength(1),
    );
    expect(fresh.paths.recordings.existsSync(), isTrue);
  });

  test('a recording file already missing is listed, not fatal', () async {
    final app = await _App.create();
    final (_, relative, _) = await app.seed();
    await File(p.join(app.paths.documents.path, relative)).delete();

    final backup = await app.service.createBackup();
    expect(backup.manifest.missingRecordings, [relative]);

    final preview = await app.service.inspect(backup.file.path);
    expect(preview.damagedRecordings, [relative]);
  });

  test('a recording whose checksum does not match is reported', () async {
    final app = await _App.create();
    final (_, relative, _) = await app.seed();
    await app.db.update('call_recordings', {'sha256': 'wrong'});

    final preview = await app.service.inspect(
      (await app.service.createBackup()).file.path,
    );
    expect(preview.damagedRecordings, [relative]);
  });

  test('rejects files that are not Lead Tracker backups', () async {
    final app = await _App.create();
    final junk = File(p.join(app.paths.cache.path, 'junk.zip'))
      ..writeAsStringSync('not a zip');
    await expectLater(
      app.service.inspect(junk.path),
      _appException('not a Lead Tracker backup'),
    );

    final otherZip = p.join(app.paths.cache.path, 'photos.zip');
    final encoder = ZipFileEncoder()
      ..create(otherZip)
      ..addArchiveFile(ArchiveFile.string('photo.txt', 'hi'));
    await encoder.close();
    await expectLater(
      app.service.inspect(otherZip),
      _appException('not a Lead Tracker backup'),
    );
    // Work folders are cleaned up after a failed check.
    expect(app.paths.cache.listSync().whereType<Directory>(), isEmpty);
  });

  test('rejects a backup from a newer app version', () async {
    final app = await _App.create();
    await app.seed();
    final backup = await app.service.createBackup();

    final work = await Directory(p.join(app.paths.cache.path, 'x')).create();
    extractBackupZip(backup.file.path, work.path);
    final newer = BackupManifest(
      createdAt: DateTime.utc(2027),
      schemaVersion: 99,
      counts: backup.manifest.counts,
      recordings: const [],
    );
    final newerZip = p.join(app.paths.cache.path, 'newer.zip');
    await writeBackupZip(
      zipPath: newerZip,
      databaseSnapshotPath: p.join(work.path, backupDatabaseName),
      documentsPath: work.path,
      manifestJson: jsonEncode(newer.toJson()),
      recordingPaths: const [],
    );

    await expectLater(
      app.service.inspect(newerZip),
      _appException('newer version'),
    );
  });

  test('refuses zip entries that try to escape the folder', () async {
    final dir = await Directory.systemTemp.createTemp('zip_slip_');
    addTearDown(() => dir.delete(recursive: true));
    final zipPath = p.join(dir.path, 'evil.zip');
    final encoder = ZipFileEncoder()
      ..create(zipPath)
      ..addArchiveFile(ArchiveFile.string(backupManifestName, '{}'))
      ..addArchiveFile(ArchiveFile.string('../escaped.txt', 'x'));
    await encoder.close();

    final out = await Directory(p.join(dir.path, 'out')).create();
    expect(() => extractBackupZip(zipPath, out.path), throwsFormatException);
    expect(File(p.join(dir.path, 'escaped.txt')).existsSync(), isFalse);
  });

  test('keeps only the newest safety backups', () async {
    final app = await _App.create();
    final dir = await app.paths.safetyBackups.create(recursive: true);
    for (var i = 1; i <= 5; i++) {
      File(
        p.join(dir.path, 'lead_tracker_backup_2026-11-0${i}_1000.zip'),
      ).writeAsStringSync('x');
    }
    await app.service.pruneSafetyBackups();
    expect(dir.listSync().map((f) => p.basename(f.path)).toList()..sort(), [
      'lead_tracker_backup_2026-11-03_1000.zip',
      'lead_tracker_backup_2026-11-04_1000.zip',
      'lead_tracker_backup_2026-11-05_1000.zip',
    ]);
  });
}
