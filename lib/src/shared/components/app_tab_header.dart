import 'package:flutter/material.dart';
import 'package:lead_tracker/core/extension/context.dart';
import 'package:lead_tracker/src/shared/components/lead_tracker_logo.dart';

/// App bar for the bottom-tab screens: logo, a small "LEAD TRACKER"
/// overline, the screen [title], optional [actions], and a hairline under it.
/// Layout from docs/design (Google Stitch, Nov 2026).
class AppTabHeader extends StatelessWidget implements PreferredSizeWidget {
  const AppTabHeader({required this.title, this.actions, super.key});

  final String title;
  final List<Widget>? actions;

  @override
  Size get preferredSize => const Size.fromHeight(73);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      toolbarHeight: 72,
      titleSpacing: 16,
      title: Row(
        children: [
          const LeadTrackerLogo(),
          const SizedBox(width: 12),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                ExcludeSemantics(
                  child: Text(
                    'LEAD TRACKER',
                    style: context.text.caption.copyWith(
                      fontSize: 11,
                      letterSpacing: 1.2,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                Semantics(
                  header: true,
                  child: Text(title, style: context.text.title),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [...?actions, const SizedBox(width: 4)],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Divider(height: 1, color: context.colors.border),
      ),
    );
  }
}
