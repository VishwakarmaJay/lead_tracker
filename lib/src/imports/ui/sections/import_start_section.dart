import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lead_tracker/core/extension/context.dart';
import 'package:lead_tracker/src/imports/providers/import_flow_provider.dart';
import 'package:lead_tracker/src/imports/ui/components/import_file_card.dart';
import 'package:lead_tracker/src/shared/components/app_section.dart';

/// Step 1: what the file needs, then Choose file.
class ImportStartSection extends ConsumerWidget {
  const ImportStartSection({this.error, super.key});

  final String? error;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
      children: [
        Center(
          child: CircleAvatar(
            radius: 40,
            backgroundColor: colors.primary.withValues(alpha: 0.1),
            child: Icon(
              Icons.upload_file_outlined,
              size: 36,
              color: colors.primary,
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'Import from Excel or CSV',
          style: context.text.title,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(
          'Bring your prospect lists into Lead Tracker. The file is read on '
          'this phone and nothing is uploaded.',
          style: context.text.bodyMuted,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AppOverline('Your file should have'),
                const SizedBox(height: 12),
                const _Point('Column names in the first row.'),
                const _Point('A name and a phone column (required).'),
                const _Point(
                  'Optional: company, email, website, source, notes.',
                ),
                const _Point(
                  "You'll match the columns and check every row before "
                  'anything is saved.',
                ),
                const SizedBox(height: 4),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: colors.mutedText.withValues(alpha: 0.07),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text('Supported formats:', style: context.text.caption),
                      AppTag('.XLSX', color: colors.primary),
                      AppTag('.CSV', color: colors.primary),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (error != null) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colors.danger.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Icon(Icons.error_outline, color: colors.danger),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    error!,
                    style: context.text.body.copyWith(color: colors.danger),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 24),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.lock_outline, size: 16, color: colors.mutedText),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                'Offline. The file is processed on this phone.',
                style: context.text.caption,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          style: importPrimaryButtonStyle(),
          onPressed: () => ref.read(importFlowProvider.notifier).pickFile(),
          icon: const Icon(Icons.folder_open_outlined),
          label: const Text('Choose file'),
        ),
      ],
    );
  }
}

class _Point extends StatelessWidget {
  const _Point(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.check_circle_outline,
            size: 20,
            color: context.colors.primary,
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: context.text.body)),
        ],
      ),
    );
  }
}
