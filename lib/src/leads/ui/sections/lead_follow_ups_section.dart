import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lead_tracker/core/error/app_exception.dart';
import 'package:lead_tracker/core/extension/context.dart';
import 'package:lead_tracker/src/follow_ups/providers/follow_up_providers.dart';
import 'package:lead_tracker/src/follow_ups/ui/components/follow_up_sheet.dart';
import 'package:lead_tracker/src/follow_ups/ui/components/follow_up_tile.dart';
import 'package:lead_tracker/src/leads/data/models/lead.dart';
import 'package:lead_tracker/src/shared/components/app_snack_bar.dart';

/// The lead's pending follow-ups. Hidden when there are none.
class LeadFollowUpsSection extends ConsumerWidget {
  const LeadFollowUpsSection({required this.lead, super.key});

  final Lead lead;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final followUps = ref.watch(leadFollowUpsProvider(lead.id)).value;
    if (followUps == null || followUps.isEmpty) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text('Follow-ups', style: context.text.subtitle),
                ),
              ),
              TextButton.icon(
                onPressed: () => showFollowUpSheet(
                  context,
                  leadId: lead.id,
                  leadName: lead.name,
                ),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Schedule'),
              ),
            ],
          ),
          Card(
            margin: const EdgeInsets.only(top: 4),
            child: Column(
              children: [
                for (final followUp in followUps)
                  FollowUpTile(
                    key: ValueKey(followUp.id),
                    followUp: followUp,
                    onTap: () => showFollowUpSheet(
                      context,
                      leadId: lead.id,
                      leadName: lead.name,
                      existing: followUp,
                    ),
                    onComplete: () async {
                      try {
                        await ref
                            .read(leadFollowUpsProvider(lead.id).notifier)
                            .complete(followUp);
                      } on AppException catch (e) {
                        e.message.showSnackBar();
                      }
                    },
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
