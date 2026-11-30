import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:lead_tracker/core/instances/app_database_instance.dart';
import 'package:lead_tracker/core/instances/notification_service.dart';
import 'package:lead_tracker/src/settings/providers/settings_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'fake_notifications.dart';
import 'test_database.dart';

/// A provider container on a test database (a fresh one unless [database]
/// is given), started like the app (database open, settings loaded).
/// Notifications go to a [FakeNotifications] (pass [notifications] to
/// inspect it) — tests never touch the real plugin.
Future<(ProviderContainer, Database)> createTestContainer({
  List<Override> overrides = const [],
  FakeNotifications? notifications,
  Database? database,
}) async {
  final db = database ?? await openTestDatabase();
  final container = ProviderContainer(
    overrides: [
      appDatabaseProvider.overrideWith((ref) async => db),
      notificationServiceProvider.overrideWithValue(
        notifications ?? FakeNotifications(),
      ),
      ...overrides,
    ],
  );
  addTearDown(container.dispose);
  await container.read(appDatabaseProvider.future);
  await container.read(settingsProvider.future);
  return (container, db);
}
