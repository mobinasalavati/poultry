import 'package:flutter/material.dart';

import 'tokens.dart';

/// A flat, titled group of [children] — the design system's replacement for
/// ad hoc "card" containers. No [Card], no elevation, no radius, and no
/// background change from the surrounding [AppColors.paper]: sections are
/// separated purely by typography, spacing, and a closing hairline rule.
final class Section extends StatelessWidget {
  const Section({required this.title, required this.children, super.key});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            style: AppTypography.title.copyWith(color: AppColors.ink),
          ),
          const SizedBox(height: AppSpacing.md),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: children,
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: AppColors.rule, width: 1)),
            ),
            child: SizedBox(width: double.infinity, height: 0),
          ),
        ],
      ),
    );
  }
}
