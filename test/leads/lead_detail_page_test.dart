import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lead_tracker/core/instances/phone_launcher.dart';
import 'package:lead_tracker/src/calls/data/models/call_log.dart';
import 'package:lead_tracker/src/follow_ups/providers/follow_up_providers.dart';
import 'package:lead_tracker/src/leads/data/models/lead.dart';
import 'package:lead_tracker/src/leads/providers/lead_detail_provider.dart';
import 'package:lead_tracker/src/leads/providers/lead_timeline_provider.dart';
import 'package:lead_tracker/src/leads/ui/lead_detail_page.dart';
import 'package:lead_tracker/src/theme/app_theme.dart';

import '../helpers/fake_launcher.dart';

final _now = DateTime.now();

final _lead = Lead(
  id: 1,
  name: 'Asha Rao',
  phone: '98765 43210',
  phoneNormalized: '+919876543210',
  company: 'Pixel Works',
  email: 'asha@pixelworks.in',
  website: 'pixelworks.in',
  source: 'LinkedIn',
  notes: 'Needs a new website before Diwali',
  status: LeadStatus.proposalSent,
  temperature: LeadTemperature.hot,
  createdAt: _now,
  updatedAt: _now,
);

CallLog _call(int id, CallDisposition disposition, {String? summary}) =>
    CallLog(
      id: id,
      leadId: 1,
      source: CallSource.manual,
      callType: CallType.outgoing,
      durationSeconds: 312,
      disposition: disposition,
      summary: summary,
      calledAt: _now.subtract(Duration(hours: id)),
      createdAt: _now,
      updatedAt: _now,
    );

Widget _app(FakeOpener opener, {double textScale = 1}) {
  return ProviderScope(
    overrides: [
      leadDetailProvider(1).overrideWithBuild((ref, notifier) async => _lead),
      leadTimelineProvider(1).overrideWithBuild(
        (ref, notifier) async => [
          TimelineCall(
            _call(1, CallDisposition.interested, summary: 'Wants a quote'),
          ),
          TimelineCall(_call(2, CallDisposition.noAnswer)),
        ],
      ),
      leadFollowUpsProvider(1).overrideWithBuild((ref, notifier) async => []),
      phoneLauncherProvider.overrideWithValue(opener.launcher),
    ],
    child: MaterialApp(
      theme: buildAppTheme(Brightness.light),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: const LeadDetailPage(leadId: 1),
    ),
  );
}

void main() {
  testWidgets('header, controls, contact actions and activity', (tester) async {
    tester.view.physicalSize = const Size(1080, 3600);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final copied = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied.add((call.arguments as Map)['text'] as String);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    final opener = FakeOpener();

    await tester.pumpWidget(_app(opener));
    await tester.pumpAndSettle();

    expect(find.text('Asha Rao'), findsOneWidget);
    expect(find.text('Pixel Works'), findsOneWidget);
    expect(find.text('STATUS'), findsOneWidget);
    expect(find.text('Proposal sent'), findsOneWidget);
    expect(find.text('LEAD TEMPERATURE'), findsOneWidget);
    expect(
      tester.getSemantics(find.bySemanticsLabel('Hot temperature')),
      matchesSemantics(
        label: 'Hot temperature',
        isButton: true,
        hasSelectedState: true,
        isSelected: true,
        isInMutuallyExclusiveGroup: true,
        hasTapAction: true,
      ),
    );

    // Contact card actions.
    await tester.tap(find.byTooltip('Copy number'));
    await tester.pump();
    expect(copied, ['98765 43210']);
    await tester.tap(find.byTooltip('Write an email'));
    await tester.tap(find.byTooltip('Open website'));
    await tester.pump();
    expect(opener.opened.map((u) => u.toString()), [
      'mailto:asha@pixelworks.in',
      'https://pixelworks.in',
    ]);
    expect(find.text('NOTES'), findsOneWidget);

    // Activity: count, summary, and Redial only on the unanswered call.
    expect(find.text('2 events'), findsOneWidget);
    expect(find.text('Wants a quote'), findsOneWidget);
    expect(find.text('Redial'), findsOneWidget);
  });

  testWidgets('no overflow at twice the text size', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(FakeOpener(), textScale: 2));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
