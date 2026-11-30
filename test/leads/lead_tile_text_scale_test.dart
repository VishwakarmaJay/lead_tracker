import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lead_tracker/src/leads/data/models/lead.dart';
import 'package:lead_tracker/src/leads/ui/components/lead_tile.dart';
import 'package:lead_tracker/src/theme/app_theme.dart';

void main() {
  testWidgets('lead row: no overflow at twice the text size; temperature is '
      'announced', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final lead = Lead(
      id: 1,
      name: 'Asha Rao with a rather long business name',
      phone: '+91 98765 43210',
      company: 'Pixel Works Design Studio Private Limited',
      status: LeadStatus.proposalSent,
      temperature: LeadTemperature.hot,
      createdAt: DateTime.utc(2026),
      updatedAt: DateTime.utc(2026),
    );

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: buildAppTheme(Brightness.light),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: Scaffold(
            body: ListView(children: [LeadTile(lead: lead)]),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    // The row merges its parts into one spoken label.
    expect(find.bySemanticsLabel(RegExp('Hot lead')), findsOneWidget);
  });
}
