import 'package:flutter/material.dart';
import 'package:lead_tracker/core/instances/notification_service.dart';
import 'package:lead_tracker/src/follow_ups/data/follow_up_repository.dart';
import 'package:lead_tracker/src/follow_ups/services/follow_up_service.dart';
import 'package:lead_tracker/src/settings/data/models/app_settings.dart';
import 'package:lead_tracker/src/settings/data/settings_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'settings_provider.g.dart';

/// Result of turning follow-up reminders on.
enum ReminderToggleResult {
  /// Saved; reminders are rebuilt for every pending follow-up.
  done,

  /// Android didn't grant the notification permission; reminders stay off.
  permissionDenied,
}

/// App settings for the session, loaded during startup.
@Riverpod(keepAlive: true)
class Settings extends _$Settings {
  @override
  Future<AppSettings> build() =>
      ref.watch(settingsRepositoryProvider).readAll();

  Future<void> setThemeMode(ThemeMode mode) async {
    final previous = state.value ?? const AppSettings();
    // Optimistic: the theme switches immediately.
    state = AsyncData(previous.copyWith(themeMode: mode));
    try {
      await ref
          .read(settingsRepositoryProvider)
          .write(AppSettingKey.themeMode, mode.name);
    } on Exception {
      state = AsyncData(previous);
      rethrow;
    }
  }

  /// Remembers when the user last saved a backup.
  Future<void> recordBackup(DateTime at) async {
    await ref
        .read(settingsRepositoryProvider)
        .write(
          AppSettingKey.lastBackupAt,
          '${at.toUtc().millisecondsSinceEpoch}',
        );
    final previous = state.value ?? const AppSettings();
    state = AsyncData(previous.copyWith(lastBackupAt: at.toUtc()));
  }

  /// Turns follow-up reminders on or off. The notification permission is
  /// only requested here, when the user turns them on — never at startup.
  Future<ReminderToggleResult> setRemindersEnabled({
    required bool enabled,
  }) async {
    if (enabled) {
      final notifications = ref.read(notificationServiceProvider);
      final granted =
          await notifications.areEnabled() ||
          await notifications.requestPermission();
      if (!granted) {
        return ReminderToggleResult.permissionDenied;
      }
    }
    await ref
        .read(settingsRepositoryProvider)
        .write(AppSettingKey.notificationEnabled, '$enabled');
    final previous = state.value ?? const AppSettings();
    state = AsyncData(previous.copyWith(notificationEnabled: enabled));
    // Rebuild every reminder with the new setting. Built here rather than
    // read from followUpServiceProvider: that provider depends on this one,
    // so reading it from inside Settings would be a circular dependency.
    await FollowUpService(
      repository: ref.read(followUpRepositoryProvider),
      notifications: ref.read(notificationServiceProvider),
      remindersEnabled: enabled,
    ).resyncAll();
    return ReminderToggleResult.done;
  }
}

/// Whether Android currently lets the app post notifications (the user can
/// switch this off in system settings at any time). Re-read when Settings
/// opens.
@riverpod
Future<bool> systemNotificationsAllowed(Ref ref) =>
    ref.watch(notificationServiceProvider).areEnabled();
