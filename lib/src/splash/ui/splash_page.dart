import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lead_tracker/core/error/app_exception.dart';
import 'package:lead_tracker/core/instances/app_database_instance.dart';
import 'package:lead_tracker/src/recordings/providers/shared_inbox_provider.dart';
import 'package:lead_tracker/src/routes/app_router.gr.dart';
import 'package:lead_tracker/src/shared/components/app_error.dart';
import 'package:lead_tracker/src/shared/components/app_loader.dart';
import 'package:lead_tracker/src/splash/providers/startup_provider.dart';

/// Waits for [startupProvider], then opens the home tabs — with the lead on
/// top if a reminder launched the app, or the shared recordings if any are
/// waiting.
@RoutePage()
class SplashPage extends ConsumerWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(startupProvider, (_, next) {
      if (next case AsyncData(:final value)) {
        final openLeadId = value.openLeadId;
        final hasShares = ref.read(sharedInboxProvider).isNotEmpty;
        context.router.replaceAll([
          const HomeRoute(),
          if (openLeadId != null)
            LeadDetailRoute(leadId: openLeadId)
          else if (hasShares)
            const SharedInboxRoute(),
        ]);
      }
    });

    final startup = ref.watch(startupProvider);
    return Scaffold(
      body: startup.hasError
          ? AppError(
              message: switch (startup.error) {
                AppException(:final message) => message,
                _ => 'The app could not start.',
              },
              onRetry: () {
                // A failed database open must be retried too, not cached.
                ref
                  ..invalidate(appDatabaseProvider)
                  ..invalidate(startupProvider);
              },
            )
          : const AppLoader(),
    );
  }
}
