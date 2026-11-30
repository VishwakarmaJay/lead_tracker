import 'package:flutter/material.dart';
import 'package:lead_tracker/core/extension/context.dart';
import 'package:lead_tracker/core/utils/formatters.dart';
import 'package:lead_tracker/src/calls/data/models/call_log.dart';
import 'package:lead_tracker/src/calls/ui/components/call_labels.dart';
import 'package:lead_tracker/src/shared/components/app_section.dart';

/// One call in a list: type icon, outcome, time, duration, summary.
/// Public: the lead timeline and the dashboard use it too (calls/MODULE.md).
///
/// With [leadName] (Calls tab, dashboard): "Name • outcome tag" with a chevron
/// and the summary as plain text. Without it (a lead's own timeline): the
/// outcome is the title and the summary sits in a tinted bubble.
class CallLogTile extends StatelessWidget {
  const CallLogTile({
    required this.call,
    this.leadName,
    this.onTap,
    this.trailing,
    super.key,
  });

  final CallLog call;
  final String? leadName;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final details = [
      formatDateTime(call.calledAt),
      if (call.durationSeconds > 0) formatCallDuration(call.durationSeconds),
    ].join(' · ');
    final summary = call.summary;
    final unanswered = call.unanswered;
    final typeColor = call.callType.color(context);

    final title = leadName == null
        ? Text(call.outcomeLabel, style: context.text.label)
        // Wraps the tag under the name with large text sizes.
        : Wrap(
            spacing: 6,
            runSpacing: 2,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                leadName!,
                style: context.text.label.copyWith(fontSize: 15),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              ExcludeSemantics(child: Text('•', style: context.text.caption)),
              AppTag(call.outcomeLabel, color: call.outcomeColor(context)),
            ],
          );

    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.fromLTRB(16, 6, 12, 6),
      leading: CircleAvatar(
        radius: 22,
        backgroundColor: unanswered
            ? colors.danger.withValues(alpha: 0.1)
            : colors.mutedText.withValues(alpha: 0.08),
        child: Icon(
          unanswered ? Icons.phone_missed_outlined : call.callType.icon,
          color: unanswered ? colors.danger : typeColor,
          size: 20,
          semanticLabel: call.callType.label,
        ),
      ),
      title: title,
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              details,
              style: context.text.caption.copyWith(
                color: unanswered ? colors.danger : null,
              ),
            ),
            if (summary != null) ...[
              SizedBox(height: leadName == null ? 6 : 4),
              if (leadName == null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: colors.primary.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    summary,
                    style: context.text.body,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                )
              else
                Text(
                  summary,
                  style: context.text.body.copyWith(color: colors.text),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
            ],
          ],
        ),
      ),
      trailing:
          trailing ??
          (onTap != null && leadName != null
              ? Icon(Icons.chevron_right, color: colors.mutedText)
              : null),
      isThreeLine: summary != null,
    );
  }
}
