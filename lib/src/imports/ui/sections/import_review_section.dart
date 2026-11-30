import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lead_tracker/core/extension/context.dart';
import 'package:lead_tracker/src/imports/data/import_preview.dart';
import 'package:lead_tracker/src/imports/providers/import_flow_provider.dart';
import 'package:lead_tracker/src/imports/ui/components/import_file_card.dart';
import 'package:lead_tracker/src/shared/components/app_section.dart';

/// Which rows the review list shows.
enum _RowFilter { all, valid, attention, skipped }

/// Step 3: counts, include options, and every row's outcome. Nothing is
/// saved until "Import".
class ImportReviewSection extends ConsumerStatefulWidget {
  const ImportReviewSection({required this.step, super.key});

  final ImportReview step;

  @override
  ConsumerState<ImportReviewSection> createState() =>
      _ImportReviewSectionState();
}

class _ImportReviewSectionState extends ConsumerState<ImportReviewSection> {
  _RowFilter _filter = _RowFilter.all;

  static bool _matches(_RowFilter filter, RowOutcome outcome) =>
      switch (filter) {
        _RowFilter.all => true,
        _RowFilter.valid => outcome == RowOutcome.ready,
        _RowFilter.attention =>
          outcome == RowOutcome.unrecognisedPhone ||
              outcome == RowOutcome.existingDuplicate,
        _RowFilter.skipped =>
          outcome == RowOutcome.fileDuplicate || outcome == RowOutcome.invalid,
      };

