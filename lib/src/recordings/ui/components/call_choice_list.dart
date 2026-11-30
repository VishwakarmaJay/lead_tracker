import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lead_tracker/core/extension/context.dart';
import 'package:lead_tracker/core/utils/formatters.dart';
import 'package:lead_tracker/src/calls/providers/lead_calls_provider.dart';
import 'package:lead_tracker/src/calls/ui/components/call_labels.dart';
import 'package:lead_tracker/src/shared/components/app_section.dart';

/// "Don't link" plus the lead's most recent calls, as radio rows in one
/// card; one can be chosen.
class CallChoiceList extends ConsumerWidget {
  const CallChoiceList({
    required this.leadId,
    required this.selectedCallId,
    required this.onChanged,
    this.limit = 5,
    super.key,
  });

  final int leadId;
  final int? selectedCallId;
  final ValueChanged<int?> onChanged;
  final int limit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final calls = ref.watch(leadCallsProvider(leadId)).value ?? const [];
    final colors = context.colors;
    final rows = <Widget>[
      _Option(
        selected: selectedCallId == null,
        title: "Don't link to a call",
        subtitle: 'Keep it as a recording on the lead only',
        onTap: () => onChanged(null),
      ),
      for (final call in calls.take(limit))
        _Option(
          selected: selectedCallId == call.id,
          title: formatDateTime(call.calledAt),
          tag: AppTag(call.outcomeLabel, color: call.outcomeColor(context)),
          summary: call.summary,
          subtitle: [
            if (call.durationSeconds > 0)
              formatCallDuration(call.durationSeconds),
            call.callType.label,
          ].join(' · '),
          onTap: () => onChanged(call.id),
        ),
    ];

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (final (i, row) in rows.indexed) ...[
            if (i > 0) Divider(height: 1, color: colors.border),
            row,
          ],
          if (calls.isEmpty) ...[
            Divider(height: 1, color: colors.border),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'No calls logged for this lead yet.',
                style: context.text.caption,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.selected,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.summary,
    this.tag,
  });

  final bool selected;
  final String title;
  final String? subtitle;
  final String? summary;
  final Widget? tag;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: Material(
        color: selected
            ? colors.primary.withValues(alpha: 0.05)
            : Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 16, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                  color: selected ? colors.primary : colors.mutedText,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(title, style: context.text.label),
                          ),
                          ?tag,
                        ],
                      ),
                      if (summary != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          summary!,
                          style: context.text.body,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                      if (subtitle != null && subtitle!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(subtitle!, style: context.text.caption),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
