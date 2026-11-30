import 'package:lead_tracker/src/dashboard/data/dashboard_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'dashboard_provider.g.dart';

/// The Dashboard's numbers and lists. Re-read after any lead, call, or
/// follow-up change (see `refreshLeadViews` / `refreshFollowUpViews`) and
/// when the app comes back to the front.
@riverpod
Future<DashboardSummary> dashboard(Ref ref) =>
    ref.watch(dashboardRepositoryProvider).load();
