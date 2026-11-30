import 'package:flutter/material.dart';
import 'package:lead_tracker/core/extension/context.dart';
import 'package:lead_tracker/core/utils/formatters.dart';
import 'package:lead_tracker/src/follow_ups/data/models/follow_up.dart';

/// Actions offered from a pending follow-up's menu.
enum FollowUpMenuAction { edit, snooze, cancel, openLead }

/// One follow-up row. Pending rows get a complete button and a menu.
/// Public: used by the Follow-ups tab and lead detail.
class FollowUpTile extends StatelessWidget {
  const FollowUpTile({
    required this.followUp,
    this.leadName,
    this.onComplete,
    this.onMenu,
    this.onTap,
    super.key,
  });

  final FollowUp followUp;

  /// Shown on the Follow-ups tab; omitted on the lead's own screen.
  final String? leadName;
  final VoidCallback? onComplete;
  final ValueChanged<FollowUpMenuAction>? onMenu;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final pending = followUp.status == FollowUpStatus.pending;
    final overdue = followUp.isOverdueAt(now);
    final when = switch (followUp.status) {
      FollowUpStatus.pending => formatDateTime(followUp.dueAt),
      FollowUpStatus.completed =>
        'Done ${formatDateTime(followUp.completedAt ?? followUp.updatedAt)}',
      FollowUpStatus.cancelled => 'Cancelled',
    };
    final details = [?leadName, when].join(' · ');
    final note = followUp.note;

    return ListTile(
      onTap: onTap,
      leading: pending
          ? IconButton(
              tooltip: 'Mark done',
              onPressed: onComplete,
              icon: Icon(
                Icons.radio_button_unchecked,
                color: overdue ? context.colors.danger : context.colors.primary,
              ),
            )
          : Icon(
              followUp.status == FollowUpStatus.completed
                  ? Icons.check_circle
                  : Icons.cancel_outlined,
              color: context.colors.mutedText,
            ),
      title: Text(
        followUp.title,
        style: context.text.label.copyWith(
          decoration: pending ? null : TextDecoration.lineThrough,
        ),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            overdue ? 'Overdue · $details' : details,
            style: context.text.caption.copyWith(
              color: overdue ? context.colors.danger : null,
            ),
          ),
          if (note != null) ...[
            const SizedBox(height: 2),
            Text(
              note,
              style: context.text.body,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
      isThreeLine: note != null,
      trailing: pending && onMenu != null
          ? PopupMenuButton<FollowUpMenuAction>(
              onSelected: onMenu,
              itemBuilder: (_) => [
                const PopupMenuItem(
                  value: FollowUpMenuAction.edit,
                  child: Text('Edit'),
                ),
                const PopupMenuItem(
                  value: FollowUpMenuAction.snooze,
                  child: Text('Snooze 1 day'),
                ),
                if (leadName != null)
                  const PopupMenuItem(
                    value: FollowUpMenuAction.openLead,
                    child: Text('Open lead'),
                  ),
                const PopupMenuItem(
                  value: FollowUpMenuAction.cancel,
                  child: Text('Cancel follow-up'),
                ),
              ],
            )
          : null,
    );
  }
}

/// When "Snooze 1 day" moves a follow-up to: one day after its due time, or
/// after now if that is already past.
DateTime snoozedDueAt(FollowUp followUp, DateTime now) {
  final base = followUp.dueAt.isAfter(now) ? followUp.dueAt : now;
  return base.add(const Duration(days: 1));
}
