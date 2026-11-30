import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lead_tracker/core/error/app_exception.dart';
import 'package:lead_tracker/core/extension/context.dart';
import 'package:lead_tracker/core/utils/formatters.dart';
import 'package:lead_tracker/src/calls/providers/recent_calls_provider.dart';
import 'package:lead_tracker/src/leads/data/lead_repository.dart';
import 'package:lead_tracker/src/leads/data/models/lead.dart';
import 'package:lead_tracker/src/leads/ui/components/lead_labels.dart';
import 'package:lead_tracker/src/leads/ui/components/lead_picker_sheet.dart';
import 'package:lead_tracker/src/recordings/data/models/pending_recording.dart';
import 'package:lead_tracker/src/recordings/providers/recording_import_provider.dart';
import 'package:lead_tracker/src/recordings/services/recording_import_service.dart';
import 'package:lead_tracker/src/recordings/ui/components/call_choice_list.dart';
import 'package:lead_tracker/src/recordings/ui/components/recording_player.dart';
import 'package:lead_tracker/src/routes/app_router.gr.dart';
import 'package:lead_tracker/src/shared/components/app_section.dart';
import 'package:lead_tracker/src/shared/components/app_snack_bar.dart';

/// Attach one pending recording to a lead. The user always picks the lead
/// themselves — the app never guesses from the file name. Recent calls are
/// offered as shortcuts, not as matches.
@RoutePage()
class RecordingImportPage extends ConsumerStatefulWidget {
  const RecordingImportPage({
    required this.recording,
    this.initialLeadId,
    super.key,
  });

  final PendingRecording recording;

  /// Set when opened from a lead's "Add recording".
  final int? initialLeadId;

  @override
  ConsumerState<RecordingImportPage> createState() =>
      _RecordingImportPageState();
}

class _RecordingImportPageState extends ConsumerState<RecordingImportPage> {
  Lead? _lead;
  int? _callLogId;
  final _notes = TextEditingController();

