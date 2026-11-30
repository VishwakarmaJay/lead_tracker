import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lead_tracker/src/calls/data/models/call_log.dart';
import 'package:lead_tracker/src/dashboard/data/dashboard_repository.dart';
import 'package:lead_tracker/src/dashboard/providers/dashboard_provider.dart';
import 'package:lead_tracker/src/dashboard/ui/dashboard_page.dart';
import 'package:lead_tracker/src/follow_ups/data/models/follow_up.dart';
import 'package:lead_tracker/src/leads/data/models/lead.dart';
import 'package:lead_tracker/src/recordings/providers/shared_inbox_provider.dart';
import 'package:lead_tracker/src/settings/data/models/app_settings.dart';
import 'package:lead_tracker/src/settings/providers/settings_provider.dart';
import 'package:lead_tracker/src/theme/app_theme.dart';

final _now = DateTime.now();

DashboardSummary _summary({int leads = 12}) => DashboardSummary(
  totalLeads: leads,
  hotLeads: 3,
  callsToday: 4,
  followUpsDue: 2,
  leadsByStatus: const {LeadStatus.newLead: 7, LeadStatus.proposalSent: 5},
  latestCalls: [
    CallLogWithLead(
      leadName: 'Asha Rao',
      call: CallLog(
        id: 1,
        leadId: 1,
        source: CallSource.manual,
        callType: CallType.outgoing,
        durationSeconds: 300,
        disposition: CallDisposition.interested,
        summary: 'Wants a quote for the full website redesign by Friday',
        calledAt: _now,
        createdAt: _now,
        updatedAt: _now,
      ),
    ),
  ],
  nextFollowUps: [
    FollowUpWithLead(
      leadName: 'Bharat Shah',
      followUp: FollowUp(
        id: 1,
        leadId: 2,
        title: 'Send the proposal and pricing sheet',
        dueAt: _now.add(const Duration(hours: 3)),
        status: FollowUpStatus.pending,
        createdAt: _now,
        updatedAt: _now,
      ),
    ),
  ],
);

Widget _app(DashboardSummary summary, {double textScale = 1}) {
  return ProviderScope(
    overrides: [
      dashboardProvider.overrideWith((ref) async => summary),
      sharedInboxProvider.overrideWithBuild((ref, notifier) => const []),
      settingsProvider.overrideWithBuild(
        (ref, notifier) async => AppSettings(lastBackupAt: _now),
      ),
    ],
    child: MaterialApp(
      theme: buildAppTheme(Brightness.light),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: const DashboardPage(),
    ),
  );
}

void main() {
  testWidgets('shows the numbers, status breakdown, and lists', (tester) async {
    // A tall phone screen, so the lists further down are built.
    tester.view.physicalSize = const Size(1080, 3200);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(_summary()));
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel('12 Leads'), findsOneWidget);
    expect(find.bySemanticsLabel('3 Hot leads'), findsOneWidget);
    expect(find.bySemanticsLabel('4 Calls today'), findsOneWidget);
    expect(find.bySemanticsLabel('2 Follow-ups due'), findsOneWidget);
    expect(find.text('New · 7'), findsOneWidget);
    expect(find.text('Proposal sent · 5'), findsOneWidget);
    expect(find.text('Send the proposal and pricing sheet'), findsOneWidget);
    expect(find.textContaining('Asha Rao'), findsOneWidget);
  });

  testWidgets('no layout overflow at twice the text size', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(_summary(), textScale: 2));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.drag(find.byType(ListView), const Offset(0, -1500));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('first run shows a welcome with Add and Import', (tester) async {
    await tester.pumpWidget(_app(_summary(leads: 0)));
    await tester.pumpAndSettle();
    expect(find.text('Welcome to Lead Tracker'), findsOneWidget);
    expect(find.text('Add lead'), findsOneWidget);
    expect(find.text('Import'), findsOneWidget);
  });
}
