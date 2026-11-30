import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lead_tracker/core/error/app_exception.dart';
import 'package:lead_tracker/core/extension/async_value.dart';
import 'package:lead_tracker/core/extension/context.dart';
import 'package:lead_tracker/src/backup/providers/backup_providers.dart';
import 'package:lead_tracker/src/backup/services/storage_service.dart';
import 'package:lead_tracker/src/shared/components/app_confirmation.dart';
import 'package:lead_tracker/src/shared/components/app_snack_bar.dart';
import 'package:lead_tracker/src/shared/providers/busy_operations_provider.dart';

/// What Lead Tracker stores on the phone, with safe cleanups. Saved
/// recordings are only deleted from the player, one at a time.
class StorageSection extends ConsumerWidget {
  const StorageSection({required this.busy, super.key});

  /// A backup or restore is running.
  final bool busy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usage = ref.watch(storageUsageProvider);
    // Imports or recording saves running elsewhere also block cleanup.
    final otherWork = ref.watch(busyOperationsProvider) > 0;
    final disabled = busy || otherWork;
    final controller = ref.read(backupControllerProvider.notifier);

    Future<void> run(
      String title,
      String message,
      Future<void> Function() action,
    ) async {
      final confirmed = await showAppConfirmation(
        context,
        title: title,
        message: message,
        confirmLabel: 'Delete',
        destructive: true,
      );
      if (!confirmed) {
        return;
      }
      try {
        await action();
      } on AppException catch (e) {
        e.message.showSnackBar();
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text('Storage', style: context.text.subtitle)),
            IconButton(
              tooltip: 'Refresh storage',
              onPressed: () => ref.invalidate(storageUsageProvider),
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        usage.unfold(
          (u) => Card(
            margin: EdgeInsets.zero,
            child: Column(
              children: [
                _UsageRow(
                  label: 'Total',
                  usage: FolderUsage(bytes: u.totalBytes),
                  bold: true,
                ),
                const Divider(height: 1),
                _UsageRow(label: 'Database', usage: u.database),
                _UsageRow(label: 'Recordings', usage: u.recordings),
                _UsageRow(
                  label: 'Shared recordings waiting',
                  usage: u.shareInbox,
                ),
                _UsageRow(
                  label: 'Unused recording files',
                  usage: u.unusedRecordings,
                  action: u.unusedRecordings.files == 0 || disabled
                      ? null
                      : () => run(
                          'Remove unused recording files?',
                          'These files are not linked to any saved '
                              'recording (for example left over from an '
                              'interrupted import). Saved recordings are '
                              'not touched.',
                          () async {
                            final removed = await controller
                                .removeUnusedRecordings();
                            'Removed $removed unused '
                                    "file${removed == 1 ? '' : 's'}."
                                .showSnackBar();
                          },
                        ),
                ),
                _UsageRow(
                  label: 'Safety copies from restores',
                  usage: u.safetyBackups,
                  action: u.safetyBackups.files == 0 || disabled
                      ? null
                      : () => run(
                          'Delete safety copies?',
                          'These are copies of your data made before a '
                              "restore. Delete them only if you don't need "
                              'to undo a restore.',
                          controller.deleteSafetyBackups,
                        ),
                ),
                _UsageRow(
                  label: 'Database copies from upgrades',
                  usage: u.migrationBackups,
                  action: u.migrationBackups.files == 0 || disabled
                      ? null
                      : () => run(
                          'Delete upgrade copies?',
                          'Copies of the database made before app updates '
                              'changed its format. Safe to delete once the '
                              'app has been working normally.',
                          controller.deleteMigrationBackups,
                        ),
                ),
                _UsageRow(
                  label: 'Temporary files',
                  usage: u.temporary,
                  action: disabled
                      ? null
                      : () async {
                          try {
                            await controller.clearTemporaryFiles();
                            'Temporary files cleared.'.showSnackBar();
                          } on AppException catch (e) {
                            e.message.showSnackBar();
                          }
                        },
                  actionLabel: 'Clear',
                ),
              ],
            ),
          ),
          onRetry: () => ref.invalidate(storageUsageProvider),
        ),
        if (otherWork && !busy)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              'Cleanup is paused while an import or recording save is running.',
              style: context.text.caption,
            ),
          ),
      ],
    );
  }
}

class _UsageRow extends StatelessWidget {
  const _UsageRow({
    required this.label,
    required this.usage,
    this.action,
    this.actionLabel = 'Delete',
    this.bold = false,
  });

  final String label;
  final FolderUsage usage;
  final VoidCallback? action;
  final String actionLabel;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final size = formatBytes(usage.bytes);
    final detail = usage.files == 0 || bold
        ? size
        : '$size · ${usage.files} file${usage.files == 1 ? '' : 's'}';
    return ListTile(
      dense: true,
      title: Text(label, style: bold ? context.text.label : context.text.body),
      subtitle: Text(detail, style: context.text.caption),
      trailing: action == null
          ? null
          : TextButton(
              onPressed: action,
              child: Text(actionLabel, semanticsLabel: '$actionLabel $label'),
            ),
    );
  }
}
