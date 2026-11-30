import 'package:lead_tracker/src/leads/data/lead_repository.dart';
import 'package:lead_tracker/src/leads/data/models/lead.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'lead_list_provider.g.dart';

/// Search text, filters and sort order of the Leads tab.
@riverpod
class LeadListFilter extends _$LeadListFilter {
  @override
  LeadQuery build() => const LeadQuery();

  void setText(String text) => state = LeadQuery(
    text: text.trim().isEmpty ? null : text.trim(),
    status: state.status,
    temperature: state.temperature,
    sort: state.sort,
  );

  void setStatus(LeadStatus? status) => state = LeadQuery(
    text: state.text,
    status: status,
    temperature: state.temperature,
    sort: state.sort,
  );

  void setTemperature(LeadTemperature? temperature) => state = LeadQuery(
    text: state.text,
    status: state.status,
    temperature: temperature,
    sort: state.sort,
  );

  void setSort(LeadSort sort) => state = LeadQuery(
    text: state.text,
    status: state.status,
    temperature: state.temperature,
    sort: sort,
  );

  /// Clears status and temperature; keeps the search text and sort order.
  void clearFilters() => state = LeadQuery(text: state.text, sort: state.sort);
}

/// Leads matching the current filter.
@riverpod
Future<List<Lead>> leadList(Ref ref) {
  final query = ref.watch(leadListFilterProvider);
  return ref.watch(leadRepositoryProvider).searchLeads(query);
}

/// For the status filter sheet: how many leads each status would show with
/// the current search text and temperature filter.
@riverpod
Future<Map<LeadStatus, int>> leadStatusCounts(Ref ref) {
  final query = ref.watch(leadListFilterProvider);
  return ref
      .watch(leadRepositoryProvider)
      .countByStatus(
        LeadQuery(text: query.text, temperature: query.temperature),
      );
}

/// For the temperature filter sheet: how many leads each temperature would
/// show with the current search text and status filter.
@riverpod
Future<Map<LeadTemperature, int>> leadTemperatureCounts(Ref ref) {
  final query = ref.watch(leadListFilterProvider);
  return ref
      .watch(leadRepositoryProvider)
      .countByTemperature(LeadQuery(text: query.text, status: query.status));
}

/// Leads matching [text], for the lead picker (log a call, attach a
/// recording). Active leads only.
@riverpod
Future<List<Lead>> leadSearch(Ref ref, String text) {
  final trimmed = text.trim();
  return ref
      .watch(leadRepositoryProvider)
      .searchLeads(
        LeadQuery(text: trimmed.isEmpty ? null : trimmed, limit: 50),
      );
}
