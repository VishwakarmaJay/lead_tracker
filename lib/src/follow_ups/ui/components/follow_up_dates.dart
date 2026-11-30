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
