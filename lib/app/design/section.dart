import 'package:flutter/material.dart';

import '../app_strings.dart';
import 'tokens.dart';

/// A flat, titled group of [children] — the design system's replacement for
/// ad hoc "card" containers. No [Card], no elevation, no radius, and no
/// background change from the surrounding [AppColors.paper]: sections are
/// separated purely by typography, spacing, and a closing hairline rule.
final class Section extends StatelessWidget {
  const Section({
    required this.title,
    required this.children,
    this.enabled = true,
    super.key,
  });

  final String title;
  final List<Widget> children;

  /// Whether this section's content is currently meaningful. False mutes the
  /// whole section (dimmed, with [AppStrings.comingSoonSuffix] appended to
  /// the title) without hiding it — the same "visible but not yet working"
  /// treatment used for the deprioritized daily-log entry point elsewhere.
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          enabled ? title : '$title${AppStrings.comingSoonSuffix}',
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
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      child: enabled ? content : Opacity(opacity: 0.4, child: content),
    );
  }
}
