import 'package:flutter/material.dart';

import 'tokens.dart';

/// A shared, softly raised surface for related farm information.
final class FarmCard extends StatelessWidget {
  const FarmCard({
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.md),
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.paperRaised,
    elevation: 1,
    shadowColor: AppColors.ink.withValues(alpha: 0.08),
    borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
    clipBehavior: Clip.antiAlias,
    child: Padding(padding: padding, child: child),
  );
}
