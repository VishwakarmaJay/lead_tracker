import 'package:flutter/foundation.dart';
import 'package:lead_tracker/core/extension/log.dart';
import 'package:lead_tracker/core/instances/app_database_instance.dart';
import 'package:lead_tracker/core/instances/notification_service.dart';
import 'package:lead_tracker/src/follow_ups/services/follow_up_service.dart';
import 'package:lead_tracker/src/recordings/providers/shared_inbox_provider.dart';
import 'package:lead_tracker/src/routes/app_router.dart';
import 'package:lead_tracker/src/routes/app_router.gr.dart';
import 'package:lead_tracker/src/settings/providers/settings_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'startup_provider.g.dart';

@immutable
class StartupResult {
  const StartupResult({this.openLeadId});

  /// The app was opened by tapping a follow-up reminder for this lead.
  final int? openLeadId;
}

/// Everything that must finish before the home tabs open.
///
/// 1. Open the database (creates or migrates it). Repositories rely on this.
/// 2. Load settings (theme, default country code, reminders on/off).
/// 3. Set up notifications and rebuild every follow-up reminder — Android
///    drops scheduled reminders when an app is force-stopped or updated.
/// 4. Collect recordings waiting in the share inbox.
///
/// Notification problems are logged and never stop the app starting.
@Riverpod(keepAlive: true)
Future<StartupResult> startup(Ref ref) async {
  await ref.read(appDatabaseProvider.future);
  await ref.read(settingsProvider.future);

  int? openLeadId;
  try {
    final notifications = ref.read(notificationServiceProvider);
    await notifications.initialize((payload) {
      final leadId = leadIdFromPayload(payload);
      if (leadId != null && ref.mounted) {
        ref.read(appRouterProvider).push(LeadDetailRoute(leadId: leadId));
      }
    });
    openLeadId = leadIdFromPayload(await notifications.launchPayload());
  } on Exception catch (e) {
    'Notifications unavailable: ${e.runtimeType}'.logWarning();
  }
  await ref.read(followUpServiceProvider).resyncAll();

  await ref.read(sharedInboxProvider.notifier).pull();
  return StartupResult(openLeadId: openLeadId);
}
