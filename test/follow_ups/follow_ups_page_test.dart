import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lead_tracker/core/instances/phone_launcher.dart';
import 'package:lead_tracker/src/follow_ups/data/models/follow_up.dart';
import 'package:lead_tracker/src/follow_ups/providers/follow_up_providers.dart';
import 'package:lead_tracker/src/follow_ups/ui/components/follow_up_dates.dart';
import 'package:lead_tracker/src/follow_ups/ui/follow_ups_page.dart';
import 'package:lead_tracker/src/theme/app_theme.dart';

import '../helpers/fake_launcher.dart';
import '../helpers/fixtures.dart';
import '../helpers/test_container.dart';

final _now = DateTime.now();

FollowUpWithLead _item(
  int id,
  String title,
  DateTime dueAt, {
  String lead = 'Asha Rao',
  String? note,
}) => FollowUpWithLead(
  leadName: lead,
  followUp: FollowUp(
    id: id,
    leadId: id,
    title: title,
    dueAt: dueAt,
    note: note,
    status: FollowUpStatus.pending,
    createdAt: _now,
    updatedAt: _now,
  ),
);

DateTime _day(int offset, int hour) =>
    DateTime(_now.year, _now.month, _now.day + offset, hour);

final _overview = FollowUpOverview(
  groups: FollowUpGroups(
    overdue: [
      _item(
        1,
        'Send revised quote',
        _now.subtract(const Duration(days: 1)),
        note: 'Include the CMS breakdown',
      ),
    ],
    today: [_item(2, 'Call back after 6', _day(0, 23), lead: 'Bharat Shah')],
    upcoming: [
      _item(3, 'Share portfolio link', _day(1, 10), lead: 'Chitra Menon'),
      _item(4, 'Send proposal', _day(1, 15), lead: 'Dev Mehta'),
      _item(5, 'Check in', _day(5, 10), lead: 'Esha Kapoor'),
    ],
  ),
  done: const [],
);

Widget _app({double textScale = 1}) {
  return ProviderScope(
    overrides: [
      followUpListProvider.overrideWithBuild(
        (ref, notifier) async => _overview,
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
      home: const FollowUpsPage(),
    ),
  );
}

void main() {
  testWidgets('opens on Overdue; chips switch lists; upcoming by day', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(find.text('Follow-ups'), findsOneWidget);
    expect(find.bySemanticsLabel('Overdue, 1'), findsOneWidget);
    expect(find.bySemanticsLabel('Upcoming, 3'), findsOneWidget);
    expect(find.text('ATTENTION REQUIRED'), findsOneWidget);
    expect(find.text('Send revised quote'), findsOneWidget);
    expect(find.text('Include the CMS breakdown'), findsOneWidget);
    expect(find.text('Snooze 1d'), findsOneWidget);
    expect(find.text('Call Asha'), findsOneWidget);

    await tester.tap(find.text('Today'));
    await tester.pumpAndSettle();
    expect(find.text("TODAY'S SCHEDULE"), findsOneWidget);
    expect(find.text('Call back after 6'), findsOneWidget);

    await tester.ensureVisible(find.text('Upcoming'));
    await tester.tap(find.text('Upcoming'));
    await tester.pumpAndSettle();
    expect(find.text('TOMORROW'), findsOneWidget);
    expect(find.text('2 tasks'), findsOneWidget);
    expect(find.text('Share portfolio link'), findsOneWidget);
    expect(find.text('Check in'), findsOneWidget);
  });

  testWidgets('no overflow at twice the text size', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(textScale: 2));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  test('describeDueIn', () {
    final now = DateTime(2026, 11, 24, 10);
    expect(describeDueIn(DateTime(2026, 11, 24, 10, 45), now), 'in 45 min');
    expect(describeDueIn(DateTime(2026, 11, 25, 10), now), 'in 24 h');
    expect(describeDueIn(DateTime(2026, 11, 28, 10), now), 'in 4 days');
    expect(describeDueIn(DateTime(2026, 11, 24, 7), now), '3 h ago');
  });

  test('Call on a follow-up opens the dialer for its lead', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final opener = FakeOpener();
    final (container, db) = await createTestContainer(
      overrides: [phoneLauncherProvider.overrideWithValue(opener.launcher)],
    );
    final leadId = await insertLead(db);
    container.listen(followUpListProvider, (_, _) {});
    final list = container.read(followUpListProvider.notifier);

    expect(await list.callLead(leadId), isTrue);
    expect(opener.opened.single.toString(), 'tel:+919876543210');
    expect(await list.callLead(9999), isFalse);
  });
}
