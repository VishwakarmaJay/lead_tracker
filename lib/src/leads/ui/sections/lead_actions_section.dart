import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lead_tracker/core/extension/context.dart';
import 'package:lead_tracker/core/instances/phone_launcher.dart';
import 'package:lead_tracker/src/calls/providers/pending_call_provider.dart';
import 'package:lead_tracker/src/calls/ui/components/log_call_sheet.dart';
import 'package:lead_tracker/src/follow_ups/ui/components/follow_up_sheet.dart';
import 'package:lead_tracker/src/leads/data/models/lead.dart';
import 'package:lead_tracker/src/recordings/ui/shared_inbox_page.dart';
import 'package:lead_tracker/src/shared/components/app_snack_bar.dart';

/// Call (filled), then WhatsApp, Log call, Add recording and Follow-up as
/// white outlined buttons that wrap onto more lines when needed.
class LeadActionsSection extends ConsumerWidget {
  const LeadActionsSection({required this.lead, super.key});

  final Lead lead;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final normalized = lead.phoneNormalized;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    );
    const size = Size(0, 48);
    final secondary = OutlinedButton.styleFrom(
      minimumSize: size,
      shape: shape,
      backgroundColor: context.colors.surface,
      foregroundColor: context.colors.text,
      side: BorderSide(color: context.colors.border),
      textStyle: context.text.label,
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          FilledButton.icon(
            style: FilledButton.styleFrom(
              minimumSize: size,
              shape: shape,
              textStyle: context.text.label,
            ),
            onPressed: () async {
              final opened = await ref
                  .read(pendingCallTrackerProvider.notifier)
                  .dial(lead);
              if (!opened) {
                'No phone app could open this number.'.showSnackBar();
              }
            },
            icon: const Icon(Icons.call),
            label: const Text('Call'),
          ),
          // Only for numbers that normalised cleanly; never sends anything.
          if (normalized != null)
            OutlinedButton.icon(
              style: secondary,
              onPressed: () async {
                final opened = await ref
                    .read(phoneLauncherProvider)
                    .openWhatsApp(normalized);
                if (!opened) {
                  'WhatsApp could not be opened.'.showSnackBar();
                }
              },
              icon: const Icon(Icons.chat_outlined),
              label: const Text('WhatsApp'),
            ),
          OutlinedButton.icon(
            style: secondary,
            onPressed: () => showLogCallSheet(
              context,
              leadId: lead.id,
              leadName: lead.name,
              currentTemperature: lead.temperature,
            ),
            icon: const Icon(Icons.phone_callback_outlined),
            label: const Text('Log call'),
          ),
          // Fallback when sharing from Google Phone isn't possible.
          OutlinedButton.icon(
            style: secondary,
            onPressed: () => pickAudioAndImport(context, ref, leadId: lead.id),
            icon: const Icon(Icons.graphic_eq),
            label: const Text('Add recording'),
          ),
          OutlinedButton.icon(
            style: secondary,
            onPressed: () => showFollowUpSheet(
              context,
              leadId: lead.id,
              leadName: lead.name,
            ),
            icon: const Icon(Icons.event_outlined),
            label: const Text('Follow-up'),
          ),
        ],
      ),
    );
  }
}
