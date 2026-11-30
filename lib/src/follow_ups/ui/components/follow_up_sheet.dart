import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lead_tracker/core/error/app_exception.dart';
import 'package:lead_tracker/core/extension/context.dart';
import 'package:lead_tracker/core/utils/formatters.dart';
import 'package:lead_tracker/src/follow_ups/data/models/follow_up.dart';
import 'package:lead_tracker/src/follow_ups/providers/follow_up_providers.dart';
import 'package:lead_tracker/src/follow_ups/ui/components/follow_up_dates.dart';
import 'package:lead_tracker/src/shared/components/app_section.dart';
import 'package:lead_tracker/src/shared/components/app_snack_bar.dart';

/// Create or edit a follow-up. Returns true when saved.
/// Public: used by lead detail and the Follow-ups tab.
Future<bool> showFollowUpSheet(
  BuildContext context, {
  required int leadId,
  required String leadName,
  FollowUp? existing,
}) async {
  final saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) =>
        _FollowUpSheet(leadId: leadId, leadName: leadName, existing: existing),
  );
  return saved ?? false;
}

class _FollowUpSheet extends ConsumerStatefulWidget {
  const _FollowUpSheet({
    required this.leadId,
    required this.leadName,
    this.existing,
  });

  final int leadId;
  final String leadName;
  final FollowUp? existing;

  @override
  ConsumerState<_FollowUpSheet> createState() => _FollowUpSheetState();
}

class _FollowUpSheetState extends ConsumerState<_FollowUpSheet> {
  late final TextEditingController _title;
  late final TextEditingController _note;
  late DateTime _dueAt;
  String? _titleError;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _title = TextEditingController(
      text: existing?.title ?? 'Follow up with ${widget.leadName}',
    );
    _note = TextEditingController(text: existing?.note ?? '');
    _dueAt =
        existing?.dueAt.toLocal() ??
        QuickFollowUp.tomorrow.from(DateTime.now());
  }

  @override
  void dispose() {
    _title.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickWhen() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _dueAt.isBefore(now) ? now : _dueAt,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    );
    if (date == null || !mounted) {
      return;
    }
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_dueAt),
    );
    if (time == null) {
      return;
    }
    setState(() {
      _dueAt = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    });
  }

  Future<void> _save() async {
    if (_title.text.trim().isEmpty) {
      setState(() => _titleError = 'Enter what to follow up on.');
      return;
    }
    try {
      await ref
          .read(followUpEditorProvider.notifier)
          .save(
            leadId: widget.leadId,
            title: _title.text,
            dueAt: _dueAt,
            note: _note.text,
            existing: widget.existing,
          );
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } on AppException catch (e) {
      e.message.showSnackBar();
    }
  }

  @override
  Widget build(BuildContext context) {
    final saving = ref.watch(followUpEditorProvider);
    final now = DateTime.now();
    final isPast = _dueAt.isBefore(now);
    final colors = context.colors;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          widget.existing == null
                              ? 'New follow-up'
                              : 'Edit follow-up',
                          style: context.text.title,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: colors.primary,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              widget.leadName,
                              style: context.text.body,
                            ),
                          ),
                        ],
                      ),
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
            const SizedBox(height: 20),
            const AppOverline('What to do'),
            const SizedBox(height: 8),
            TextField(
              controller: _title,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (_) {
                if (_titleError != null) {
                  setState(() => _titleError = null);
                }
              },
              decoration: InputDecoration(
                hintText: 'e.g. Send the revised quote',
                errorText: _titleError,
              ),
            ),
            const SizedBox(height: 20),
            const AppOverline('Quick timeframe'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final quick in QuickFollowUp.values)
                  ChoiceChip(
                    label: Text(quick.label),
                    selected: _dueAt == quick.from(now),
                    onSelected: (_) =>
                        setState(() => _dueAt = quick.from(DateTime.now())),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            const AppOverline('Scheduled date & time'),
            const SizedBox(height: 8),
            Material(
              color: colors.primary.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: _pickWhen,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.event, color: colors.primary),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          formatDateTime(_dueAt),
                          style: context.text.subtitle,
                        ),
                      ),
                      Icon(
                        Icons.edit_outlined,
                        color: colors.mutedText,
                        semanticLabel: 'Change date and time',
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(
                  isPast ? Icons.warning_amber_rounded : Icons.info_outline,
                  size: 16,
                  color: isPast ? colors.warning : colors.mutedText,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    isPast
                        ? 'This time has passed — it will show as overdue.'
                        : 'Your local time · ${describeDueIn(_dueAt, now)}',
                    style: context.text.caption.copyWith(
                      color: isPast ? colors.warning : null,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            const AppOverline('Note (optional)'),
            const SizedBox(height: 8),
            TextField(
              controller: _note,
              minLines: 2,
              maxLines: 5,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                hintText: 'Anything to remember for this follow-up',
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: saving ? null : _save,
              icon: const Icon(Icons.check),
              label: Text(saving ? 'Saving…' : 'Save'),
            ),
          ],
        ),
      ),
    );
  }
}
