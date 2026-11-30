import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lead_tracker/core/instances/app_database_instance.dart';
import 'package:lead_tracker/core/instances/app_paths.dart';
import 'package:lead_tracker/core/instances/app_restarter.dart';
import 'package:lead_tracker/core/instances/document_saver.dart';
import 'package:lead_tracker/src/backup/providers/backup_providers.dart';
import 'package:lead_tracker/src/leads/data/lead_repository.dart';
import 'package:lead_tracker/src/leads/data/models/lead.dart';
import 'package:lead_tracker/src/settings/providers/settings_provider.dart';
import 'package:lead_tracker/src/shared/providers/busy_operations_provider.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers/test_container.dart';
import '../helpers/test_database.dart';
import '../update/fakes.dart';

/// Pretends to be Android's "Save to…" screen.
class _FakeSaver extends DocumentSaver {
  _FakeSaver({required this.accept, required this.into});

  final bool accept;
  final Directory into;
  final saved = <String>[];

  @override
  Future<bool> save({
    required String path,
    required String suggestedName,
    String mimeType = 'application/zip',
  }) async {
    if (!accept) {
      return false;
    }
    final target = p.join(into.path, suggestedName);
    await File(path).copy(target);
    saved.add(target);
    return true;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<
    (
      ProviderContainer container,
      AppPaths paths,
      _FakeSaver saver,
      FakeRestarter restarter,
    )
  >
  setUp_({bool accept = true}) async {
    final testDb = await TestDatabase.create();
    final root = testDb.directory.path;
    final paths = AppPaths(
      databases: testDb.directory,
      documents: await Directory(p.join(root, 'documents')).create(),
      files: await Directory(p.join(root, 'files')).create(),
      cache: await Directory(p.join(root, 'cache')).create(),
    );
    final downloads = await Directory(p.join(root, 'downloads')).create();
    final saver = _FakeSaver(accept: accept, into: downloads);
    final restarter = FakeRestarter();
    final (container, _) = await createTestContainer(
      database: await testDb.open(),
      overrides: [
        appPathsProvider.overrideWith((ref) async => paths),
        sqliteFactoryProvider.overrideWithValue(databaseFactoryFfi),
        documentSaverProvider.overrideWithValue(saver),
        appRestarterProvider.overrideWithValue(restarter),
      ],
    );
    container.listen(backupControllerProvider, (_, _) {});
    return (container, paths, saver, restarter);
  }

  test(
    'back up now: saves where chosen, records the time, tidies up',
    () async {
      final (container, paths, saver, _) = await setUp_();
      await LeadRepository(
        container.read(appDatabaseProvider).requireValue,
      ).createLead(const LeadDraft(name: 'Asha', phone: '1'));

      final result = await container
          .read(backupControllerProvider.notifier)
          .exportBackup();

      expect(result, isA<BackupSaved>());
      expect(saver.saved.single, endsWith('.zip'));
      expect(container.read(settingsProvider).value!.lastBackupAt, isNotNull);
      // The temporary copy is gone; nothing left in the cache.
      expect(paths.cache.listSync(), isEmpty);
      expect(container.read(busyOperationsProvider), 0);
    },
  );

  test('backing out of "Save to…" saves nothing and records nothing', () async {
    final (container, paths, _, _) = await setUp_(accept: false);
    final result = await container
        .read(backupControllerProvider.notifier)
        .exportBackup();
    expect(result, isA<BackupNotSaved>());
    expect(container.read(settingsProvider).value!.lastBackupAt, isNull);
    expect(paths.cache.listSync(), isEmpty);
  });

  test('restore: safety copy first, data replaced, app restarts', () async {
    final (container, paths, saver, restarter) = await setUp_();
    final db = container.read(appDatabaseProvider).requireValue;
    await LeadRepository(
      db,
    ).createLead(const LeadDraft(name: 'In the backup', phone: '1'));
    final controller = container.read(backupControllerProvider.notifier);
    await controller.exportBackup();
    await LeadRepository(
      db,
    ).createLead(const LeadDraft(name: 'Added later', phone: '2'));

    final preview = await controller.inspectFile(saver.saved.single);
    expect(preview.counts.leads, 1);
    final restarted = await controller.restore(preview);

    expect(restarted, isTrue);
    expect(restarter.calls, 1);
    final appPaths = paths;
    expect(appPaths.safetyBackups.listSync(), hasLength(1));

    final reopened = await databaseFactoryFfi.openDatabase(
      appPaths.databaseFile,
    );
    addTearDown(reopened.close);
    final names = (await reopened.query(
      'leads',
      columns: ['name'],
    )).map((r) => r['name']);
    expect(names, ['In the backup']);
  });
}
