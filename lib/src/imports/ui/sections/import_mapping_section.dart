import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lead_tracker/core/extension/context.dart';
import 'package:lead_tracker/src/imports/data/column_mapping.dart';
import 'package:lead_tracker/src/imports/data/spreadsheet.dart';
import 'package:lead_tracker/src/imports/providers/import_flow_provider.dart';
import 'package:lead_tracker/src/imports/ui/components/import_file_card.dart';
import 'package:lead_tracker/src/shared/components/app_section.dart';

/// Step 2: pick the sheet (XLSX) and which column fills each lead field.
class ImportMappingSection extends ConsumerWidget {
  const ImportMappingSection({required this.step, super.key});

  final ImportMapping step;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final flow = ref.read(importFlowProvider.notifier);
    final sheet = step.sheet;
    final sheets = step.workbook.sheets;
    final colors = context.colors;
    final rows = sheet.rows.length;

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: [
              ImportFileCard(
                title: 'Match columns',
                step: 2,
                fileName: step.fileName,
                details: '$rows ${rows == 1 ? 'row' : 'rows'} with data',
              ),
              if (sheets.length > 1) ...[
                const SizedBox(height: 16),
                const _FieldLabel(label: 'Sheet'),
                const SizedBox(height: 6),
                DropdownButtonFormField<int>(
                  initialValue: step.sheetIndex,
                  isExpanded: true,
                  items: [
                    for (var i = 0; i < sheets.length; i++)
                      DropdownMenuItem(
                        value: i,
                        child: Text(
                          '${sheets[i].name} (${sheets[i].rows.length} rows)',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (index) {
                    if (index != null) {
                      flow.selectSheet(index);
                    }
                  },
                ),
              ],
              const SizedBox(height: 16),
              if (sheet.isEmpty)
                _Tip(
                  icon: Icons.warning_amber_rounded,
                  color: colors.warning,
                  text:
                      'This sheet has no data rows. Choose another sheet or '
                      'file.',
                )
              else ...[
                _Tip(
                  icon: Icons.auto_fix_high_outlined,
                  color: colors.primary,
                  text:
                      'Match each field to a column in your file. We guessed '
                      'from the column names — check them before importing.',
                ),
                const SizedBox(height: 16),
                for (final field in LeadField.values)
                  _FieldMapping(
                    // Keyed by the column too: picking a column used by another field
                    // clears that field, and its dropdown must show it.
                    key: ValueKey(
                      '${step.sheetIndex}-${field.name}-${step.mapping[field]}',
                    ),
                    field: field,
                    sheet: sheet,
                    column: step.mapping[field],
                    onChanged: (column) => flow.setColumn(field, column),
                  ),
              ],
            ],
          ),
        ),
        ImportBottomBar(
          hint: step.mapping.isComplete
              ? 'Nothing is saved until you confirm on the next step.'
              : 'Choose the Name and Phone columns to continue.',
          child: FilledButton(
            style: importPrimaryButtonStyle(),
            onPressed: step.mapping.isComplete && !sheet.isEmpty
                ? flow.review
                : null,
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Check rows'),
                SizedBox(width: 8),
                Icon(Icons.arrow_forward, size: 20),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Tip extends StatelessWidget {
  const _Tip({required this.icon, required this.color, required this.text});

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: context.text.body)),
        ],
      ),
    );
  }
}

/// "Name *" on the left, a status ("Matched" / "Optional" / "Required") on
/// the right.
class _FieldLabel extends StatelessWidget {
  const _FieldLabel({required this.label, this.required = false, this.status});

  final String label;
  final bool required;
  final Widget? status;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text.rich(
            TextSpan(
              text: label,
              style: context.text.label,
              children: [
                if (required)
                  TextSpan(
                    text: ' *',
                    style: TextStyle(color: context.colors.danger),
                  ),
              ],
            ),
          ),
        ),
        ?status,
      ],
    );
  }
}

class _FieldMapping extends StatelessWidget {
  const _FieldMapping({
    required this.field,
    required this.sheet,
    required this.column,
    required this.onChanged,
    super.key,
  });

  final LeadField field;
  final ParsedSheet sheet;
  final int? column;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final samples = column == null
        ? const <String>[]
        : sheet.rows
              .map((row) => row.cell(column!))
              .where((value) => value.isNotEmpty)
              .take(3)
              .toList();

    final Widget status;
    if (column != null) {
      status = AppTag(
        'Matched',
        color: colors.primary,
        icon: Icons.check_circle_outline,
      );
    } else if (field.required) {
      status = AppTag('Required', color: colors.danger);
    } else {
      status = Text('Optional', style: context.text.caption);
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _FieldLabel(
            label: field.label,
            required: field.required,
            status: status,
          ),
          const SizedBox(height: 6),
          Semantics(
            // Read out with the dropdown, since the label is above it.
            label: '${field.label} column',
            child: DropdownButtonFormField<int?>(
              initialValue: column,
              isExpanded: true,
              items: [
                const DropdownMenuItem<int?>(
                  child: Text('— Not in this file —'),
                ),
                for (var i = 0; i < sheet.headers.length; i++)
                  DropdownMenuItem<int?>(
                    value: i,
                    child: Text(
                      sheet.headers[i],
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: onChanged,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 4),
            child: Row(
              children: [
                Icon(
                  samples.isNotEmpty
                      ? Icons.visibility_outlined
                      : Icons.info_outline,
                  size: 14,
                  color: colors.mutedText,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    samples.isNotEmpty
                        ? 'Sample: ${samples.join(' · ')}'
                        : column == null
                        ? 'Will be left empty'
                        : 'This column is empty',
                    style: context.text.caption.copyWith(
                      fontStyle: samples.isEmpty ? FontStyle.italic : null,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
