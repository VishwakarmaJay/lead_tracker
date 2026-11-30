import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lead_tracker/core/extension/context.dart';
import 'package:lead_tracker/src/leads/data/models/lead.dart';
import 'package:lead_tracker/src/leads/providers/lead_list_provider.dart';
import 'package:lead_tracker/src/leads/ui/components/lead_labels.dart';

/// Status and temperature filters and the sort order, under the search field.
class LeadFilterBar extends ConsumerWidget {
  const LeadFilterBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(leadListFilterProvider);
    final notifier = ref.read(leadListFilterProvider.notifier);
    final hasFilter = filter.status != null || filter.temperature != null;
    final byRecent = filter.sort == LeadSort.recent;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Row(
        children: [
          _FilterButton(
            label: filter.status?.label ?? 'Status',
            semanticsLabel: 'Status filter: ${filter.status?.label ?? 'any'}',
            active: filter.status != null,
            onPressed: () async {
              final choice = await _pick<LeadStatus>(
                context,
                title: 'Filter by status',
                options: LeadStatus.values,
                current: filter.status,
                label: (s) => s.label,
              );
              if (choice != null) {
                notifier.setStatus(choice.value);
              }
            },
          ),
          const SizedBox(width: 8),
          _FilterButton(
            icon: filter.temperature?.icon,
            iconColor: filter.temperature?.color(context),
            label: filter.temperature?.label ?? 'Temperature',
            semanticsLabel:
                'Temperature filter: ${filter.temperature?.label ?? 'any'}',
            active: filter.temperature != null,
            onPressed: () async {
              final choice = await _pick<LeadTemperature>(
                context,
                title: 'Filter by temperature',
                options: LeadTemperature.values,
                current: filter.temperature,
                label: (t) => t.label,
              );
              if (choice != null) {
                notifier.setTemperature(choice.value);
              }
            },
          ),
          if (hasFilter) ...[
            const SizedBox(width: 4),
            TextButton(
              onPressed: notifier.clearFilters,
              child: const Text('Clear'),
            ),
          ],
          const SizedBox(width: 8),
          SizedBox(
            height: 24,
            child: VerticalDivider(width: 16, color: context.colors.border),
          ),
          Tooltip(
            message: byRecent
                ? 'Sorted by recently changed. Tap for A–Z.'
                : 'Sorted A–Z. Tap for recently changed.',
            child: TextButton.icon(
              style: TextButton.styleFrom(
                foregroundColor: context.colors.mutedText,
              ),
              onPressed: () =>
                  notifier.setSort(byRecent ? LeadSort.name : LeadSort.recent),
              icon: const Icon(Icons.swap_vert, size: 20),
              label: Text(byRecent ? 'Recent' : 'A–Z'),
            ),
          ),
        ],
      ),
    );
  }
}

/// Outlined button with a drop-down arrow; tinted when a filter is set.
class _FilterButton extends StatelessWidget {
  const _FilterButton({
    required this.label,
    required this.semanticsLabel,
    required this.active,
    required this.onPressed,
    this.icon,
    this.iconColor,
  });

  final String label;
  final String semanticsLabel;
  final bool active;
  final VoidCallback onPressed;
  final IconData? icon;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final foreground = active ? colors.primary : colors.text;
    return Semantics(
      button: true,
      label: semanticsLabel,
      excludeSemantics: true,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: foreground,
          backgroundColor: active
              ? colors.primary.withValues(alpha: 0.08)
              : colors.surface,
          side: BorderSide(
            color: active
                ? colors.primary.withValues(alpha: 0.5)
                : colors.border,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          padding: const EdgeInsets.only(left: 14, right: 8),
          textStyle: context.text.label,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 18, color: iconColor),
              const SizedBox(width: 6),
            ],
            Text(label),
            const SizedBox(width: 4),
            const Icon(Icons.arrow_drop_down, size: 22),
          ],
        ),
      ),
    );
  }
}

/// Wraps the picked option so "Any" (null) can be told apart from dismissing.
class _Choice<T> {
  const _Choice(this.value);

  final T? value;
}

Future<_Choice<T>?> _pick<T>(
  BuildContext context, {
  required String title,
  required List<T> options,
  required T? current,
  required String Function(T) label,
}) {
  return showModalBottomSheet<_Choice<T>>(
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text(title, style: context.text.subtitle),
          ),
          ListTile(
            title: const Text('Any'),
            trailing: current == null ? const Icon(Icons.check) : null,
            onTap: () => Navigator.of(context).pop(_Choice<T>(null)),
          ),
          for (final option in options)
            ListTile(
              title: Text(label(option)),
              trailing: option == current ? const Icon(Icons.check) : null,
              onTap: () => Navigator.of(context).pop(_Choice<T>(option)),
            ),
        ],
      ),
    ),
  );
}
