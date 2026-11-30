import 'package:auto_route/auto_route.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lead_tracker/core/error/app_exception.dart';
import 'package:lead_tracker/core/extension/context.dart';
import 'package:lead_tracker/core/instances/file_picker_service.dart';
import 'package:lead_tracker/core/instances/share_bridge.dart';
import 'package:lead_tracker/core/utils/formatters.dart';
import 'package:lead_tracker/src/recordings/data/models/call_recording.dart';
import 'package:lead_tracker/src/recordings/data/models/pending_recording.dart';
import 'package:lead_tracker/src/recordings/providers/shared_inbox_provider.dart';
import 'package:lead_tracker/src/routes/app_router.gr.dart';
import 'package:lead_tracker/src/shared/components/app_confirmation.dart';
import 'package:lead_tracker/src/shared/components/app_empty_widget.dart';
import 'package:lead_tracker/src/shared/components/app_section.dart';
import 'package:lead_tracker/src/shared/components/app_snack_bar.dart';

/// Recordings shared into the app that still need a lead. They stay here —
/// even after the app is closed — until saved or discarded.
@RoutePage()
class SharedInboxPage extends ConsumerWidget {
  const SharedInboxPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(sharedInboxProvider);
    final colors = context.colors;
    return Scaffold(
      appBar: AppBar(title: const Text('Shared recordings')),
      body: items.isEmpty
          ? AppEmptyWidget(
              icon: Icons.ios_share,
              title: 'Nothing waiting',
              message:
                  'In Google Phone, open a recorded call, tap Share, and '
                  'pick Lead Tracker. Or pick an audio file from your phone.',
              action: OutlinedButton.icon(
                onPressed: () => pickAudioAndImport(context, ref),
                icon: const Icon(Icons.audio_file_outlined),
                label: const Text('Pick an audio file'),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colors.primary.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, color: colors.primary),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Recordings you share into Lead Tracker wait here '
                          'until you save them to a lead.',
                          style: context.text.body,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: AppSectionHeader(
                    label: 'Waiting for a lead (${items.length})',
                  ),
                ),
                const SizedBox(height: 8),
                for (final item in items) ...[
                  _SharedItemCard(key: ValueKey(item.id), item: item),
                  const SizedBox(height: 12),
                ],
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Semantics(
                    header: true,
                    child: Text(
                      'How to share recordings',
                      style: context.text.subtitle,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              radius: 18,
                              backgroundColor: colors.mutedText.withValues(
                                alpha: 0.08,
                              ),
                              child: Icon(
                                Icons.share_outlined,
                                size: 20,
                                color: colors.mutedText,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'In Google Phone, open a recorded call, tap '
                                'Share, and pick Lead Tracker. Or pick an '
                                'audio file from your phone.',
                                style: context.text.body,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        FilledButton.tonalIcon(
                          onPressed: () => pickAudioAndImport(context, ref),
                          icon: const Icon(Icons.folder_open_outlined),
                          label: const Text('Pick an audio file'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

/// File-picker fallback: pick an audio file, then open the save screen.
/// Public: also used by the lead detail screen's "Add recording".
Future<void> pickAudioAndImport(
  BuildContext context,
  WidgetRef ref, {
  int? leadId,
}) async {
  final router = context.router;
  try {
    final picked = await ref.read(filePickerServiceProvider).pickAudio();
    if (picked == null) {
      return;
    }
    await router.push(
      RecordingImportRoute(
        recording: PendingRecording(
          path: picked.path,
          origin: RecordingImportSource.filePicker,
          displayName: picked.name,
          sizeBytes: picked.size,
        ),
        initialLeadId: leadId,
      ),
    );
  } on AppException catch (e) {
    e.message.showSnackBar();
  } on Exception {
    'The file picker could not open.'.showSnackBar();
  }
}

class _SharedItemCard extends ConsumerWidget {
  const _SharedItemCard({required this.item, super.key});

  final SharedFilePayload item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final failed = item.isFailed;
    final colors = context.colors;
    final accent = failed ? colors.danger : colors.primary;
    final details = [
      'Shared ${formatDateTime(item.receivedAt)}',
      if (item.sizeBytes != null) formatFileSize(item.sizeBytes!),
      if (item.mimeType != null) item.mimeType!,
    ].join(' · ');

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    failed ? Icons.error_outline : Icons.audio_file_outlined,
                    color: accent,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.displayName ?? 'Shared recording',
                        style: context.text.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        details,
                        style: context.text.caption,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (failed) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colors.danger.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.lock_clock_outlined, color: colors.danger),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        item.error!,
                        style: context.text.body.copyWith(color: colors.danger),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (kDebugMode && item.cachePath != null) ...[
              const SizedBox(height: 6),
              SelectableText(item.cachePath!, style: context.text.caption),
            ],
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: failed ? colors.danger : colors.mutedText,
                  ),
                  onPressed: () => _discard(context, ref),
                  child: Text(failed ? 'Dismiss' : 'Discard'),
                ),
                if (!failed) ...[
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: () => context.router.push(
                      RecordingImportRoute(
                        recording: PendingRecording.fromShare(item),
                      ),
                    ),
                    icon: const Icon(Icons.bookmark_add_outlined, size: 20),
                    label: const Text('Save to a lead'),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _discard(BuildContext context, WidgetRef ref) async {
    if (!item.isFailed) {
      final confirmed = await showAppConfirmation(
        context,
        title: 'Discard this recording?',
        message:
            "Lead Tracker's copy is deleted. The original in Google "
            'Phone is not touched.',
        confirmLabel: 'Discard',
        destructive: true,
      );
      if (!confirmed) {
        return;
      }
    }
    try {
      await ref.read(sharedInboxProvider.notifier).discard(item);
    } on AppException catch (e) {
      e.message.showSnackBar();
    }
  }
}
