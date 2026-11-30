import 'package:flutter/foundation.dart';
import 'package:lead_tracker/src/calls/providers/pending_call_provider.dart';
import 'package:lead_tracker/src/dashboard/providers/dashboard_provider.dart';
import 'package:lead_tracker/src/follow_ups/data/follow_up_repository.dart';
import 'package:lead_tracker/src/follow_ups/data/models/follow_up.dart';
import 'package:lead_tracker/src/follow_ups/services/follow_up_service.dart';
import 'package:lead_tracker/src/leads/data/lead_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'follow_up_providers.g.dart';

@immutable
class FollowUpOverview {
  const FollowUpOverview({required this.groups, required this.done});

  final FollowUpGroups groups;

  /// Completed and cancelled, most recent first.
  final List<FollowUpWithLead> done;
}

/// Everything the Follow-ups tab shows. Day boundaries are computed when it
/// loads; the home shell refreshes it when the app comes back to the front.
@riverpod
class FollowUpList extends _$FollowUpList {
  @override
  Future<FollowUpOverview> build() async {
    final repo = ref.watch(followUpRepositoryProvider);
    final pending = repo.listPendingWithLeads();
    final done = repo.listClosedWithLeads();
    return FollowUpOverview(
      groups: FollowUpGroups.from(await pending, DateTime.now()),
      done: await done,
    );
  }

  Future<void> complete(FollowUp followUp) =>
      _change(followUp, (s) => s.complete(followUp.id));

  Future<void> cancel(FollowUp followUp) =>
      _change(followUp, (s) => s.cancel(followUp.id));

  Future<void> reschedule(FollowUp followUp, DateTime dueAt) =>
      _change(followUp, (s) => s.reschedule(followUp.id, dueAt));

  /// Opens the dialer for [leadId] and remembers the call, so "Log call" is
  /// offered on return. False when the lead is gone or no dialer opened.
  Future<bool> callLead(int leadId) async {
    // Read before the await: this provider may be rebuilt meanwhile.
    final tracker = ref.read(pendingCallTrackerProvider.notifier);
    final lead = await ref.read(leadRepositoryProvider).getLeadById(leadId);
    if (lead == null) {
      return false;
    }
    return tracker.dial(lead);
  }

  Future<void> _change(
    FollowUp followUp,
    Future<void> Function(FollowUpService service) action,
  ) async {
    await action(ref.read(followUpServiceProvider));
    ref
      ..refreshFollowUpViews(leadId: followUp.leadId, skipList: true)
      ..invalidateSelf();
  }
}

/// Overdue + due today, for the Follow-ups tab badge.
@riverpod
int followUpBadgeCount(Ref ref) =>
    ref.watch(followUpListProvider).value?.groups.attentionCount ?? 0;

/// One lead's pending follow-ups (lead detail).
@riverpod
class LeadFollowUps extends _$LeadFollowUps {
  @override
  Future<List<FollowUp>> build(int leadId) async {
    final all = await ref.watch(followUpRepositoryProvider).listForLead(leadId);
    return [
      for (final followUp in all)
        if (followUp.status == FollowUpStatus.pending) followUp,
    ];
  }

  Future<void> complete(FollowUp followUp) async {
    await ref.read(followUpServiceProvider).complete(followUp.id);
    ref
      ..refreshFollowUpViews(leadId: leadId, skipLead: true)
      ..invalidateSelf();
  }
}

/// Saves the follow-up sheet (create or edit).
@riverpod
class FollowUpEditor extends _$FollowUpEditor {
  @override
  bool build() => false; // true while saving

  Future<void> save({
    required int leadId,
    required String title,
    required DateTime dueAt,
    String? note,
    FollowUp? existing,
  }) async {
    state = true;
    try {
      final service = ref.read(followUpServiceProvider);
      final cleanNote = note?.trim();
      final noteOrNull = cleanNote == null || cleanNote.isEmpty
          ? null
          : cleanNote;
      if (existing == null) {
        await service.create(
          FollowUpDraft(
            leadId: leadId,
            title: title.trim(),
            dueAt: dueAt,
            note: noteOrNull,
          ),
        );
      } else {
        await service.update(
          existing.copyWith(
            title: title.trim(),
            dueAt: dueAt,
            note: () => noteOrNull,
          ),
        );
      }
      ref.refreshFollowUpViews(leadId: leadId);
    } finally {
      if (ref.mounted) {
        state = false;
      }
    }
  }
}

/// Re-reads follow-up screens after a write. A provider can't invalidate
/// itself through `invalidate`, so the list/lead notifiers skip themselves
/// and call `invalidateSelf()`.
extension FollowUpRefresh on Ref {
  void refreshFollowUpViews({
    int? leadId,
    bool skipList = false,
    bool skipLead = false,
  }) {
    invalidate(dashboardProvider);
    if (!skipList) {
      invalidate(followUpListProvider);
    }
    if (leadId != null && !skipLead) {
      invalidate(leadFollowUpsProvider(leadId));
    }
  }
}
