import 'package:flutter/material.dart';
import 'package:lead_tracker/core/extension/context.dart';
import 'package:lead_tracker/src/shared/components/app_section.dart';

/// Step title with "Step N of 3", then a card naming the chosen file.
/// Used by the Match columns and Review steps.
class ImportFileCard extends StatelessWidget {
  const ImportFileCard({
    required this.title,
    required this.step,
    required this.fileName,
    required this.details,
    super.key,
  });

  final String title;
  final int step;
  final String fileName;
  final String details;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final dot = fileName.lastIndexOf('.');
    final format = dot < 0 ? null : fileName.substring(dot + 1).toUpperCase();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(title, style: context.text.title),
              ),
            ),
            AppTag('Step $step of 3', color: colors.mutedText),
          ],
        ),
        const SizedBox(height: 12),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: colors.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.description_outlined,
                    color: colors.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        fileName,
                        style: context.text.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(details, style: context.text.caption),
                    ],
                  ),
                ),
                if (format != null) ...[
                  const SizedBox(width: 8),
                  AppTag(
                    format,
                    color: colors.mutedText,
                    icon: Icons.table_chart_outlined,
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Pinned bottom area with the step's main button and an optional note.
class ImportBottomBar extends StatelessWidget {
  const ImportBottomBar({required this.child, this.hint, super.key});

  final Widget child;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.colors.surface,
        border: Border(top: BorderSide(color: context.colors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              child,
              if (hint != null) ...[
                const SizedBox(height: 8),
                Text(
                  hint!,
                  style: context.text.caption,
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Big rounded primary button used at the end of each step.
ButtonStyle importPrimaryButtonStyle() => FilledButton.styleFrom(
  minimumSize: const Size.fromHeight(52),
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
);
