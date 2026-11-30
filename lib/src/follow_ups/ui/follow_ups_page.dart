import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lead_tracker/core/error/app_exception.dart';
import 'package:lead_tracker/core/extension/async_value.dart';
import 'package:lead_tracker/src/follow_ups/data/models/follow_up.dart';
import 'package:lead_tracker/src/follow_ups/providers/follow_up_providers.dart';
import 'package:lead_tracker/src/follow_ups/ui/components/follow_up_sheet.dart';
import 'package:lead_tracker/src/follow_ups/ui/components/follow_up_tile.dart';
import 'package:lead_tracker/src/leads/ui/components/lead_picker_sheet.dart';
import 'package:lead_tracker/src/routes/app_router.gr.dart';
import 'package:lead_tracker/src/shared/components/app_confirmation.dart';
import 'package:lead_tracker/src/shared/components/app_empty_widget.dart';
import 'package:lead_tracker/src/shared/components/app_snack_bar.dart';

/// Overdue · Today · Upcoming · Done.
@RoutePage()
class FollowUpsPage extends ConsumerWidget {
  const FollowUpsPage({super.key});

  Future<void> _add(BuildContext context) async {
    final lead = await showLeadPicker(context, title: 'Follow up with…');
    if (lead == null || !context.mounted) {
      return;
    }
    await showFollowUpSheet(context, leadId: lead.id, leadName: lead.name);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overview = ref.watch(followUpListProvider);
    final groups = overview.value?.groups;
    String tab(String label, int? count) =>
        count == null || count == 0 ? label : '$label ($count)';

    return DefaultTabController(
      length: 4,
      // Open on Overdue when something is overdue, else Today.
      initialIndex: (groups?.overdue.isNotEmpty ?? false) ? 0 : 1,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Follow-ups'),
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              Tab(text: tab('Overdue', groups?.overdue.length)),
              Tab(text: tab('Today', groups?.today.length)),
              Tab(text: tab('Upcoming', groups?.upcoming.length)),
              const Tab(text: 'Done'),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          heroTag: 'add-follow-up',
          onPressed: () => _add(context),
          icon: const Icon(Icons.add_alarm),
          label: const Text('Add'),
        ),
        body: overview.unfold(
          (data) => TabBarView(
            children: [
              _FollowUpList(
                items: data.groups.overdue,
                empty: 'Nothing overdue',
              ),
              _FollowUpList(
                items: data.groups.today,
                empty: 'Nothing else due today',
              ),
              _FollowUpList(
                items: data.groups.upcoming,
                empty: 'No upcoming follow-ups',
              ),
              _FollowUpList(items: data.done, empty: 'Nothing done yet'),
            ],
          ),
          onRetry: () => ref.invalidate(followUpListProvider),
        ),
      ),
    );
  }
}

class _FollowUpList extends ConsumerWidget {
  const _FollowUpList({required this.items, required this.empty});

  final List<FollowUpWithLead> items;
  final String empty;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (items.isEmpty) {
      return AppEmptyWidget(icon: Icons.event_available, title: empty);
    }
    final list = ref.read(followUpListProvider.notifier);

    Future<void> run(Future<void> Function() action) async {
      try {
        await action();
      } on AppException catch (e) {
        e.message.showSnackBar();
      }
    }

    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 96),
      itemCount: items.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final item = items[index];
        final followUp = item.followUp;
        void openLead() =>
            context.router.push(LeadDetailRoute(leadId: followUp.leadId));
        return FollowUpTile(
          key: ValueKey(followUp.id),
          followUp: followUp,
          leadName: item.leadName,
          onTap: followUp.status == FollowUpStatus.pending
              ? () => showFollowUpSheet(
                  context,
                  leadId: followUp.leadId,
                  leadName: item.leadName,
                  existing: followUp,
                )
              : openLead,
          onComplete: () => run(() => list.complete(followUp)),
          onMenu: (action) async {
            switch (action) {
              case FollowUpMenuAction.edit:
                await showFollowUpSheet(
                  context,
                  leadId: followUp.leadId,
                  leadName: item.leadName,
                  existing: followUp,
                );
              case FollowUpMenuAction.snooze:
                await run(
                  () => list.reschedule(
                    followUp,
                    snoozedDueAt(followUp, DateTime.now()),
                  ),
                );
              case FollowUpMenuAction.openLead:
                openLead();
              case FollowUpMenuAction.cancel:
                final confirmed = await showAppConfirmation(
                  context,
                  title: 'Cancel this follow-up?',
                  message:
                      'It moves to Done as cancelled and its reminder '
                      'is removed.',
                  confirmLabel: 'Cancel follow-up',
                  destructive: true,
                );
                if (confirmed) {
                  await run(() => list.cancel(followUp));
                }
            }
          },
        );
      },
    );
  }
}
