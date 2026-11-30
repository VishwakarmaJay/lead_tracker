import 'package:flutter/material.dart';
import 'package:lead_tracker/core/extension/context.dart';

/// Small upper-case label, e.g. "STATUS" or "WHAT TO DO" (docs/design).
class AppOverline extends StatelessWidget {
  const AppOverline(this.text, {this.color, super.key});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: context.text.caption.copyWith(
        letterSpacing: 1,
        fontWeight: FontWeight.w500,
        color: color,
      ),
    );
  }
}

/// Full-width tinted strip between list sections: an upper-case [label] on
/// the left and an optional [trailing] note ("4 records") on the right.
class AppSectionStrip extends StatelessWidget {
  const AppSectionStrip({required this.label, this.trailing, super.key});

  final String label;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: context.colors.primary.withValues(alpha: 0.04),
        border: Border.symmetric(
          horizontal: BorderSide(color: context.colors.border),
        ),
      ),
      child: Semantics(
        header: true,
        label: trailing == null ? label : '$label, $trailing',
        excludeSemantics: true,
        child: Row(
          children: [
            Expanded(
              child: Text(
                label.toUpperCase(),
                style: context.text.caption.copyWith(
                  letterSpacing: 1,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (trailing != null) Text(trailing!, style: context.text.caption),
          ],
        ),
      ),
    );
  }
}

/// Section heading above a card: upper-case [label] (optionally coloured
/// with an icon) and a [trailing] note ("1 task").
class AppSectionHeader extends StatelessWidget {
  const AppSectionHeader({
    required this.label,
    this.trailing,
    this.color,
    this.icon,
    super.key,
  });

  final String label;
  final String? trailing;
  final Color? color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 6),
          ],
          Expanded(child: AppOverline(label, color: color)),
          if (trailing != null) Text(trailing!, style: context.text.caption),
        ],
      ),
    );
  }
}

/// Small tinted label, e.g. a call outcome ("Interested") or a row status
/// ("Import"). Text always carries the meaning; colour only supports it.
class AppTag extends StatelessWidget {
  const AppTag(this.text, {required this.color, this.icon, super.key});

  final String text;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.text.caption.copyWith(
                color: color,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
