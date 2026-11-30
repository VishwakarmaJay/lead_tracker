import 'package:flutter_test/flutter_test.dart';
import 'package:lead_tracker/src/calls/providers/call_log_editor_provider.dart';
import 'package:lead_tracker/src/follow_ups/data/follow_up_repository.dart';
import 'package:lead_tracker/src/follow_ups/data/models/follow_up.dart';
import 'package:lead_tracker/src/follow_ups/providers/follow_up_providers.dart';
import 'package:lead_tracker/src/leads/providers/lead_detail_provider.dart';
import 'package:lead_tracker/src/settings/providers/settings_provider.dart';

import '../helpers/fake_notifications.dart';
import '../helpers/fixtures.dart';
import '../helpers/test_container.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('editor creates and edits; list, badge and lead view follow', () async {
    final (container, db) = await createTestContainer();
    final leadId = await insertLead(db);
    container
      ..listen(followUpEditorProvider, (_, _) {})
      ..listen(followUpListProvider, (_, _) {})
      ..listen(followUpBadgeCountProvider, (_, _) {})
      ..listen(leadFollowUpsProvider(leadId), (_, _) {});
    final editor = container.read(followUpEditorProvider.notifier);
    final now = DateTime.now();

    await editor.save(
      leadId: leadId,
      title: '  Send portfolio ',
      dueAt: now.subtract(const Duration(hours: 1)),
      note: '   ',
    );
    await editor.save(
      leadId: leadId,
      title: 'Call back',
      dueAt: now.add(const Duration(days: 2)),
    );

    final overview = await container.read(followUpListProvider.future);
    expect(overview.groups.overdue.single.followUp.title, 'Send portfolio');
    expect(overview.groups.overdue.single.followUp.note, isNull);
    expect(overview.groups.upcoming.single.leadName, 'Asha');
    expect(container.read(followUpBadgeCountProvider), 1);
    expect(
      await container.read(leadFollowUpsProvider(leadId).future),
      hasLength(2),
    );

    final existing = overview.groups.upcoming.single.followUp;
    await editor.save(
      leadId: leadId,
      title: 'Call back after 6',
      dueAt: existing.dueAt,
      existing: existing,
    );
    final edited = await container.read(followUpListProvider.future);
    expect(edited.groups.upcoming.single.followUp.title, 'Call back after 6');
  });

  test('complete, cancel, snooze from the list', () async {
    final (container, db) = await createTestContainer();
    final leadId = await insertLead(db);
    final repo = FollowUpRepository(db);
    final due = DateTime.now().add(const Duration(hours: 2));
    for (final title in ['a', 'b', 'c']) {
      await repo.createFollowUp(
        FollowUpDraft(leadId: leadId, title: title, dueAt: due),
      );
    }
    container.listen(followUpListProvider, (_, _) {});
    final list = container.read(followUpListProvider.notifier);
    // Whether "in 2 hours" is Today or Upcoming depends on the clock, so
    // look at all pending groups together.
    List<FollowUp> pending(FollowUpOverview overview) => [
      ...overview.groups.overdue,
      ...overview.groups.today,
      ...overview.groups.upcoming,
    ].map((i) => i.followUp).toList();
    final before = pending(await container.read(followUpListProvider.future));
    final byTitle = {for (final f in before) f.title: f};

    final later = due.add(const Duration(days: 1));
    await list.complete(byTitle['a']!);
    await list.cancel(byTitle['b']!);
    await list.reschedule(byTitle['c']!, later);

    final after = await container.read(followUpListProvider.future);
    final stillPending = pending(after).single;
    expect(stillPending.title, 'c');
    expect(
      stillPending.dueAt.millisecondsSinceEpoch,
      later.millisecondsSinceEpoch,
    );
    expect(
      after.done.map((i) => (i.followUp.title, i.followUp.status)),
      containsAll([
        ('a', FollowUpStatus.completed),
        ('b', FollowUpStatus.cancelled),
      ]),
    );
  });

  test('logging a call can add a follow-up with the summary as note', () async {
    final notifications = FakeNotifications();
    final (container, db) = await createTestContainer(
      notifications: notifications,
    );
    final leadId = await insertLead(db, name: 'Bharat');
    container.listen(callLogEditorProvider, (_, _) {});
    final at = DateTime.now().add(const Duration(days: 1));

    await container
        .read(callLogEditorProvider.notifier)
        .save(
          CallLogInput(
            leadId: leadId,
            calledAt: DateTime.now(),
            summary: 'Wants the deck',
            followUpAt: at,
          ),
        );

    final followUp = (await FollowUpRepository(db).listForLead(leadId)).single;
    expect(followUp.title, 'Follow up with Bharat');
    expect(followUp.note, 'Wants the deck');
    // Stored as UTC milliseconds.
    expect(followUp.dueAt.millisecondsSinceEpoch, at.millisecondsSinceEpoch);
    // Reminders are off by default: nothing scheduled.
    expect(notifications.scheduled, isEmpty);
  });

  group('reminders switch', () {
    test('turning on asks permission once, saves, schedules', () async {
      final notifications = FakeNotifications(systemAllowed: false);
      final (container, db) = await createTestContainer(
        notifications: notifications,
      );
      final leadId = await insertLead(db);
      final id = await FollowUpRepository(db).createFollowUp(
        FollowUpDraft(
          leadId: leadId,
          title: 'x',
          dueAt: DateTime.now().add(const Duration(days: 1)),
        ),
      );

      final result = await container
          .read(settingsProvider.notifier)
          .setRemindersEnabled(enabled: true);

      expect(result, ReminderToggleResult.done);
      expect(notifications.permissionRequests, 1);
      expect(
        container.read(settingsProvider).value!.notificationEnabled,
        isTrue,
      );
      expect(notifications.scheduled.keys, [id]);

      await container
          .read(settingsProvider.notifier)
          .setRemindersEnabled(enabled: false);
      expect(notifications.scheduled, isEmpty);
    });

    test('a denied permission keeps reminders off', () async {
      final notifications = FakeNotifications(
        systemAllowed: false,
        grantOnRequest: false,
      );
      final (container, _) = await createTestContainer(
        notifications: notifications,
      );

      final result = await container
          .read(settingsProvider.notifier)
          .setRemindersEnabled(enabled: true);

      expect(result, ReminderToggleResult.permissionDenied);
      expect(
        container.read(settingsProvider).value!.notificationEnabled,
        isFalse,
      );
    });

    test('no prompt when Android already allows notifications', () async {
      final notifications = FakeNotifications();
      final (container, _) = await createTestContainer(
        notifications: notifications,
      );
      await container
          .read(settingsProvider.notifier)
          .setRemindersEnabled(enabled: true);
      expect(notifications.permissionRequests, 0);
    });
  });

  test('deleting a lead stops its reminders; Undo brings them back', () async {
    final notifications = FakeNotifications();
    final (container, db) = await createTestContainer(
      notifications: notifications,
    );
    await container
        .read(settingsProvider.notifier)
        .setRemindersEnabled(enabled: true);
    final leadId = await insertLead(db);
    container
      ..listen(followUpEditorProvider, (_, _) {})
      ..listen(leadDetailProvider(leadId), (_, _) {});
    await container
        .read(followUpEditorProvider.notifier)
        .save(
          leadId: leadId,
          title: 'x',
          dueAt: DateTime.now().add(const Duration(days: 1)),
        );
    expect(notifications.scheduled, hasLength(1));
    await container.read(leadDetailProvider(leadId).future);

    await container.read(leadDetailProvider(leadId).notifier).delete();
    expect(notifications.scheduled, isEmpty);

    await container.read(leadDetailProvider(leadId).notifier).restore();
    expect(notifications.scheduled, hasLength(1));
  });
}
