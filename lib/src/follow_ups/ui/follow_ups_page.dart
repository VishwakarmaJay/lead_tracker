import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lead_tracker/core/error/app_exception.dart';
import 'package:lead_tracker/core/extension/async_value.dart';
import 'package:lead_tracker/core/extension/context.dart';
import 'package:lead_tracker/core/utils/group_by_day.dart';
import 'package:lead_tracker/src/follow_ups/data/models/follow_up.dart';
import 'package:lead_tracker/src/follow_ups/providers/follow_up_providers.dart';
import 'package:lead_tracker/src/follow_ups/ui/components/follow_up_card.dart';
import 'package:lead_tracker/src/follow_ups/ui/components/follow_up_sheet.dart';
import 'package:lead_tracker/src/follow_ups/ui/components/follow_up_tile.dart';
import 'package:lead_tracker/src/leads/ui/components/lead_picker_sheet.dart';
import 'package:lead_tracker/src/routes/app_router.gr.dart';
import 'package:lead_tracker/src/shared/components/app_confirmation.dart';
import 'package:lead_tracker/src/shared/components/app_empty_widget.dart';
import 'package:lead_tracker/src/shared/components/app_section.dart';
import 'package:lead_tracker/src/shared/components/app_snack_bar.dart';
import 'package:lead_tracker/src/shared/components/app_tab_header.dart';

/// Which list the Follow-ups tab shows.
enum FollowUpView { overdue, today, upcoming, done }

/// Overdue · Today · Upcoming · Done, chosen with chips under the header.
@RoutePage()
class FollowUpsPage extends ConsumerStatefulWidget {
  const FollowUpsPage({super.key});

  @override
  ConsumerState<FollowUpsPage> createState() => _FollowUpsPageState();
}

class _FollowUpsPageState extends ConsumerState<FollowUpsPage> {
  /// Null until the user picks: then it opens on Overdue when something is
  /// overdue, else Today.
  FollowUpView? _view;

  Future<void> _add() async {
    final lead = await showLeadPicker(context, title: 'Follow up with…');
    if (lead == null || !mounted) {
      return;
    }
    await showFollowUpSheet(context, leadId: lead.id, leadName: lead.name);
  }

  @override
  Widget build(BuildContext context) {
    final overview = ref.watch(followUpListProvider);
    final groups = overview.value?.groups;
    final view =
        _view ??
        ((groups?.overdue.isNotEmpty ?? false)
            ? FollowUpView.overdue
            : FollowUpView.today);

    return Scaffold(
      appBar: const AppTabHeader(title: 'Follow-ups'),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'add-follow-up',
        onPressed: _add,
        icon: const Icon(Icons.add_alarm),
        label: const Text('New follow-up'),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _ViewChips(
            selected: view,
            counts: {
              FollowUpView.overdue: groups?.overdue.length,
              FollowUpView.today: groups?.today.length,
              FollowUpView.upcoming: groups?.upcoming.length,
              FollowUpView.done: null,
            },
            onSelected: (value) => setState(() => _view = value),
          ),
          Expanded(
            child: overview.unfold(
              (data) => switch (view) {
                FollowUpView.overdue => _Section(
                  key: const ValueKey('overdue'),
                  groups: [
                    (label: 'Attention required', items: data.groups.overdue),
                  ],
                  attention: true,
                  empty: 'Nothing overdue',
                ),
                FollowUpView.today => _Section(
                  key: const ValueKey('today'),
                  groups: [
                    (label: "Today's schedule", items: data.groups.today),
                  ],
                  empty: 'Nothing else due today',
                ),
                FollowUpView.upcoming => _Section(
                  key: const ValueKey('upcoming'),
                  groups: groupByDay(
                    data.groups.upcoming,
                    (item) => item.followUp.dueAt,
                  ),
                  empty: 'No upcoming follow-ups',
                ),
                FollowUpView.done => _Section(
                  key: const ValueKey('done'),
                  groups: [(label: 'Done and cancelled', items: data.done)],
                  empty: 'Nothing done yet',
                ),
              },
              onRetry: () => ref.invalidate(followUpListProvider),
            ),
          ),
        ],
      ),
    );
  }
}

/// Overdue (red) · Today · Upcoming · Done, each with its count.
class _ViewChips extends StatelessWidget {
  const _ViewChips({
    required this.selected,
    required this.counts,
    required this.onSelected,
  });

  final FollowUpView selected;
  final Map<FollowUpView, int?> counts;
  final ValueChanged<FollowUpView> onSelected;

