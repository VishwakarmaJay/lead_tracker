import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lead_tracker/src/calls/data/models/call_log.dart';
import 'package:lead_tracker/src/calls/providers/recent_calls_provider.dart';
import 'package:lead_tracker/src/calls/ui/calls_page.dart';
import 'package:lead_tracker/src/leads/ui/components/lead_picker_sheet.dart';
import 'package:lead_tracker/src/theme/app_theme.dart';

final _now = DateTime.now();

CallLogWithLead _call(
  int id,
  String lead,
  DateTime at, {
  CallType type = CallType.outgoing,
  CallDisposition? disposition,
  String? summary,
}) => CallLogWithLead(
  leadName: lead,
  call: CallLog(
    id: id,
    leadId: id,
    source: CallSource.manual,
    callType: type,
    durationSeconds: 125,
    disposition: disposition,
    summary: summary,
    calledAt: at,
    createdAt: _now,
    updatedAt: _now,
  ),
);

final _today = DateTime(_now.year, _now.month, _now.day, 0, 30);

final _calls = [
  _call(
    1,
    'Asha Rao',
    _today,
    disposition: CallDisposition.interested,
    summary: 'Wants a quote',
  ),
  _call(2, 'Dev Mehta', _today, type: CallType.missed),
  _call(
    3,
    'Chitra Menon',
    _today.subtract(const Duration(days: 1)),
    disposition: CallDisposition.connected,
  ),
];

Widget _app({double textScale = 1}) {
  return ProviderScope(
    overrides: [recentCallsProvider.overrideWith((ref) async => _calls)],
    child: MaterialApp(
      theme: buildAppTheme(Brightness.light),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: const CallsPage(),
    ),
  );
}

void main() {
  testWidgets('calls grouped by day with outcome tags', (tester) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(find.text('LEAD TRACKER'), findsOneWidget);
    expect(find.text('TODAY'), findsOneWidget);
    expect(find.text('2 calls'), findsOneWidget);
    expect(find.text('YESTERDAY'), findsOneWidget);
    expect(find.text('1 call'), findsOneWidget);
    expect(find.text('Interested'), findsOneWidget);
    expect(find.text('Missed'), findsOneWidget);
    expect(find.text('Connected'), findsOneWidget);
    expect(find.text('Wants a quote'), findsOneWidget);
  });

  testWidgets('no overflow at twice the text size', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(textScale: 2));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  test('highlightMatch tints the first case-insensitive match', () {
    const style = TextStyle();
    const color = Colors.indigo;
    final span = highlightMatch('Bharat Shah', 'SH', style, color);
    expect(span.children!.map((s) => (s as TextSpan).text), [
      'Bharat ',
      'Sh',
      'ah',
    ]);
    expect(highlightMatch('Asha', '', style, color).text, 'Asha');
    expect(highlightMatch('Asha', 'xyz', style, color).text, 'Asha');
  });
}
