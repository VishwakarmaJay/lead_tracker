import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lead_tracker/core/error/app_exception.dart';
import 'package:lead_tracker/core/extension/context.dart';
import 'package:lead_tracker/src/leads/data/models/lead.dart';
import 'package:lead_tracker/src/leads/providers/lead_detail_provider.dart';
import 'package:lead_tracker/src/leads/ui/components/lead_labels.dart';
import 'package:lead_tracker/src/shared/components/app_snack_bar.dart';

/// Two cards: name and company, then the status and temperature controls.
class LeadHeaderSection extends ConsumerWidget {
  const LeadHeaderSection({required this.lead, super.key});

  final Lead lead;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(leadDetailProvider(lead.id).notifier);

    Future<void> run(Future<void> Function() change) async {
      try {
        await change();
      } on AppException catch (e) {
        e.message.showSnackBar();
      }
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  LeadAvatar(lead: lead),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(lead.name, style: context.text.title),
                        ),
                        if (lead.company != null)
                          Text(lead.company!, style: context.text.bodyMuted),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const _Overline('Status'),
                      const SizedBox(width: 16),
                      // As wide as the longest status, but never wider than
                      // the card (large text sizes): then it ellipsizes.
                      Flexible(
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: IntrinsicWidth(
                            child: _StatusDropdown(
                              value: lead.status,
                              onChanged: (status) {
                                if (status != lead.status) {
                                  run(() => notifier.setStatus(status));
                                }
                              },
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const _Overline('Lead temperature'),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      for (final (i, temperature)
                          in LeadTemperature.values.indexed) ...[
                        if (i > 0) const SizedBox(width: 8),
                        Expanded(
                          child: _TemperatureOption(
                            temperature: temperature,
                            selected: lead.temperature == temperature,
                            onTap: () {
                              if (temperature != lead.temperature) {
                                run(() => notifier.setTemperature(temperature));
                              }
                            },
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Small upper-case label, e.g. "STATUS".
class _Overline extends StatelessWidget {
  const _Overline(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: context.text.caption.copyWith(
        letterSpacing: 1,
        fontWeight: FontWeight.w500,
      ),
    );
  }
}

/// Status picker in a tinted rounded box.
class _StatusDropdown extends StatelessWidget {
  const _StatusDropdown({required this.value, required this.onChanged});

  final LeadStatus value;
  final ValueChanged<LeadStatus> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(left: 14, right: 6),
      decoration: BoxDecoration(
        color: context.colors.primary.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(10),
      ),
      child: DropdownButton<LeadStatus>(
        value: value,
        isExpanded: true,
        underline: const SizedBox.shrink(),
        borderRadius: BorderRadius.circular(12),
        icon: const Icon(Icons.arrow_drop_down),
        style: context.text.body.copyWith(fontWeight: FontWeight.w500),
        items: [
          for (final status in LeadStatus.values)
            DropdownMenuItem(
              value: status,
              child: Text(
                status.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
        onChanged: (status) {
          if (status != null) {
            onChanged(status);
          }
        },
      ),
    );
  }
}

/// One of four equal tiles; the selected one is tinted in its temperature
/// colour (and announced as selected).
class _TemperatureOption extends StatelessWidget {
  const _TemperatureOption({
    required this.temperature,
    required this.selected,
    required this.onTap,
  });

  final LeadTemperature temperature;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final tint = temperature == LeadTemperature.unrated
        ? colors.primary
        : temperature.color(context);
    final foreground = selected ? tint : colors.mutedText;
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: '${temperature.label} temperature',
      // The InkWell's tap is excluded with its label, so expose it here.
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: selected
            ? tint.withValues(alpha: 0.12)
            : colors.mutedText.withValues(alpha: 0.07),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(
            color: selected ? tint.withValues(alpha: 0.5) : Colors.transparent,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
              // Shrinks to fit at large text sizes instead of overflowing.
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      temperature.icon,
                      size: 18,
                      color: selected ? tint : temperature.color(context),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      temperature.label,
                      style: context.text.label.copyWith(
                        color: foreground,
                        fontWeight: selected ? FontWeight.w600 : null,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
