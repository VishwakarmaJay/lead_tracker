import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lead_tracker/core/extension/context.dart';
import 'package:lead_tracker/src/imports/data/import_preview.dart';
import 'package:lead_tracker/src/imports/providers/import_flow_provider.dart';
import 'package:lead_tracker/src/imports/ui/components/import_file_card.dart';

/// Import finished: how many were saved and why the rest were left out.
class ImportDoneSection extends ConsumerWidget {
  const ImportDoneSection({required this.result, super.key});

  final ImportDone result;

  /// "1 repeated in the file · 1 missing name or phone · 2 already saved"
  static String describeSkipped(Map<RowOutcome, int> skippedBy) => [
    for (final MapEntry(key: outcome, value: n) in skippedBy.entries)
      switch (outcome) {
        RowOutcome.fileDuplicate => '$n repeated in the file',
        RowOutcome.invalid => '$n missing name or phone',
        RowOutcome.existingDuplicate => '$n already saved',
        RowOutcome.unrecognisedPhone => '$n with an unrecognised number',
        RowOutcome.ready => '$n other',
      },
  ].join(' · ');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final imported = result.imported;
    final skipped = result.skipped;
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 40, 24, 24),
      children: [
        Center(
          child: CircleAvatar(
            radius: 44,
            backgroundColor: colors.success.withValues(alpha: 0.14),
            child: Icon(
              Icons.check_circle_outline,
              size: 48,
              color: colors.success,
            ),
          ),
        ),
        const SizedBox(height: 20),
        Semantics(
          header: true,
          child: Text(
            'Imported $imported ${imported == 1 ? 'lead' : 'leads'}',
            style: context.text.title,
            textAlign: TextAlign.center,
          ),
        ),
        if (skipped > 0) ...[
          const SizedBox(height: 6),
          Text(
            '$skipped ${skipped == 1 ? 'row was' : 'rows were'} skipped.',
            style: context.text.bodyMuted,
            textAlign: TextAlign.center,
          ),
        ],
        const SizedBox(height: 24),
        Card(
          margin: EdgeInsets.zero,
          child: Column(
            children: [
              ListTile(
                leading: Icon(Icons.phone_android, color: colors.primary),
                title: const Text('Saved on this phone'),
                subtitle: Text(
                  '$imported new ${imported == 1 ? 'lead' : 'leads'} · '
                  'nothing uploaded',
                ),
              ),
              if (result.skippedBy.isNotEmpty) ...[
                Divider(
                  height: 1,
                  indent: 16,
                  endIndent: 16,
                  color: colors.border,
                ),
                ListTile(
                  leading: Icon(
                    Icons.filter_alt_off_outlined,
                    color: colors.mutedText,
                  ),
                  title: const Text('Skipped rows'),
                  subtitle: Text(describeSkipped(result.skippedBy)),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 24),
        FilledButton.icon(
          style: importPrimaryButtonStyle(),
          onPressed: () => context.router.maybePop(),
          icon: const Icon(Icons.people_outline),
          label: const Text('View leads'),
        ),
        const SizedBox(height: 10),
        FilledButton.tonalIcon(
          style: importPrimaryButtonStyle(),
          onPressed: () => ref.read(importFlowProvider.notifier).restart(),
          icon: const Icon(Icons.upload_file_outlined),
          label: const Text('Import another file'),
        ),
      ],
    );
  }
}
