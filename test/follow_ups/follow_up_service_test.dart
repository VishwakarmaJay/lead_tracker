import 'package:flutter_test/flutter_test.dart';
import 'package:lead_tracker/src/follow_ups/data/follow_up_repository.dart';
import 'package:lead_tracker/src/follow_ups/data/models/follow_up.dart';
import 'package:lead_tracker/src/follow_ups/services/follow_up_service.dart';
import 'package:lead_tracker/src/leads/data/lead_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers/fake_notifications.dart';
import '../helpers/fixtures.dart';
import '../helpers/test_database.dart';

class _BrokenNotifications extends FakeNotifications {
  @override
  Future<void> schedule({
    required int id,
    required String title,
    required String body,
    required DateTime at,
    String? payload,
  }) async {
    throw Exception('plugin failed');
  }
}

void main() {
  late Database db;
  late TestClock clock;
  late FollowUpRepository repo;
  late FakeNotifications notifications;
  late int leadId;

  setUp(() async {
    clock = TestClock();
    db = await openTestDatabase(now: clock.call);
    repo = FollowUpRepository(db, now: clock.call);
    notifications = FakeNotifications();
    leadId = await insertLead(db, name: 'Asha Rao');
  });

  FollowUpService service({bool enabled = true, FakeNotifications? using}) =>
      FollowUpService(
        repository: repo,
        notifications: using ?? notifications,
        remindersEnabled: enabled,
        now: clock.call,
      );

  FollowUpDraft draft(Duration fromNow, {String title = 'Send quote'}) =>
      FollowUpDraft(
        leadId: leadId,
        title: title,
        dueAt: clock.current.add(fromNow),
        note: 'Ask about budget',
      );

  test('a future follow-up gets a reminder; its id is stored', () async {
    final id = await service().create(draft(const Duration(days: 1)));

    final reminder = notifications.scheduled[id]!;
    expect(reminder.title, 'Send quote');
    expect(reminder.body, contains('Asha Rao'));
    expect(reminder.body, contains('Ask about budget'));
    expect(reminder.at, clock.current.add(const Duration(days: 1)));
    expect(reminder.payload, 'lead:$leadId');
    expect((await repo.getFollowUpById(id))!.notificationId, id);
  });

  test('no reminder when reminders are off or the time has passed', () async {
    final off = await service(
      enabled: false,
    ).create(draft(const Duration(days: 1)));
    final past = await service().create(draft(const Duration(hours: -2)));

    expect(notifications.scheduled, isEmpty);
    expect((await repo.getFollowUpById(off))!.notificationId, isNull);
    expect((await repo.getFollowUpById(past))!.notificationId, isNull);
  });

  test('reschedule and edit move the reminder', () async {
    final s = service();
    final id = await s.create(draft(const Duration(days: 1)));

    final later = clock.current.add(const Duration(days: 3));
    await s.reschedule(id, later);
    expect(notifications.scheduled[id]!.at, later);

    final followUp = (await repo.getFollowUpById(id))!;
    await s.update(followUp.copyWith(title: 'Call back'));
    expect(notifications.scheduled[id]!.title, 'Call back');

    // Moved into the past: the reminder goes away.
    await s.reschedule(id, clock.current.subtract(const Duration(hours: 1)));
    expect(notifications.scheduled, isEmpty);
    expect((await repo.getFollowUpById(id))!.notificationId, isNull);
  });

  test('complete and cancel remove the reminder', () async {
    final s = service();
    final a = await s.create(draft(const Duration(days: 1)));
    final b = await s.create(draft(const Duration(days: 2)));

    await s.complete(a);
    await s.cancel(b);

    expect(notifications.scheduled, isEmpty);
    expect((await repo.getFollowUpById(a))!.notificationId, isNull);
    expect((await repo.getFollowUpById(b))!.notificationId, isNull);
  });

  test('resyncAll rebuilds reminders Android dropped', () async {
    final s = service();
    final id = await s.create(draft(const Duration(days: 1)));
    await s.create(draft(const Duration(hours: -1)));
    // e.g. the app was force-stopped or updated.
    notifications.scheduled.clear();

    await s.resyncAll();

    expect(notifications.scheduled.keys, [id]);
  });

  test("a deleted lead's reminders stop and return on restore", () async {
    final s = service();
    final id = await s.create(draft(const Duration(days: 1)));
    final leads = LeadRepository(db);

    await leads.deleteLead(leadId);
    await s.resyncAll();
    expect(notifications.scheduled, isEmpty);

    await leads.restoreLead(leadId);
    await s.resyncAll();
    expect(notifications.scheduled.keys, [id]);
  });

  test('turning reminders off clears every reminder', () async {
    await service().create(draft(const Duration(days: 1)));
    await service(enabled: false).resyncAll();
    expect(notifications.scheduled, isEmpty);
  });

  test('a reminder failure never blocks the follow-up', () async {
    final id = await service(
      using: _BrokenNotifications(),
    ).create(draft(const Duration(days: 1)));
    final saved = (await repo.getFollowUpById(id))!;
    expect(saved.title, 'Send quote');
    expect(saved.notificationId, isNull);
  });

  test('payload round-trips the lead id', () {
    expect(leadIdFromPayload(reminderPayload(42)), 42);
    expect(leadIdFromPayload(null), isNull);
    expect(leadIdFromPayload('other:1'), isNull);
    expect(leadIdFromPayload('lead:x'), isNull);
  });
}
