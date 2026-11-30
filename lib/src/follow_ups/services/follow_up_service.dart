import 'package:lead_tracker/core/extension/log.dart';
import 'package:lead_tracker/core/instances/notification_service.dart';
import 'package:lead_tracker/core/utils/formatters.dart';
import 'package:lead_tracker/src/follow_ups/data/follow_up_repository.dart';
import 'package:lead_tracker/src/follow_ups/data/models/follow_up.dart';
import 'package:lead_tracker/src/settings/providers/settings_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'follow_up_service.g.dart';

/// Follow-up changes plus their reminders.
///
/// Every write goes to SQLite first; the reminder is then brought in line
/// with the row (scheduled, moved, or cancelled). A reminder error is logged
/// and never undoes or blocks the follow-up itself — reminders are a
/// convenience, the list is the source of truth.
///
/// The reminder's notification id is the follow-up's row id, stored in
/// `notification_id` while one is scheduled.
class FollowUpService {
  FollowUpService({
    required FollowUpRepository repository,
    required ReminderNotifications notifications,
    required bool remindersEnabled,
    DateTime Function()? now,
  }) : _repository = repository,
       _notifications = notifications,
       _remindersEnabled = remindersEnabled,
       _now = now ?? DateTime.now;

  final FollowUpRepository _repository;
  final ReminderNotifications _notifications;
  final bool _remindersEnabled;
  final DateTime Function() _now;

  Future<int> create(FollowUpDraft draft) async {
    final id = await _repository.createFollowUp(draft);
    await syncReminder(id);
    return id;
  }

  /// Saves title, note, and due time of a pending follow-up.
  Future<void> update(FollowUp followUp) async {
    await _repository.updateFollowUp(followUp);
    await syncReminder(followUp.id);
  }

  Future<void> reschedule(int id, DateTime dueAt) async {
    await _repository.reschedule(id, dueAt);
    await syncReminder(id);
  }

  Future<void> complete(int id) async {
    await _repository.complete(id);
    await syncReminder(id);
  }

  Future<void> cancel(int id) async {
    await _repository.cancel(id);
    await syncReminder(id);
  }

  /// Schedules, moves, or removes one follow-up's reminder to match its row.
  /// A reminder exists only for a pending follow-up of an active lead, due in
  /// the future, with reminders turned on.
  Future<void> syncReminder(int id) async {
    try {
      final item = await _repository.getWithLead(id);
      if (item == null) {
        await _notifications.cancel(id);
        return;
      }
      if (_wantsReminder(item)) {
        await _schedule(item);
      } else {
        await _notifications.cancel(id);
        if (item.followUp.notificationId != null) {
          await _repository.setNotificationId(id, null);
        }
      }
    } on Exception catch (e) {
      'Reminder sync failed: ${e.runtimeType}'.logWarning();
    }
  }

  /// Rebuilds every reminder from the database: after turning reminders on
  /// or off, deleting/restoring a lead, and on each app start (Android drops
  /// scheduled alarms when an app is force-stopped or updated).
  Future<void> resyncAll() async {
    try {
      await _notifications.cancelAll();
      await _repository.clearAllNotificationIds();
      if (!_remindersEnabled) {
        return;
      }
      for (final item in await _repository.listPendingWithLeads()) {
        if (_wantsReminder(item)) {
          await _schedule(item);
        }
      }
    } on Exception catch (e) {
      'Reminder resync failed: ${e.runtimeType}'.logWarning();
    }
  }

  bool _wantsReminder(FollowUpWithLead item) =>
      _remindersEnabled &&
      !item.leadDeleted &&
      item.followUp.status == FollowUpStatus.pending &&
      item.followUp.dueAt.isAfter(_now());

  Future<void> _schedule(FollowUpWithLead item) async {
    final followUp = item.followUp;
    final note = followUp.note;
    await _notifications.schedule(
      id: followUp.id,
      title: followUp.title,
      body: [
        '${item.leadName} · ${formatTime(followUp.dueAt)}',
        ?note,
      ].join('\n'),
      at: followUp.dueAt,
      payload: reminderPayload(followUp.leadId),
    );
    await _repository.setNotificationId(followUp.id, followUp.id);
  }
}

/// Payload carried by a reminder; tapping it opens this lead.
String reminderPayload(int leadId) => 'lead:$leadId';

/// The lead id in a reminder payload, or null.
int? leadIdFromPayload(String? payload) {
  if (payload == null || !payload.startsWith('lead:')) {
    return null;
  }
  return int.tryParse(payload.substring(5));
}

@riverpod
FollowUpService followUpService(Ref ref) => FollowUpService(
  repository: ref.watch(followUpRepositoryProvider),
  notifications: ref.watch(notificationServiceProvider),
  remindersEnabled:
      ref.watch(settingsProvider).value?.notificationEnabled ?? false,
);
