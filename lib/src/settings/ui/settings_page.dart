import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lead_tracker/core/error/app_exception.dart';
import 'package:lead_tracker/core/extension/context.dart';
import 'package:lead_tracker/core/utils/formatters.dart';
import 'package:lead_tracker/src/routes/app_router.gr.dart';
import 'package:lead_tracker/src/settings/providers/app_info_provider.dart';
import 'package:lead_tracker/src/settings/providers/settings_provider.dart';
import 'package:lead_tracker/src/shared/components/app_snack_bar.dart';
import 'package:lead_tracker/src/theme/providers/theme_provider.dart';

@RoutePage()
class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(appThemeModeProvider);
    final appInfo = ref.watch(appInfoProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          const _SectionHeader('Appearance'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment(value: ThemeMode.system, label: Text('System')),
                ButtonSegment(value: ThemeMode.light, label: Text('Light')),
                ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
              ],
              selected: {themeMode},
              onSelectionChanged: (selection) => ref
                  .read(appThemeModeProvider.notifier)
                  .select(selection.first),
            ),
          ),
          const _SectionHeader('Reminders'),
          const _ReminderSwitch(),
          const _SectionHeader('Shared files'),
          ListTile(
            leading: const Icon(Icons.inbox_outlined),
            title: const Text('Shared files'),
            subtitle: const Text('Recordings shared from Google Phone'),
            onTap: () => context.router.push(const SharedInboxRoute()),
          ),
          const _SectionHeader('Your data'),
          ListTile(
            leading: const Icon(Icons.backup_outlined),
            title: const Text('Backup & storage'),
            subtitle: Text(switch (ref
                .watch(settingsProvider)
                .value
                ?.lastBackupAt) {
              null => 'No backup yet',
              final at => 'Last backup ${formatDateTime(at)}',
            }),
            onTap: () => context.router.push(const BackupRoute()),
          ),
          const _SectionHeader('About'),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('Version'),
            subtitle: Text(switch (appInfo) {
              AsyncData(:final value) => value.label,
              AsyncError() => 'Unavailable',
              _ => 'Loading…',
            }),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
      child: Text(
        title,
        style: context.text.caption.copyWith(color: context.colors.primary),
      ),
    );
  }
}

/// Follow-up reminders on/off. Asks for the notification permission only
/// when turned on. Follow-ups work the same with reminders off.
class _ReminderSwitch extends ConsumerStatefulWidget {
  const _ReminderSwitch();

  @override
  ConsumerState<_ReminderSwitch> createState() => _ReminderSwitchState();
}

class _ReminderSwitchState extends ConsumerState<_ReminderSwitch> {
  bool _busy = false;

  Future<void> _toggle(bool enabled) async {
    setState(() => _busy = true);
    try {
      final result = await ref
          .read(settingsProvider.notifier)
          .setRemindersEnabled(enabled: enabled);
      if (result == ReminderToggleResult.permissionDenied) {
        'Notifications are blocked for Lead Tracker. Allow them in Android '
                'Settings → Apps → Lead Tracker → Notifications, then try '
                'again.'
            .showSnackBar(duration: const Duration(seconds: 8));
      }
      ref.invalidate(systemNotificationsAllowedProvider);
    } on AppException catch (e) {
      e.message.showSnackBar();
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final enabled =
        ref.watch(settingsProvider).value?.notificationEnabled ?? false;
    final systemAllowed =
        ref.watch(systemNotificationsAllowedProvider).value ?? true;

    return Column(
      children: [
        SwitchListTile(
          secondary: const Icon(Icons.notifications_outlined),
          title: const Text('Follow-up reminders'),
          subtitle: const Text(
            'A notification when a follow-up is due. Android may deliver it '
            'a few minutes late to save battery.',
          ),
          value: enabled,
          onChanged: _busy ? null : _toggle,
        ),
        if (enabled && !systemAllowed)
          ListTile(
            leading: Icon(Icons.warning_amber, color: context.colors.warning),
            title: Text(
              'Notifications are turned off for Lead Tracker in Android '
              "settings, so reminders won't show. Follow-ups still work.",
              style: context.text.caption,
            ),
          ),
      ],
    );
  }
}
