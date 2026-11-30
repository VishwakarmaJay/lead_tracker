import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lead_tracker/core/error/app_exception.dart';
import 'package:lead_tracker/core/extension/context.dart';
import 'package:lead_tracker/core/instances/app_database_instance.dart';
import 'package:lead_tracker/core/utils/formatters.dart';
import 'package:lead_tracker/src/backup/providers/backup_providers.dart';
import 'package:lead_tracker/src/backup/services/backup_service.dart';
import 'package:lead_tracker/src/backup/ui/sections/storage_section.dart';
import 'package:lead_tracker/src/routes/app_router.gr.dart';
import 'package:lead_tracker/src/settings/providers/settings_provider.dart';
import 'package:lead_tracker/src/shared/components/app_confirmation.dart';
import 'package:lead_tracker/src/shared/components/app_snack_bar.dart';
import 'package:lead_tracker/src/splash/providers/startup_provider.dart';

/// Backup, restore, and storage usage.
@RoutePage()
class BackupPage extends ConsumerWidget {
  const BackupPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final step = ref.watch(backupControllerProvider);
    final lastBackup = ref.watch(settingsProvider).value?.lastBackupAt;
    final busy = step != null;

    return PopScope(
      // Don't leave while a backup or restore is half-way.
      canPop: !busy,
      child: Scaffold(
        appBar: AppBar(title: const Text('Backup & storage')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (busy) ...[
              const LinearProgressIndicator(),
              const SizedBox(height: 8),
              Text(step, style: context.text.bodyMuted),
              const SizedBox(height: 16),
            ],
            Text('Backup', style: context.text.subtitle),
            const SizedBox(height: 8),
            Text(
              'One file with all your leads, calls, follow-ups, settings and '
              'recordings. Save it somewhere off this phone — Google Drive or '
              'a computer — so a lost or reset phone doesn’t lose your '
              'data. Nothing is uploaded unless you choose a cloud folder.',
              style: context.text.bodyMuted,
            ),
            const SizedBox(height: 8),
            Text(
              lastBackup == null
                  ? 'No backup saved yet.'
                  : 'Last backup: ${formatDateTime(lastBackup)}',
              style: context.text.label.copyWith(
                color: lastBackup == null ? context.colors.warning : null,
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: busy ? null : () => _backUp(ref),
              icon: const Icon(Icons.save_alt),
              label: const Text('Back up now'),
            ),
            const SizedBox(height: 32),
            Text('Restore', style: context.text.subtitle),
            const SizedBox(height: 8),
            Text(
              'Replaces everything in Lead Tracker with a backup. A safety '
              'copy of your current data is kept on this phone first.',
              style: context.text.bodyMuted,
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: busy ? null : () => _restore(context, ref),
              icon: const Icon(Icons.settings_backup_restore),
              label: const Text('Restore from a backup…'),
            ),
            const SizedBox(height: 32),
            StorageSection(busy: busy),
          ],
        ),
      ),
    );
  }

  Future<void> _backUp(WidgetRef ref) async {
    try {
      final result = await ref
          .read(backupControllerProvider.notifier)
          .exportBackup();
      switch (result) {
        case BackupSaved(:final sizeBytes, :final manifest):
          final missing = manifest.missingRecordings.length;
          (missing == 0
                  ? 'Backup saved (${formatBytes(sizeBytes)}).'
                  : 'Backup saved (${formatBytes(sizeBytes)}). $missing '
                        "recording file${missing == 1 ? ' was' : 's were'} "
                        'already missing and not included.')
              .showSnackBar(duration: const Duration(seconds: 6));
        case BackupNotSaved():
          'Backup not saved.'.showSnackBar();
      }
    } on AppException catch (e) {
      e.message.showSnackBar();
    }
  }

  Future<void> _restore(BuildContext context, WidgetRef ref) async {
    final controller = ref.read(backupControllerProvider.notifier);
    final BackupPreview? preview;
    try {
      preview = await controller.pickAndInspect();
    } on AppException catch (e) {
      e.message.showSnackBar(duration: const Duration(seconds: 6));
      return;
    }
    if (preview == null || !context.mounted) {
      return;
    }

    final damaged = preview.damagedRecordings.length;
    final confirmed = await showAppConfirmation(
      context,
      title: 'Replace all data with this backup?',
      message:
          'Backup from ${formatDateTime(preview.manifest.createdAt)}: '
          '${preview.counts}.\n\n'
          'Everything currently in Lead Tracker is replaced. A safety copy of '
          'your current data is kept on this phone (Backup & storage).'
          '${damaged == 0 ? '' : '\n\n$damaged recording '
                    "file${damaged == 1 ? ' is' : 's are'} missing or damaged in "
                    'this backup; they will show as missing.'}\n\n'
          'Lead Tracker restarts when done.',
      confirmLabel: 'Restore',
      destructive: true,
    );
    if (!confirmed) {
      await controller.discard(preview);
      return;
    }

    try {
      final restarted = await controller.restore(preview);
      if (!restarted && context.mounted) {
        // Couldn't relaunch: reopen the restored data in place.
        ref
          ..invalidate(appDatabaseProvider)
          ..invalidate(settingsProvider)
          ..invalidate(startupProvider);
        await context.router.replaceAll([const SplashRoute()]);
        'Backup restored.'.showSnackBar();
      }
    } on AppException catch (e) {
      e.message.showSnackBar(duration: const Duration(seconds: 8));
    }
  }
}
