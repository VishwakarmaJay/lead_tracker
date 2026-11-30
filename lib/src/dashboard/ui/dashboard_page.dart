import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lead_tracker/core/error/app_exception.dart';
import 'package:lead_tracker/core/extension/async_value.dart';
import 'package:lead_tracker/core/extension/context.dart';
import 'package:lead_tracker/src/calls/ui/components/call_log_tile.dart';
import 'package:lead_tracker/src/dashboard/data/dashboard_repository.dart';
import 'package:lead_tracker/src/dashboard/providers/dashboard_provider.dart';
import 'package:lead_tracker/src/follow_ups/providers/follow_up_providers.dart';
import 'package:lead_tracker/src/follow_ups/ui/components/follow_up_tile.dart';
import 'package:lead_tracker/src/leads/data/models/lead.dart';
import 'package:lead_tracker/src/leads/providers/lead_list_provider.dart';
import 'package:lead_tracker/src/leads/ui/components/lead_labels.dart';
import 'package:lead_tracker/src/recordings/providers/shared_inbox_provider.dart';
import 'package:lead_tracker/src/routes/app_router.gr.dart';
import 'package:lead_tracker/src/settings/providers/settings_provider.dart';
import 'package:lead_tracker/src/shared/components/app_empty_widget.dart';
import 'package:lead_tracker/src/shared/components/app_snack_bar.dart';
import 'package:lead_tracker/src/shared/components/lead_tracker_logo.dart';

/// Tab indexes in the home shell.
abstract final class _Tab {
  static const leads = 1;
  static const calls = 2;
  static const followUps = 3;
}

/// A summary of the work that needs attention. Every number comes straight
/// from SQLite; tapping one opens the matching list.
///
/// Layout follows docs/design (Google Stitch, Nov 2026): logo header, one
/// notice, 2×2 number tiles, status pills, follow-up and call cards.
@RoutePage()
class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(dashboardProvider);
    return Scaffold(
      appBar: const _Header(),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(dashboardProvider.future),
        child: summary.unfold(
          (data) => data.totalLeads == 0
              ? const _Welcome()
              : _DashboardBody(summary: data),
          onRetry: () => ref.invalidate(dashboardProvider),
        ),
      ),
    );
  }
}

/// Logo, a small "LEAD TRACKER" overline, and the screen title, with a
/// hairline under it.
class _Header extends StatelessWidget implements PreferredSizeWidget {
  const _Header();

  @override
  Size get preferredSize => const Size.fromHeight(73);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      toolbarHeight: 72,
      titleSpacing: 16,
      title: Row(
        children: [
          const LeadTrackerLogo(),
          const SizedBox(width: 12),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                ExcludeSemantics(
                  child: Text(
                    'LEAD TRACKER',
                    style: context.text.caption.copyWith(
                      fontSize: 11,
                      letterSpacing: 1.2,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                Semantics(
                  header: true,
                  child: Text('Dashboard', style: context.text.title),
                ),
              ],
            ),
          ),
        ],
      ),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Divider(height: 1, color: context.colors.border),
      ),
    );
  }
}

class _Welcome extends StatelessWidget {
  const _Welcome();

