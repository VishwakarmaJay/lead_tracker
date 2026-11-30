import 'package:lead_tracker/core/utils/formatters.dart';

/// One local day's items, labelled "Today" / "Yesterday" / "Tomorrow" /
/// "24 Nov 2026".
typedef DayGroup<T> = ({String label, List<T> items});

/// Splits [items] into consecutive groups by local day of [dateOf], keeping
/// their order (so sort them first, newest or oldest first).
List<DayGroup<T>> groupByDay<T>(
  Iterable<T> items,
  DateTime Function(T) dateOf, {
  DateTime? now,
}) {
  final groups = <DayGroup<T>>[];
  DateTime? currentDay;
  for (final item in items) {
    final local = dateOf(item).toLocal();
    final day = DateTime(local.year, local.month, local.day);
    if (day != currentDay) {
      currentDay = day;
      groups.add((label: formatDay(local, now: now), items: <T>[]));
    }
    groups.last.items.add(item);
  }
  return groups;
}
