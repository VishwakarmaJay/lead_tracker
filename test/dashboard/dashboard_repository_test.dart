import 'package:flutter_test/flutter_test.dart';
import 'package:lead_tracker/src/calls/data/call_log_repository.dart';
import 'package:lead_tracker/src/calls/data/models/call_log.dart';
import 'package:lead_tracker/src/dashboard/data/dashboard_repository.dart';
import 'package:lead_tracker/src/follow_ups/data/follow_up_repository.dart';
import 'package:lead_tracker/src/follow_ups/data/models/follow_up.dart';
import 'package:lead_tracker/src/leads/data/lead_repository.dart';
import 'package:lead_tracker/src/leads/data/models/lead.dart';

import '../helpers/test_database.dart';

void main() {
  test('counts come from the database', () async {
    final db = await openTestDatabase();
    // "Now" is mid-afternoon local time.
    final now = DateTime(2026, 11, 25, 15);
    final leads = LeadRepository(db);
    final calls = CallLogRepository(db);
    final followUps = FollowUpRepository(db);

    final hot = await leads.createLead(
      const LeadDraft(
        name: 'Hot one',
        phone: '1',
        temperature: LeadTemperature.hot,
        status: LeadStatus.contacted,
      ),
    );
    final plain = await leads.createLead(
      const LeadDraft(name: 'B', phone: '2'),
    );
    final gone = await leads.createLead(
      const LeadDraft(
        name: 'Deleted',
        phone: '3',
        temperature: LeadTemperature.hot,
      ),
    );
    await leads.deleteLead(gone);

    // Calls: two today, one yesterday.
    for (final at in [
      DateTime(2026, 11, 25, 9),
      DateTime(2026, 11, 25, 14),
      DateTime(2026, 11, 24, 18),
    ]) {
      await calls.createCallLog(CallLogDraft(leadId: hot, calledAt: at));
    }

    // Follow-ups: overdue, later today, tomorrow, done, and one on a deleted
    // lead. Due = overdue + later today = 2.
    Future<int> add(int lead, DateTime due) => followUps.createFollowUp(
      FollowUpDraft(leadId: lead, title: 'x', dueAt: due),
    );
    await add(hot, DateTime(2026, 11, 20, 10));
    await add(plain, DateTime(2026, 11, 25, 18));
    await add(plain, DateTime(2026, 11, 26, 10));
    final done = await add(plain, DateTime(2026, 11, 25, 11));
    await followUps.complete(done);
    await add(gone, DateTime(2026, 11, 25, 12));

    final summary = await DashboardRepository(db, now: () => now).load();

    expect(summary.totalLeads, 2);
    expect(summary.hotLeads, 1);
    expect(summary.callsToday, 2);
    expect(summary.followUpsDue, 2);
    expect(summary.leadsByStatus, {
      LeadStatus.newLead: 1,
      LeadStatus.contacted: 1,
    });
    expect(summary.latestCalls, hasLength(3));
    expect(
      summary.latestCalls.first.call.calledAt,
      DateTime(2026, 11, 25, 14).toUtc(),
    );
    expect(summary.nextFollowUps.map((f) => f.followUp.dueAt), [
      DateTime(2026, 11, 20, 10).toUtc(),
      DateTime(2026, 11, 25, 18).toUtc(),
      DateTime(2026, 11, 26, 10).toUtc(),
    ]);
  });

  test('lists are capped at five', () async {
    final db = await openTestDatabase();
    final lead = await LeadRepository(
      db,
    ).createLead(const LeadDraft(name: 'A', phone: '1'));
    for (var i = 0; i < 7; i++) {
      await CallLogRepository(db).createCallLog(
        CallLogDraft(leadId: lead, calledAt: DateTime.utc(2026, 11, 1 + i)),
      );
      await FollowUpRepository(db).createFollowUp(
        FollowUpDraft(
          leadId: lead,
          title: '$i',
          dueAt: DateTime.utc(2026, 12, 1 + i),
        ),
      );
    }
    final summary = await DashboardRepository(db).load();
    expect(summary.latestCalls, hasLength(5));
    expect(summary.nextFollowUps, hasLength(5));
  });
}
