import 'package:flutter_test/flutter_test.dart';
import 'package:lead_tracker/core/utils/group_by_day.dart';

void main() {
  final now = DateTime(2026, 11, 24, 18);

  test('groups consecutive items by local day, keeping order', () {
    final times = [
      DateTime(2026, 11, 24, 15),
      DateTime(2026, 11, 24, 9),
      DateTime(2026, 11, 23, 22),
      DateTime(2026, 11, 20, 8),
    ];
    final groups = groupByDay(times, (t) => t, now: now);
    expect(groups.map((g) => g.label), ['Today', 'Yesterday', '20 Nov 2026']);
    expect(groups.map((g) => g.items.length), [2, 1, 1]);
    expect(groups.first.items, [times[0], times[1]]);
  });

  test('empty in, empty out', () {
    expect(groupByDay(<DateTime>[], (t) => t), isEmpty);
  });
}