  static const _labels = {
    FollowUpView.overdue: 'Overdue',
    FollowUpView.today: 'Today',
    FollowUpView.upcoming: 'Upcoming',
    FollowUpView.done: 'Done',
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        children: [
          for (final view in FollowUpView.values) ...[
            if (view != FollowUpView.overdue) const SizedBox(width: 8),
            Builder(
              builder: (context) {
                final isSelected = view == selected;
                // No badge for an empty list ("Today 0" is noise).
                final rawCount = counts[view];
                final count = (rawCount ?? 0) > 0 ? rawCount : null;
                final urgent = view == FollowUpView.overdue && (count ?? 0) > 0;
                final foreground = isSelected
                    ? colors.onPrimary
                    : urgent
                    ? colors.danger
                    : colors.text;
                final background = isSelected
                    ? colors.primary
                    : urgent
                    ? colors.danger.withValues(alpha: 0.1)
                    : colors.mutedText.withValues(alpha: 0.08);
                return Semantics(
                  button: true,
                  selected: isSelected,
                  inMutuallyExclusiveGroup: true,
                  label: count == null
                      ? _labels[view]
                      : '${_labels[view]}, $count',
                  excludeSemantics: true,
                  onTap: () => onSelected(view),
                  child: Material(
                    color: background,
                    shape: const StadiumBorder(),
                    child: InkWell(
                      customBorder: const StadiumBorder(),
                      onTap: () => onSelected(view),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _labels[view]!,
                              style: context.text.label.copyWith(
                                color: foreground,
                              ),
                            ),
                            if (count != null) ...[
                              const SizedBox(width: 8),
                              _CountBadge(
                                count: count,
                                color: isSelected
                                    ? colors.onPrimary.withValues(alpha: 0.25)
                                    : urgent
                                    ? colors.danger
                                    : colors.mutedText.withValues(alpha: 0.15),
                                textColor: isSelected || urgent
                                    ? colors.onPrimary
                                    : colors.text,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _CountBadge extends StatelessWidget {
  const _CountBadge({
    required this.count,
    required this.color,
    required this.textColor,
  });

  final int count;
  final Color color;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 20),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        '$count',
        textAlign: TextAlign.center,
        style: context.text.caption.copyWith(
          color: textColor,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// One or more headed groups of follow-up cards.
class _Section extends ConsumerWidget {
  const _Section({
    required this.groups,
    required this.empty,
    this.attention = false,
    super.key,
  });

  final List<DayGroup<FollowUpWithLead>> groups;
  final String empty;

  /// Red "attention required" heading (Overdue).
  final bool attention;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (groups.every((g) => g.items.isEmpty)) {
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

    Widget card(FollowUpWithLead item) {
      final followUp = item.followUp;
      void openLead() =>
          context.router.push(LeadDetailRoute(leadId: followUp.leadId));
      Future<void> edit() => showFollowUpSheet(
        context,
        leadId: followUp.leadId,
        leadName: item.leadName,
        existing: followUp,
      );
      return FollowUpCard(
        key: ValueKey(followUp.id),
        item: item,
        onTap: followUp.status == FollowUpStatus.pending ? edit : openLead,
        onComplete: () => run(() => list.complete(followUp)),
        onSnooze: () => run(
          () =>
              list.reschedule(followUp, snoozedDueAt(followUp, DateTime.now())),
        ),
        onCall: () => run(() async {
          if (!await list.callLead(followUp.leadId)) {
            'No phone app could open this number.'.showSnackBar();
          }
        }),
        onMenu: (action) async {
          switch (action) {
            case FollowUpMenuAction.edit:
              await edit();
            case FollowUpMenuAction.openLead:
              openLead();
            case FollowUpMenuAction.snooze:
              await run(
                () => list.reschedule(
                  followUp,
                  snoozedDueAt(followUp, DateTime.now()),
                ),
              );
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
    }

    return CustomScrollView(
      slivers: [
        for (final group in groups)
          if (group.items.isNotEmpty)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              sliver: SliverMainAxisGroup(
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
                      child: AppSectionHeader(
                        label: group.label,
                        icon: attention ? Icons.warning_amber_rounded : null,
                        color: attention ? context.colors.danger : null,
                        trailing: group.items.length == 1
                            ? '1 task'
                            : '${group.items.length} tasks',
                      ),
                    ),
                  ),
                  SliverList.separated(
                    itemCount: group.items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) => card(group.items[index]),
                  ),
                ],
              ),
            ),
        const SliverToBoxAdapter(child: SizedBox(height: 96)),
      ],
    );
  }
}
