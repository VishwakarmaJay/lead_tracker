import 'package:flutter_test/flutter_test.dart';
import 'package:lead_tracker/src/follow_ups/data/models/follow_up.dart';
import 'package:lead_tracker/src/follow_ups/ui/components/follow_up_dates.dart';
import 'package:lead_tracker/src/follow_ups/ui/components/follow_up_tile.dart';

FollowUpWithLead _item(int id, DateTime due) => FollowUpWithLead(
  leadName: 'Lead $id',
  followUp: FollowUp(
    id: id,
    leadId: 1,
    title: 'f$id',
    dueAt: due,
    status: FollowUpStatus.pending,
    createdAt: due,
    updatedAt: due,
  ),
);

void main() {
  test('splits pending follow-ups into overdue, today, upcoming', () {
    final now = DateTime(2026, 11, 25, 14);
    final groups = FollowUpGroups.from([
      _item(1, DateTime(2026, 11, 24, 10)),
      _item(2, DateTime(2026, 11, 25, 13, 59)),
      _item(3, DateTime(2026, 11, 25, 18)),
      _item(4, DateTime(2026, 11, 25, 23, 59)),
      _item(5, DateTime(2026, 11, 26)),
      _item(6, DateTime(2026, 12, 3, 10)),
    ], now);

    List<int> ids(List<FollowUpWithLead> items) =>
        items.map((i) => i.followUp.id).toList();
    expect(ids(groups.overdue), [1, 2]);
    expect(ids(groups.today), [3, 4]);
    expect(ids(groups.upcoming), [5, 6]);
    expect(groups.attentionCount, 4);
  });

  test('quick choices land at 10:00 local', () {
    final now = DateTime(2026, 11, 29, 21, 30);
    expect(QuickFollowUp.tomorrow.from(now), DateTime(2026, 11, 30, 10));
    expect(QuickFollowUp.inThreeDays.from(now), DateTime(2026, 12, 2, 10));
    expect(QuickFollowUp.nextWeek.from(now), DateTime(2026, 12, 6, 10));
  });

  test('snooze adds a day to the due time, or to now if already past', () {
    final now = DateTime(2026, 11, 25, 14);
    final future = _item(1, DateTime(2026, 11, 26, 10)).followUp;
    final overdue = _item(2, DateTime(2026, 11, 20, 10)).followUp;
    expect(snoozedDueAt(future, now), DateTime(2026, 11, 27, 10));
    expect(snoozedDueAt(overdue, now), DateTime(2026, 11, 26, 14));
  });
}
