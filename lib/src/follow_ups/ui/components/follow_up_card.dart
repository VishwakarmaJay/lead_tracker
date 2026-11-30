import 'package:flutter/material.dart';
import 'package:lead_tracker/core/extension/context.dart';
import 'package:lead_tracker/core/utils/formatters.dart';
import 'package:lead_tracker/src/follow_ups/data/models/follow_up.dart';
import 'package:lead_tracker/src/follow_ups/ui/components/follow_up_tile.dart';

/// A follow-up as a card on the Follow-ups tab: done button, title, lead and
/// time, note box, and Snooze / Call buttons. Overdue ones are marked red.
/// (Lead detail and the dashboard use the compact [FollowUpTile].)
class FollowUpCard extends StatelessWidget {
  const FollowUpCard({
    required this.item,
    required this.onTap,
    required this.onComplete,
    required this.onMenu,
    required this.onSnooze,
    required this.onCall,
    super.key,
  });

  final FollowUpWithLead item;
  final VoidCallback onTap;
  final VoidCallback onComplete;
  final ValueChanged<FollowUpMenuAction> onMenu;
  final VoidCallback onSnooze;
  final VoidCallback onCall;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final followUp = item.followUp;
    final pending = followUp.status == FollowUpStatus.pending;
    final overdue = followUp.isOverdueAt(DateTime.now());
    final when = switch (followUp.status) {
      FollowUpStatus.pending => formatDateTime(followUp.dueAt),
      FollowUpStatus.completed =>
        'Done ${formatDateTime(followUp.completedAt ?? followUp.updatedAt)}',
      FollowUpStatus.cancelled => 'Cancelled',
    };
    final note = followUp.note;
    final accent = overdue ? colors.danger : null;

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _DoneButton(
                    pending: pending,
                    overdue: overdue,
                    status: followUp.status,
                    onPressed: onComplete,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            followUp.title,
                            style: context.text.subtitle.copyWith(
                              decoration: pending
                                  ? null
                                  : TextDecoration.lineThrough,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: item.leadName,
                                  style: context.text.label.copyWith(
                                    color: accent,
                                  ),
                                ),
                                TextSpan(
                                  text: '  ·  ',
                                  style: context.text.caption,
                                ),
                                TextSpan(
                                  text: overdue ? 'Overdue · $when' : when,
                                  style: context.text.caption.copyWith(
                                    color: accent,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (pending)
                    PopupMenuButton<FollowUpMenuAction>(
                      tooltip: 'More',
                      onSelected: onMenu,
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                          value: FollowUpMenuAction.edit,
                          child: Text('Edit'),
                        ),
                        PopupMenuItem(
                          value: FollowUpMenuAction.openLead,
                          child: Text('Open lead'),
                        ),
                        PopupMenuItem(
                          value: FollowUpMenuAction.cancel,
                          child: Text('Cancel follow-up'),
                        ),
                      ],
                    ),
                ],
              ),
              if (note != null)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.fromLTRB(48, 10, 8, 0),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: colors.primary.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.notes, size: 18, color: colors.mutedText),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          note,
                          style: context.text.body,
                          maxLines: 4,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              if (pending)
                Padding(
                  padding: const EdgeInsets.fromLTRB(48, 10, 8, 0),
                  child: Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.tonalIcon(
                        style: _compact,
                        onPressed: onSnooze,
                        icon: const Icon(Icons.snooze, size: 18),
                        label: const Text('Snooze 1d'),
                      ),
                      FilledButton.icon(
                        style: _compact,
                        onPressed: onCall,
                        icon: const Icon(Icons.call, size: 18),
                        label: Text('Call ${_firstName(item.leadName)}'),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  static final _compact = FilledButton.styleFrom(
    visualDensity: VisualDensity.compact,
    padding: const EdgeInsets.symmetric(horizontal: 14),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
  );

  static String _firstName(String name) {
    final first = name.trim().split(RegExp(r'\s+')).first;
    return first.isEmpty ? '' : first;
  }
}

class _DoneButton extends StatelessWidget {
  const _DoneButton({
    required this.pending,
    required this.overdue,
    required this.status,
    required this.onPressed,
  });

  final bool pending;
  final bool overdue;
  final FollowUpStatus status;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    if (!pending) {
      return Padding(
        padding: const EdgeInsets.all(8),
        child: Icon(
          status == FollowUpStatus.completed
              ? Icons.check_circle
              : Icons.cancel_outlined,
          color: colors.mutedText,
          semanticLabel: status == FollowUpStatus.completed
              ? 'Done'
              : 'Cancelled',
        ),
      );
    }
    final tint = overdue ? colors.danger : colors.mutedText;
    return IconButton(
      tooltip: 'Mark done',
      onPressed: onPressed,
      style: IconButton.styleFrom(
        backgroundColor: tint.withValues(alpha: overdue ? 0.12 : 0.08),
      ),
      icon: Icon(
        Icons.check,
        size: 20,
        color: overdue ? colors.danger : colors.mutedText,
      ),
    );
  }
}
