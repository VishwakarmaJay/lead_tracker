import 'package:flutter/foundation.dart';
import 'package:lead_tracker/core/database/db_value.dart';
import 'package:lead_tracker/core/extension/future.dart';
import 'package:lead_tracker/core/instances/app_database_instance.dart';
import 'package:lead_tracker/src/calls/data/call_log_repository.dart';
import 'package:lead_tracker/src/calls/data/models/call_log.dart';
import 'package:lead_tracker/src/follow_ups/data/follow_up_repository.dart';
import 'package:lead_tracker/src/follow_ups/data/models/follow_up.dart';
import 'package:lead_tracker/src/leads/data/models/lead.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:sqflite/sqflite.dart';

part 'dashboard_repository.g.dart';

/// Everything on the Dashboard. All counts come from SQL; nothing is
/// cached or stored as a counter.
@immutable
class DashboardSummary {
  const DashboardSummary({
    required this.totalLeads,
    required this.hotLeads,
    required this.callsToday,
    required this.followUpsDue,
    required this.leadsByStatus,
    required this.latestCalls,
    required this.nextFollowUps,
  });

  final int totalLeads;
  final int hotLeads;

  /// Calls logged with a call time today (local day).
  final int callsToday;

  /// Pending follow-ups that are overdue or due later today.
  final int followUpsDue;

  /// Active leads per status (statuses with no leads are omitted).
  final Map<LeadStatus, int> leadsByStatus;

  /// The five most recent calls.
  final List<CallLogWithLead> latestCalls;

  /// The next five pending follow-ups (overdue first).
  final List<FollowUpWithLead> nextFollowUps;
}

class DashboardRepository {
  DashboardRepository(this._db, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final Database _db;
  final DateTime Function() _now;

  Future<DashboardSummary> load() {
    return Future(() async {
      final local = _now().toLocal();
      final startOfDay = DateTime(local.year, local.month, local.day);
      final endOfDay = DateTime(local.year, local.month, local.day + 1);

      Future<int> count(String sql, [List<Object?> args = const []]) async =>
          (await _db.rawQuery(sql, args)).first.values.first! as int;

      final statusRows = await _db.rawQuery(
        'SELECT status, COUNT(*) AS n FROM leads WHERE deleted_at IS NULL '
        'GROUP BY status',
      );
      final byStatus = {
        for (final row in statusRows)
          enumFromDb(LeadStatus.values, row['status']): row['n']! as int,
      };
      final pending = await FollowUpRepository(_db).listPendingWithLeads();

      return DashboardSummary(
        totalLeads: byStatus.values.fold(0, (sum, n) => sum + n),
        hotLeads: await count(
          'SELECT COUNT(*) FROM leads WHERE deleted_at IS NULL '
          'AND temperature = ?',
          [LeadTemperature.hot.dbValue],
        ),
        callsToday: await count(
          'SELECT COUNT(*) FROM call_logs WHERE called_at >= ? '
          'AND called_at < ?',
          [startOfDay.toDb(), endOfDay.toDb()],
        ),
        followUpsDue: await count(
          'SELECT COUNT(*) FROM follow_ups f JOIN leads l ON l.id = f.lead_id '
          'WHERE l.deleted_at IS NULL AND f.status = ? AND f.due_at < ?',
          [FollowUpStatus.pending.dbValue, endOfDay.toDb()],
        ),
        leadsByStatus: {
          for (final status in LeadStatus.values)
            if ((byStatus[status] ?? 0) > 0) status: byStatus[status]!,
        },
        latestCalls: await CallLogRepository(_db).listRecentWithLeads(limit: 5),
        nextFollowUps: pending.take(5).toList(),
      );
    }).guard();
  }
}

@riverpod
DashboardRepository dashboardRepository(Ref ref) =>
    DashboardRepository(ref.watch(appDatabaseProvider).requireValue);
