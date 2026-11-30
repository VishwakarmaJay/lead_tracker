import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lead_tracker/src/leads/data/models/lead.dart';
import 'package:lead_tracker/src/leads/providers/lead_list_provider.dart';
import 'package:lead_tracker/src/leads/ui/components/lead_labels.dart';
import 'package:lead_tracker/src/leads/ui/leads_page.dart';
import 'package:lead_tracker/src/theme/app_theme.dart';

Lead _lead(int id, String name, LeadStatus status, LeadTemperature t) => Lead(
  id: id,
  name: name,
  phone: '98765 4321$id',
  phoneNormalized: '+91987654321$id',
  company: 'Company $id',
  status: status,
  temperature: t,
  createdAt: DateTime.utc(2026),
  updatedAt: DateTime.utc(2026),
);

final _leads = [
  _lead(1, 'Asha Rao', LeadStatus.proposalSent, LeadTemperature.hot),
  _lead(2, 'Chitra', LeadStatus.newLead, LeadTemperature.unrated),
];

Widget _app({double textScale = 1}) {
  return ProviderScope(
    overrides: [
      leadListProvider.overrideWith((ref) async => _leads),
      leadStatusCountsProvider.overrideWith(
        (ref) async => {LeadStatus.newLead: 14, LeadStatus.won: 3},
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
      home: const LeadsPage(),
    ),
  );
}

void main() {
  test('initials use the first and last words', () {
    expect(leadInitials('Asha Rao'), 'AR');
    expect(leadInitials('  gauri   s  joshi '), 'GJ');
    expect(leadInitials('Chitra'), 'C');
    expect(leadInitials('   '), '?');
  });

  testWidgets('header, count, filters, sort and rows', (tester) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(find.text('LEAD TRACKER'), findsOneWidget);
    expect(find.text('Leads'), findsOneWidget);
    expect(find.byTooltip('Import from Excel or CSV'), findsOneWidget);
    expect(find.text('2 LEADS'), findsOneWidget);
    expect(find.text('Status'), findsOneWidget);
    expect(find.text('Temperature'), findsOneWidget);
    expect(find.text('AR'), findsOneWidget);
    expect(find.text('C'), findsOneWidget);
    expect(find.text('Proposal sent'), findsOneWidget);

    expect(find.text('A–Z'), findsOneWidget);
    await tester.tap(find.text('A–Z'));
    await tester.pumpAndSettle();
    expect(find.text('Recent'), findsOneWidget);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(LeadsPage)),
    );
    expect(container.read(leadListFilterProvider).sort, LeadSort.recent);
  });

  testWidgets('status sheet shows counts; Apply sets the filter, Cancel '
      'does not', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(LeadsPage)),
    );

    await tester.tap(find.bySemanticsLabel('Status filter: any'));
    await tester.pumpAndSettle();
    expect(find.text('Filter by status'), findsOneWidget);
    expect(find.text('14'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('0'), findsNWidgets(4));

    // Cancel keeps the old filter.
    await tester.tap(find.text('Won'));
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(container.read(leadListFilterProvider).status, isNull);

    await tester.tap(find.bySemanticsLabel('Status filter: any'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Won'));
    await tester.pump();
    await tester.tap(find.text('Apply filter'));
    await tester.pumpAndSettle();
    expect(container.read(leadListFilterProvider).status, LeadStatus.won);
  });

  testWidgets('no overflow at twice the text size', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(textScale: 2));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('2 LEADS'), findsOneWidget);
  });
}
