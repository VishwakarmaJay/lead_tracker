import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lead_tracker/core/extension/context.dart';
import 'package:lead_tracker/core/instances/phone_launcher.dart';
import 'package:lead_tracker/src/leads/data/models/lead.dart';
import 'package:lead_tracker/src/shared/components/app_snack_bar.dart';

/// Contact details and notes in one card, divided rows. Phone can be copied;
/// email and website open the mail / browser app (nothing is sent).
class LeadInfoSection extends ConsumerWidget {
  const LeadInfoSection({required this.lead, super.key});

  final Lead lead;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final launcher = ref.read(phoneLauncherProvider);

    Future<void> open(Future<bool> Function() opener, String failure) async {
      if (!await opener()) {
        failure.showSnackBar();
      }
    }

    final rows = <Widget>[
      _Row(
        icon: Icons.phone_outlined,
        value: lead.phone,
        note: lead.phoneNormalized == null
            ? "Not recognised — won't be matched automatically"
            : null,
        action: IconButton(
          tooltip: 'Copy number',
          icon: Icon(Icons.copy_outlined, color: context.colors.primary),
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: lead.phone));
            'Number copied'.showSnackBar();
          },
        ),
      ),
      if (lead.email case final email?)
        _Row(
          icon: Icons.email_outlined,
          value: email,
          action: IconButton(
            tooltip: 'Write an email',
            icon: const Icon(Icons.open_in_new),
            onPressed: () => open(
              () => launcher.openEmail(email),
              'No email app could open this address.',
            ),
          ),
        ),
      if (lead.website case final website?)
        _Row(
          icon: Icons.language,
          value: website,
          valueColor: context.colors.primary,
          action: IconButton(
            tooltip: 'Open website',
            icon: const Icon(Icons.north_east),
            onPressed: () => open(
              () => launcher.openWebsite(website),
              'This website could not be opened.',
            ),
          ),
        ),
      if (lead.source case final source?)
        _Row(icon: Icons.share_outlined, label: 'Source', value: source),
      if (lead.notes case final notes?)
        _Row(icon: Icons.description_outlined, overline: 'Notes', value: notes),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            children: [
              for (final (i, row) in rows.indexed) ...[
                if (i > 0)
                  Divider(
                    height: 1,
                    indent: 16,
                    endIndent: 16,
                    color: context.colors.border,
                  ),
                row,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.icon,
    required this.value,
    this.label,
    this.overline,
    this.note,
    this.action,
    this.valueColor,
  });

  final IconData icon;
  final String value;

  /// Inline prefix, e.g. "Source:".
  final String? label;

  /// Small upper-case heading above the value, e.g. "NOTES".
  final String? overline;
  final String? note;
  final Widget? action;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final valueStyle = context.text.body.copyWith(color: valueColor);
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 10, action == null ? 16 : 4, 10),
      child: Row(
        crossAxisAlignment: overline == null
            ? CrossAxisAlignment.center
            : CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 22, color: context.colors.mutedText),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (overline != null)
                  Text(
                    overline!.toUpperCase(),
                    style: context.text.caption.copyWith(
                      letterSpacing: 1,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                if (label != null)
                  SelectableText.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: '$label:  ',
                          style: context.text.caption,
                        ),
                        TextSpan(text: value, style: valueStyle),
                      ],
                    ),
                  )
                else
                  SelectableText(value, style: valueStyle),
                if (note != null)
                  Text(
                    note!,
                    style: context.text.caption.copyWith(
                      color: context.colors.warning,
                    ),
                  ),
              ],
            ),
          ),
          ?action,
        ],
      ),
    );
  }
}