  @override
  Widget build(BuildContext context) {
    final flow = ref.read(importFlowProvider.notifier);
    final step = widget.step;
    final preview = step.preview;
    final options = step.options;
    final count = step.importCount;
    final colors = context.colors;
    final candidates = preview.candidates;

    final ready = preview.count(RowOutcome.ready);
    final unrecognised = preview.count(RowOutcome.unrecognisedPhone);
    final existing = preview.count(RowOutcome.existingDuplicate);
    final repeated = preview.count(RowOutcome.fileDuplicate);
    final invalid = preview.count(RowOutcome.invalid);
    final shown = [
      for (final c in candidates)
        if (_matches(_filter, c.outcome)) c,
    ];
    final mapping = step.mappingStep;

    return Column(
      children: [
        Expanded(
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                sliver: SliverList.list(
                  children: [
                    ImportFileCard(
                      title: 'Review rows',
                      step: 3,
                      fileName: mapping.fileName,
                      details:
                          '${candidates.length} '
                          '${candidates.length == 1 ? 'row' : 'rows'} checked',
                    ),
                    const SizedBox(height: 12),
                    _CountCard(
                      icon: Icons.check_circle_outline,
                      color: colors.success,
                      label: 'Ready to import',
                      detail: 'Name and phone look right',
                      count: ready,
                    ),
                    if (unrecognised > 0)
                      _CountCard(
                        icon: Icons.help_outline,
                        color: colors.warning,
                        label: "Number can't be recognised",
                        count: unrecognised,
                        toggleLabel:
                            "Import these too (they won't be "
                            'matched to calls automatically)',
                        toggled: options.includeUnrecognisedPhones,
                        onToggle: (value) => flow.setOptions(
                          options.copyWith(includeUnrecognisedPhones: value),
                        ),
                      ),
                    if (existing > 0)
                      _CountCard(
                        icon: Icons.people_outline,
                        color: colors.warning,
                        label: 'Number already saved',
                        count: existing,
                        toggleLabel:
                            'Import as new leads anyway (saved '
                            'leads are never changed)',
                        toggled: options.includeExistingDuplicates,
                        onToggle: (value) => flow.setOptions(
                          options.copyWith(includeExistingDuplicates: value),
                        ),
                      ),
                    if (repeated > 0)
                      _CountCard(
                        icon: Icons.content_copy,
                        color: colors.mutedText,
                        label: 'Repeated in this file (skipped)',
                        detail: 'Same number as an earlier row',
                        count: repeated,
                      ),
                    if (invalid > 0)
                      _CountCard(
                        icon: Icons.highlight_off,
                        color: colors.danger,
                        label: 'Missing name or phone (skipped)',
                        detail: 'Fill them in the file and import again',
                        count: invalid,
                      ),
                    if (preview.emptyRows > 0)
                      _CountCard(
                        icon: Icons.remove,
                        color: colors.mutedText,
                        label: 'Blank rows (skipped)',
                        count: preview.emptyRows,
                      ),
                    const SizedBox(height: 16),
                    Semantics(
                      header: true,
                      child: Text(
                        'Rows (${candidates.length})',
                        style: context.text.subtitle,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final (label, filter, n) in [
                            ('All', _RowFilter.all, candidates.length),
                            ('Valid', _RowFilter.valid, ready),
                            (
                              'Needs a look',
                              _RowFilter.attention,
                              unrecognised + existing,
                            ),
                            ('Skipped', _RowFilter.skipped, repeated + invalid),
                          ]) ...[
                            ChoiceChip(
                              showCheckmark: false,
                              label: Text('$label $n'),
                              selected: _filter == filter,
                              onSelected: (_) =>
                                  setState(() => _filter = filter),
                            ),
                            const SizedBox(width: 8),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
              if (shown.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'No rows in this group.',
                      style: context.text.bodyMuted,
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: DecoratedSliver(
                    decoration: BoxDecoration(
                      color: colors.card,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: colors.border),
                    ),
                    sliver: SliverPadding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      sliver: SliverList.separated(
                        itemCount: shown.length,
                        separatorBuilder: (_, _) => Divider(
                          height: 1,
                          indent: 16,
                          endIndent: 16,
                          color: colors.border,
                        ),
                        itemBuilder: (context, index) {
                          final candidate = shown[index];
                          return _RowTile(
                            key: ValueKey(candidate.rowNumber),
                            candidate: candidate,
                            included: preview.isIncluded(candidate, options),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              const SliverToBoxAdapter(child: SizedBox(height: 16)),
            ],
          ),
        ),
        ImportBottomBar(
          hint: count == 0
              ? null
              : '$count new ${count == 1 ? 'lead' : 'leads'} will be saved '
                    'on this phone.',
          child: Row(
            children: [
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: flow.backToMapping,
                child: const Text('Re-match'),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  style: importPrimaryButtonStyle(),
                  onPressed: count == 0 ? null : flow.confirmImport,
                  child: Text(
                    count == 0
                        ? 'Nothing to import'
                        : 'Import $count ${count == 1 ? 'lead' : 'leads'}',
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CountCard extends StatelessWidget {
  const _CountCard({
    required this.icon,
    required this.color,
    required this.label,
    required this.count,
    this.detail,
    this.toggleLabel,
    this.toggled = false,
    this.onToggle,
  });

  final IconData icon;
  final Color color;
  final String label;
  final int count;
  final String? detail;
  final String? toggleLabel;
  final bool toggled;
  final ValueChanged<bool>? onToggle;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: color.withValues(alpha: 0.1),
                  child: Icon(icon, color: color, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, style: context.text.label),
                      if (detail != null)
                        Text(detail!, style: context.text.caption),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  constraints: const BoxConstraints(minWidth: 32),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '$count',
                    textAlign: TextAlign.center,
                    style: context.text.subtitle.copyWith(color: color),
                  ),
                ),
              ],
            ),
            if (toggleLabel != null && onToggle != null)
              SwitchListTile(
                contentPadding: const EdgeInsets.only(left: 48),
                dense: true,
                value: toggled,
                onChanged: onToggle,
                title: Text(toggleLabel!, style: context.text.caption),
              ),
          ],
        ),
      ),
    );
  }
}

class _RowTile extends StatelessWidget {
  const _RowTile({required this.candidate, required this.included, super.key});

  final ImportCandidate candidate;
  final bool included;

  @override
  Widget build(BuildContext context) {
    final draft = candidate.draft;
    final colors = context.colors;
    final outcome = candidate.outcome;
    final (icon, color) = switch (outcome) {
      RowOutcome.ready => (Icons.check_circle_outline, colors.success),
      RowOutcome.unrecognisedPhone => (Icons.help_outline, colors.warning),
      RowOutcome.existingDuplicate => (Icons.people_outline, colors.warning),
      RowOutcome.fileDuplicate => (Icons.content_copy, colors.mutedText),
      RowOutcome.invalid => (Icons.highlight_off, colors.danger),
    };
    final alwaysSkipped =
        outcome == RowOutcome.fileDuplicate || outcome == RowOutcome.invalid;
    final notes = [
      if (candidate.reason != null) candidate.reason!,
      if (candidate.warning != null) candidate.warning!,
    ];
    final (tag, tagColor) = included
        ? (
            'Import',
            outcome == RowOutcome.ready ? colors.success : colors.warning,
          )
        : (alwaysSkipped ? 'Skipped' : 'Skip', colors.mutedText);

    return Opacity(
      opacity: included ? 1 : 0.6,
      child: ListTile(
        dense: true,
        leading: Icon(icon, color: color),
        title: Text(
          draft.name.isEmpty ? '(no name)' : draft.name,
          style: context.text.label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          [
            'Row ${candidate.rowNumber}',
            if (draft.phone.isNotEmpty) draft.phone,
            if (draft.company != null) draft.company!,
            ...notes,
          ].join(' · '),
          style: context.text.caption.copyWith(
            color: outcome == RowOutcome.ready ? null : color,
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: AppTag(tag, color: tagColor),
      ),
    );
  }
}
