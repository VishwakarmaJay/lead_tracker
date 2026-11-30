import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lead_tracker/core/extension/async_value.dart';
import 'package:lead_tracker/core/extension/context.dart';
import 'package:lead_tracker/src/leads/data/models/lead.dart';
import 'package:lead_tracker/src/leads/providers/lead_list_provider.dart';
import 'package:lead_tracker/src/leads/ui/components/lead_labels.dart';
import 'package:lead_tracker/src/routes/app_router.gr.dart';
import 'package:lead_tracker/src/shared/components/app_empty_widget.dart';
import 'package:lead_tracker/src/shared/components/app_section.dart';

/// Lets the user pick one lead. Returns null when dismissed.
///
/// [allowAddLead] adds a "Can't find them? Add new lead" footer, which
/// closes the picker (returning null) and opens the Add lead form. Use it
/// only where leaving the current flow is fine (the Calls tab).
///
/// Public: used by the Calls and Follow-ups tabs and recording import.
Future<Lead?> showLeadPicker(
  BuildContext context, {
  String title = 'Choose a lead',
  String? subtitle,
  bool allowAddLead = false,
}) {
  return showModalBottomSheet<Lead>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _LeadPicker(
      title: title,
      subtitle: subtitle,
      allowAddLead: allowAddLead,
    ),
  );
}

class _LeadPicker extends ConsumerStatefulWidget {
  const _LeadPicker({
    required this.title,
    required this.subtitle,
    required this.allowAddLead,
  });

  final String title;
  final String? subtitle;
  final bool allowAddLead;

  @override
  ConsumerState<_LeadPicker> createState() => _LeadPickerState();
}

class _LeadPickerState extends ConsumerState<_LeadPicker> {
  final _search = TextEditingController();
  String _query = '';
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _onChanged(String text) {
    setState(() {}); // show/hide the clear button
    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: 250),
      () => setState(() => _query = text),
    );
  }

  void _addLead() {
    final router = context.router;
    Navigator.of(context).pop();
    router.push(LeadFormRoute());
  }

  @override
  Widget build(BuildContext context) {
    final results = ref.watch(leadSearchProvider(_query));
    final colors = context.colors;
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.85,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 8, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(widget.title, style: context.text.title),
                        ),
                        if (widget.subtitle != null)
                          Text(widget.subtitle!, style: context.text.bodyMuted),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: TextField(
                controller: _search,
                autofocus: true,
                onChanged: _onChanged,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  prefixIcon: Icon(Icons.search, color: colors.primary),
                  hintText: 'Name, company, or phone',
                  fillColor: colors.primary.withValues(alpha: 0.05),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  suffixIcon: _search.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear search',
                          icon: const Icon(Icons.cancel_outlined),
                          onPressed: () {
                            _search.clear();
                            _onChanged('');
                          },
                        ),
                ),
              ),
            ),
            Expanded(
              child: results.unfold(
                (leads) => leads.isEmpty
                    ? const AppEmptyWidget(
                        icon: Icons.person_search_outlined,
                        title: 'No matching leads',
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          AppSectionStrip(
                            label: _query.trim().isEmpty
                                ? '${leads.length} '
                                      '${leads.length == 1 ? 'lead' : 'leads'}'
                                : '${leads.length} matching '
                                      '${leads.length == 1 ? 'lead' : 'leads'}',
                          ),
                          Expanded(
                            child: ListView.separated(
                              itemCount: leads.length,
                              separatorBuilder: (_, _) => Divider(
                                height: 1,
                                indent: 16,
                                endIndent: 16,
                                color: colors.border,
                              ),
                              itemBuilder: (context, index) => _LeadRow(
                                key: ValueKey(leads[index].id),
                                lead: leads[index],
                                query: _query.trim(),
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
            ),
            if (widget.allowAddLead)
              Container(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.04),
                  border: Border(top: BorderSide(color: colors.border)),
                ),
                child: SafeArea(
                  top: false,
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          "Can't find them?",
                          style: context.text.bodyMuted,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: _addLead,
                        icon: const Icon(Icons.person_add_alt_1, size: 20),
                        label: const Text('Add new lead'),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _LeadRow extends StatelessWidget {
  const _LeadRow({required this.lead, required this.query, super.key});

  final Lead lead;
  final String query;

  @override
  Widget build(BuildContext context) {
    final rated = lead.temperature != LeadTemperature.unrated;
    return ListTile(
      contentPadding: const EdgeInsets.fromLTRB(16, 4, 12, 4),
      leading: LeadAvatar(lead: lead),
      title: Text.rich(
        highlightMatch(
          lead.name,
          query,
          context.text.label.copyWith(fontSize: 15),
          context.colors.primary,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        [lead.company, lead.phone].whereType<String>().join(' · '),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (rated)
            AppTag(
              lead.temperature.label,
              color: lead.temperature.color(context),
            ),
          const SizedBox(width: 4),
          Icon(Icons.arrow_forward, size: 20, color: context.colors.mutedText),
        ],
      ),
      onTap: () => Navigator.of(context).pop(lead),
    );
  }
}

/// [text] with the first case-insensitive match of [query] tinted, as in
/// "**Ash**a Rao". Plain text when [query] is empty or doesn't occur.
TextSpan highlightMatch(
  String text,
  String query,
  TextStyle style,
  Color highlight,
) {
  final start = query.isEmpty
      ? -1
      : text.toLowerCase().indexOf(query.toLowerCase());
  if (start < 0) {
    return TextSpan(text: text, style: style);
  }
  final end = start + query.length;
  return TextSpan(
    style: style,
    children: [
      TextSpan(text: text.substring(0, start)),
      TextSpan(
        text: text.substring(start, end),
        style: TextStyle(
          color: highlight,
          backgroundColor: highlight.withValues(alpha: 0.12),
        ),
      ),
      TextSpan(text: text.substring(end)),
    ],
  );
}