  @override
  void initState() {
    super.initState();
    final id = widget.initialLeadId;
    if (id != null) {
      _selectLeadById(id);
    }
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<void> _selectLeadById(int id) async {
    final lead = await ref.read(leadRepositoryProvider).getLeadById(id);
    if (lead != null && mounted) {
      setState(() {
        _lead = lead;
        _callLogId = null;
      });
    }
  }

  Future<void> _chooseLead() async {
    final lead = await showLeadPicker(context, title: 'Who is this call with?');
    if (lead != null && mounted) {
      setState(() {
        _lead = lead;
        _callLogId = null;
      });
    }
  }

  Future<void> _save() async {
    final lead = _lead;
    if (lead == null) {
      return;
    }
    final router = context.router;
    try {
      final result = await ref
          .read(recordingImportControllerProvider.notifier)
          .save(
            widget.recording,
            leadId: lead.id,
            callLogId: _callLogId,
            notes: _notes.text,
          );
      if (!mounted) {
        return;
      }
      switch (result) {
        case RecordingImported(:final playable):
          await router.maybePop();
          (playable
                  ? 'Recording saved to ${lead.name}'
                  : "Saved to ${lead.name}, but this phone can't play the file.")
              .showSnackBar(
                actionLabel: 'Open lead',
                onAction: () => router.push(LeadDetailRoute(leadId: lead.id)),
              );
        case RecordingAlreadyImported(:final existing):
          await _showDuplicate(
            existing.leadId,
            existing.importedAt,
            existing.id,
          );
      }
    } on AppException catch (e) {
      // The temporary copy is kept; the user can retry.
      e.message.showSnackBar();
    }
  }

  Future<void> _showDuplicate(
    int leadId,
    DateTime importedAt,
    int recordingId,
  ) async {
    final owner = await ref
        .read(leadRepositoryProvider)
        .getLeadById(leadId, includeDeleted: true);
    if (!mounted) {
      return;
    }
    final choice = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Already saved'),
        content: Text(
          'This exact recording was saved to ${owner?.name ?? 'a lead'} on '
          '${formatDateTime(importedAt)}.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop('discard'),
            child: const Text('Discard this copy'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop('open'),
            child: const Text('Open it'),
          ),
        ],
      ),
    );
    if (!mounted) {
      return;
    }
    final router = context.router;
    if (choice == 'discard') {
      await ref
          .read(recordingImportControllerProvider.notifier)
          .discardSource(widget.recording);
      await router.maybePop();
    } else if (choice == 'open') {
      await router.replace(RecordingPlayerRoute(recordingId: recordingId));
    }
  }

  @override
  Widget build(BuildContext context) {
    final saving = ref.watch(recordingImportControllerProvider);
    final lead = _lead;
    final file = widget.recording;
    final colors = context.colors;
    final details = [
      if (file.sizeBytes != null) formatFileSize(file.sizeBytes!),
      if (file.mimeType != null) file.mimeType!,
    ].join(' · ');

    return Scaffold(
      appBar: AppBar(title: const Text('Save recording')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: colors.primary.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          Icons.audio_file_outlined,
                          color: colors.primary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              file.displayName ?? 'Shared recording',
                              style: context.text.label,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (details.isNotEmpty)
                              Text(details, style: context.text.caption),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Listen to check who the call is with.',
                    style: context.text.caption,
                  ),
                  const SizedBox(height: 4),
                  RecordingPlayer(path: file.path),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          _Heading(
            'Who is this call with?',
            trailing: lead == null ? 'Required' : null,
          ),
          const SizedBox(height: 8),
          if (lead != null)
            Card(
              margin: EdgeInsets.zero,
              child: ListTile(
                contentPadding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
                leading: LeadAvatar(lead: lead),
                title: Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(lead.name, style: context.text.label),
                    if (lead.temperature != LeadTemperature.unrated)
                      AppTag(
                        lead.temperature.label,
                        color: lead.temperature.color(context),
                      ),
                  ],
                ),
                subtitle: Text(
                  [lead.company, lead.phone].whereType<String>().join(' · '),
                ),
                trailing: TextButton(
                  onPressed: _chooseLead,
                  child: const Text('Change'),
                ),
              ),
            )
          else
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                backgroundColor: colors.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: _chooseLead,
              icon: const Icon(Icons.person_search),
              label: const Text('Choose lead'),
            ),
          _RecentCallLeads(
            selectedLeadId: lead?.id,
            onSelected: _selectLeadById,
          ),
          if (lead != null) ...[
            const SizedBox(height: 24),
            const _Heading('Link to a logged call (optional)'),
            const SizedBox(height: 8),
            CallChoiceList(
              leadId: lead.id,
              selectedCallId: _callLogId,
              onChanged: (id) => setState(() => _callLogId = id),
            ),
          ],
          const SizedBox(height: 24),
          const _Heading('Notes (optional)'),
          const SizedBox(height: 8),
          TextField(
            controller: _notes,
            minLines: 3,
            maxLines: 6,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              hintText: 'e.g. discussed pricing and timeline',
            ),
          ),
        ],
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surface,
          border: Border(top: BorderSide(color: colors.border)),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: lead == null || saving ? null : _save,
                  icon: const Icon(Icons.save_outlined),
                  label: Text(
                    saving
                        ? 'Saving…'
                        : lead == null
                        ? 'Choose a lead to save'
                        : 'Save to ${lead.name}',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.lock_outline, size: 14, color: colors.mutedText),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'Kept in Lead Tracker on this phone only.',
                        style: context.text.caption,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text, {this.trailing});

  final String text;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(text, style: context.text.subtitle),
          ),
        ),
        if (trailing != null) Text(trailing!, style: context.text.caption),
      ],
    );
  }
}

/// Shortcuts to leads called in the last 24 hours. The user still chooses;
/// the chosen one is shown selected.
class _RecentCallLeads extends ConsumerWidget {
  const _RecentCallLeads({
    required this.selectedLeadId,
    required this.onSelected,
  });

  final int? selectedLeadId;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final calls = ref.watch(recentCallsProvider).value ?? const [];
    final since = DateTime.now().subtract(const Duration(hours: 24));
    final seen = <int>{};
    final recent = [
      for (final item in calls)
        if (item.call.leadId != null &&
            !item.leadDeleted &&
            item.call.calledAt.isAfter(since) &&
            seen.add(item.call.leadId!))
          item,
    ].take(5).toList();
    if (recent.isEmpty) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Called recently', style: context.text.caption),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final item in recent) ...[
                  ChoiceChip(
                    label: Text(
                      '${item.leadName ?? 'Lead'} · '
                      '${formatTime(item.call.calledAt)}',
                    ),
                    selected: item.call.leadId == selectedLeadId,
                    onSelected: (_) => onSelected(item.call.leadId!),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