  @override
  Widget build(BuildContext context) {
    // Scrollable so pull-to-refresh still works.
    return ListView(
      children: [
        const SizedBox(height: 80),
        AppEmptyWidget(
          icon: Icons.waving_hand_outlined,
          title: 'Welcome to Lead Tracker',
          message:
              'Add your prospects one by one, or import a list from '
              'Excel or CSV.',
          action: Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              FilledButton.icon(
                onPressed: () => context.router.push(LeadFormRoute()),
                icon: const Icon(Icons.person_add_alt_1),
                label: const Text('Add lead'),
              ),
              OutlinedButton.icon(
                onPressed: () => context.router.push(const ImportRoute()),
                icon: const Icon(Icons.upload_file),
                label: const Text('Import'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DashboardBody extends ConsumerWidget {
  const _DashboardBody({required this.summary});

  final DashboardSummary summary;

  void _openLeads(
    BuildContext context,
    WidgetRef ref, {
    LeadStatus? status,
    LeadTemperature? temperature,
  }) {
    ref.read(leadListFilterProvider.notifier)
      ..clearFilters()
      ..setStatus(status)
      ..setTemperature(temperature);
    context.tabsRouter.setActiveIndex(_Tab.leads);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final waiting = ref.watch(sharedInboxProvider).where((i) => !i.isFailed);
    final lastBackup = ref.watch(settingsProvider).value?.lastBackupAt;
    final backupDue =
        lastBackup == null ||
        DateTime.now().difference(lastBackup) > const Duration(days: 14);

    // One notice at a time: waiting recordings matter more than a backup.
    final Widget? notice;
    if (waiting.isNotEmpty) {
      notice = _Notice(
        icon: Icons.graphic_eq,
        text:
            '${waiting.length} shared '
            "recording${waiting.length == 1 ? '' : 's'} waiting for a lead",
        onTap: () => context.router.push(const SharedInboxRoute()),
      );
    } else if (backupDue) {
      notice = _Notice(
        icon: Icons.cloud_upload_outlined,
        text: lastBackup == null
            ? 'You have no backup yet. Save one off this phone.'
            : "It's been a while since your last backup.",
        onTap: () => context.router.push(const BackupRoute()),
      );
    } else {
      notice = null;
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
      children: [
        if (notice != null) ...[notice, const SizedBox(height: 20)],
        // Two rows of two tiles that grow with the text size (a fixed-ratio
        // grid overflowed with large fonts).
        _MetricRow(
          first: _Metric(
            value: summary.totalLeads,
            label: 'Leads',
            icon: Icons.people_outline,
            onTap: () => _openLeads(context, ref),
          ),
          second: _Metric(
            value: summary.hotLeads,
            label: 'Hot leads',
            icon: Icons.local_fire_department_outlined,
            iconColor: context.colors.hot,
            onTap: () =>
                _openLeads(context, ref, temperature: LeadTemperature.hot),
          ),
        ),
        const SizedBox(height: 16),
        _MetricRow(
          first: _Metric(
            value: summary.callsToday,
            label: 'Calls today',
            icon: Icons.call_outlined,
            onTap: () => context.tabsRouter.setActiveIndex(_Tab.calls),
          ),
          second: _Metric(
            value: summary.followUpsDue,
            label: 'Follow-ups due',
            icon: Icons.event_outlined,
            iconColor: context.colors.danger,
            // Red only when something is actually due.
            valueColor: summary.followUpsDue > 0 ? context.colors.danger : null,
            onTap: () => context.tabsRouter.setActiveIndex(_Tab.followUps),
          ),
        ),
        if (summary.leadsByStatus.isNotEmpty) ...[
          const _Heading('By status'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final MapEntry(key: status, value: count)
                  in summary.leadsByStatus.entries)
                _StatusPill(
                  label: status.label,
                  count: count,
                  onTap: () => _openLeads(context, ref, status: status),
                ),
            ],
          ),
        ],
        _Heading(
          'Next follow-ups',
          onSeeAll: () => context.tabsRouter.setActiveIndex(_Tab.followUps),
        ),
        if (summary.nextFollowUps.isEmpty)
          Text('Nothing scheduled.', style: context.text.bodyMuted)
        else
          _ListCard(
            children: [
              for (final item in summary.nextFollowUps)
                FollowUpTile(
                  key: ValueKey('f${item.followUp.id}'),
                  followUp: item.followUp,
                  leadName: item.leadName,
                  onTap: () => context.router.push(
                    LeadDetailRoute(leadId: item.followUp.leadId),
                  ),
                  onComplete: () async {
                    try {
                      await ref
                          .read(followUpListProvider.notifier)
                          .complete(item.followUp);
                    } on AppException catch (e) {
                      e.message.showSnackBar();
                    }
                  },
                ),
            ],
          ),
        _Heading(
          'Latest calls',
          onSeeAll: () => context.tabsRouter.setActiveIndex(_Tab.calls),
        ),
        if (summary.latestCalls.isEmpty)
          Text('No calls logged yet.', style: context.text.bodyMuted)
        else
          _ListCard(
            children: [
              for (final item in summary.latestCalls)
                CallLogTile(
                  key: ValueKey('c${item.call.id}'),
                  call: item.call,
                  leadName: item.leadName ?? item.call.phone ?? 'Unknown',
                  onTap: item.call.leadId == null || item.leadDeleted
                      ? null
                      : () => context.router.push(
                          LeadDetailRoute(leadId: item.call.leadId!),
                        ),
                ),
            ],
          ),
      ],
    );
  }
}

/// White card, hairline border, rows separated by hairlines.
class _ListCard extends StatelessWidget {
  const _ListCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          children: [
            for (final (index, child) in children.indexed) ...[
              if (index > 0) Divider(height: 1, color: context.colors.border),
              child,
            ],
          ],
        ),
      ),
    );
  }
}

/// Two tiles side by side, as tall as the taller one.
class _MetricRow extends StatelessWidget {
  const _MetricRow({required this.first, required this.second});

  final Widget first;
  final Widget second;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: first),
          const SizedBox(width: 16),
          Expanded(child: second),
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.value,
    required this.label,
    required this.icon,
    required this.onTap,
    this.iconColor,
    this.valueColor,
  });

  final int value;
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final Color? iconColor;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$value $label',
      excludeSemantics: true,
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  color: iconColor ?? context.colors.primary,
                  size: 22,
                ),
                const SizedBox(height: 14),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '$value',
                    style: context.text.title.copyWith(
                      fontSize: 32,
                      height: 1.1,
                      fontWeight: FontWeight.w700,
                      color: valueColor,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(label, style: context.text.bodyMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A rounded, outlined pill: "New · 11" with the count in grey.
class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.label,
    required this.count,
    required this.onTap,
  });

  final String label;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Show $count $label leads',
      excludeSemantics: true,
      child: Material(
        color: context.colors.surface,
        shape: StadiumBorder(side: BorderSide(color: context.colors.border)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text.rich(
              TextSpan(
                text: label,
                style: context.text.body,
                children: [
                  TextSpan(text: ' · $count', style: context.text.bodyMuted),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.title, {this.onSeeAll});

  final String title;
  final VoidCallback? onSeeAll;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 28, bottom: 10),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                style: context.text.subtitle.copyWith(fontSize: 18),
              ),
            ),
          ),
          if (onSeeAll != null)
            TextButton(
              onPressed: onSeeAll,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: const Size(48, 40),
              ),
              child: Text(
                'See all',
                semanticsLabel: 'See all $title',
                style: context.text.label.copyWith(
                  color: context.colors.primary,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A quiet tinted row with an outline: icon, text, chevron.
class _Notice extends StatelessWidget {
  const _Notice({required this.icon, required this.text, required this.onTap});

  final IconData icon;
  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final primary = context.colors.primary;
    return Material(
      color: primary.withValues(alpha: 0.07),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: primary.withValues(alpha: 0.18)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
          child: Row(
            children: [
              Icon(icon, color: primary),
              const SizedBox(width: 14),
              Expanded(child: Text(text, style: context.text.body)),
              Icon(Icons.chevron_right, color: context.colors.mutedText),
            ],
          ),
        ),
      ),
    );
  }
}
