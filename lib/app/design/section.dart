import 'package:flutter/material.dart';

import '../app_strings.dart';
import 'tokens.dart';
import 'farm_card.dart';

/// A titled card grouping related information and actions.
final class Section extends StatelessWidget {
  const Section({
    required this.title,
    required this.children,
    this.enabled = true,
    super.key,
  });

  final String title;
  final List<Widget> children;

  /// Unavailable groups remain visible with an explanatory label.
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
        const SizedBox(height: AppSpacing.sm),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: children,
        ),
      ],
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: SizedBox(
        width: double.infinity,
        child: FarmCard(
          child: enabled ? content : Opacity(opacity: 0.4, child: content),
        ),
      ),
    );
  }
}
