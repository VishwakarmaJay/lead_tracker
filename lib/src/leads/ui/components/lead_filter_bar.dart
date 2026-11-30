import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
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
                leading: (context, s) => _Dot(color: s.color(context)),
                counts: leadStatusCountsProvider,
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
                leading: (context, t) =>
                    Icon(t.icon, size: 18, color: t.color(context)),
                counts: leadTemperatureCountsProvider,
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

/// Bottom sheet: "Any" plus each option with a leading mark and how many
/// leads it would show. Tapping selects; **Apply filter** confirms.
Future<_Choice<T>?> _pick<T extends Object>(
  BuildContext context, {
  required String title,
  required List<T> options,
  required T? current,
  required String Function(T) label,
  required Widget Function(BuildContext, T) leading,
  required ProviderListenable<AsyncValue<Map<T, int>>> counts,
}) {
  return showModalBottomSheet<_Choice<T>>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) => _FilterSheet<T>(
      title: title,
      options: options,
      current: current,
      label: label,
      leading: leading,
      counts: counts,
    ),
  );
}

class _FilterSheet<T extends Object> extends ConsumerStatefulWidget {
  const _FilterSheet({
    required this.title,
    required this.options,
    required this.current,
    required this.label,
    required this.leading,
    required this.counts,
  });

  final String title;
  final List<T> options;
  final T? current;
  final String Function(T) label;
  final Widget Function(BuildContext, T) leading;
  final ProviderListenable<AsyncValue<Map<T, int>>> counts;

  @override
  ConsumerState<_FilterSheet<T>> createState() => _FilterSheetState<T>();
}

class _FilterSheetState<T extends Object>
    extends ConsumerState<_FilterSheet<T>> {
  late T? _selected = widget.current;

  @override
  Widget build(BuildContext context) {
    // Counts are a hint: while loading or on error the rows just omit them.
    final counts = ref.watch(widget.counts).value;
    final total = counts?.values.fold(0, (sum, n) => sum + n);

    Widget row({
      required Widget mark,
      required String text,
      required T? value,
      int? count,
    }) {
      final selected = value == _selected;
      final colors = context.colors;
      return Semantics(
        selected: selected,
        inMutuallyExclusiveGroup: true,
        child: ListTile(
          tileColor: selected ? colors.primary.withValues(alpha: 0.06) : null,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16),
          leading: SizedBox(width: 24, child: Center(child: mark)),
          minLeadingWidth: 24,
          title: Text(
            text,
            style: context.text.body.copyWith(
              color: selected ? colors.primary : colors.text,
              fontWeight: selected ? FontWeight.w600 : null,
            ),
          ),
          trailing: selected
              ? Icon(Icons.check, color: colors.primary)
              : count == null
              ? null
              : Text(
                  '$count',
                  style: context.text.caption.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
          onTap: () => setState(() => _selected = value),
        ),
      );
    }

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 8, 8),
              child: Row(
                children: [
                  Icon(Icons.filter_list, color: context.colors.mutedText),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(widget.title, style: context.text.subtitle),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  row(
                    mark: _Dot(color: context.colors.primary),
                    text: 'Any',
                    value: null,
                    count: total,
                  ),
                  for (final option in widget.options)
                    row(
                      mark: widget.leading(context, option),
                      text: widget.label(option),
                      value: option,
                      count: counts == null ? null : counts[option] ?? 0,
                    ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              decoration: BoxDecoration(
                color: context.colors.primary.withValues(alpha: 0.04),
                border: Border(top: BorderSide(color: context.colors.border)),
              ),
              child: Row(
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  const Spacer(),
                  FilledButton(
                    onPressed: () =>
                        Navigator.of(context).pop(_Choice<T>(_selected)),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(140, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text('Apply filter'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Small colour dot used as a status mark.
class _Dot extends StatelessWidget {
  const _Dot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 10,
    height: 10,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}
