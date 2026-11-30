/// How far [dueAt] is from [now]: "in 45 min", "in 3 h", "in 2 days",
/// or "3 h ago" when past.
String describeDueIn(DateTime dueAt, DateTime now) {
  final diff = dueAt.difference(now);
  final past = diff.isNegative;
  final abs = diff.abs();
  final String amount;
  if (abs.inMinutes < 60) {
    amount = '${abs.inMinutes < 1 ? 1 : abs.inMinutes} min';
  } else if (abs.inHours < 48) {
    amount = '${abs.inHours} h';
  } else {
    amount = '${abs.inDays} days';
  }
  return past ? '$amount ago' : 'in $amount';
}

/// Quick choices for when to follow up. All land at 10:00 local time.
/// Public: used by the follow-up sheet and the Log call sheet.
enum QuickFollowUp {
  tomorrow('Tomorrow', 1),
  inThreeDays('In 3 days', 3),
  nextWeek('Next week', 7);

  const QuickFollowUp(this.label, this.days);

  final String label;
  final int days;

  DateTime from(DateTime now) {
    final local = now.toLocal();
    return DateTime(local.year, local.month, local.day + days, 10);
  }
}
