import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lead_tracker/src/follow_ups/data/follow_up_repository.dart';
import 'package:lead_tracker/src/follow_ups/data/models/follow_up.dart';
import 'package:lead_tracker/src/settings/data/models/app_settings.dart';
import 'package:lead_tracker/src/settings/data/settings_repository.dart';
import 'package:lead_tracker/src/splash/providers/startup_provider.dart';

import '../helpers/fake_notifications.dart';
import '../helpers/fixtures.dart';
import '../helpers/test_container.dart';
import '../helpers/test_database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const methods = MethodChannel('lead_tracker/share');
    const events = MethodChannel('lead_tracker/share/events');
    messenger
      ..setMockMethodCallHandler(methods, (call) async => const <Object?>[])
      ..setMockMethodCallHandler(events, (call) async => null);
    addTearDown(() {
      messenger
        ..setMockMethodCallHandler(methods, null)
        ..setMockMethodCallHandler(events, null);
    });
  });

  test('a reminder that launched the app opens its lead', () async {
    final notifications = FakeNotifications(launchedWith: 'lead:7');
    final (container, _) = await createTestContainer(
      notifications: notifications,
    );

    final result = await container.read(startupProvider.future);

    expect(result.openLeadId, 7);
    expect(notifications.onTap, isNotNull);
  });

  test('startup rebuilds reminders when they are on', () async {
    final testDb = await TestDatabase.create();
    final db = await testDb.open();
    await SettingsRepository(
      db,
    ).write(AppSettingKey.notificationEnabled, 'true');
    final leadId = await insertLead(db);
    final id = await FollowUpRepository(db).createFollowUp(
      FollowUpDraft(
        leadId: leadId,
        title: 'x',
        dueAt: DateTime.now().add(const Duration(days: 1)),
      ),
    );
    await db.close();

    final notifications = FakeNotifications();
    final (container, _) = await createTestContainer(
      notifications: notifications,
      database: await testDb.open(),
    );

    final result = await container.read(startupProvider.future);

    expect(result.openLeadId, isNull);
    expect(notifications.scheduled.keys, [id]);
  });
}
