import 'package:flutter/material.dart';

import 'tokens.dart';

/// Shared identity and date treatment for the farm's recording screens.
final class EntryHeader extends StatelessWidget {
  const EntryHeader({
    required this.title,
    required this.subtitle,
    required this.icon,
    this.contextLabel,
    this.actionIcon,
    this.actionTooltip,
    this.onAction,
    super.key,
  });

  final String title;
  final String subtitle;

  /// «farm · flock» line shown under the subtitle, when the form needs one.
  final String? contextLabel;
  final IconData icon;
  final IconData? actionIcon;
  final String? actionTooltip;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppSpacing.lg),
    decoration: BoxDecoration(
      color: AppColors.pine,
      borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
    ),
    child: Row(
      children: [
        CircleAvatar(
          backgroundColor: AppColors.mint,
          foregroundColor: AppColors.pine,
          child: Icon(icon),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppTypography.title.copyWith(
                  color: AppColors.paperRaised,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                subtitle,
                style: AppTypography.label.copyWith(
                  color: AppColors.paperRaised,
                ),
              ),
              if (contextLabel != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  contextLabel!,
                  style: AppTypography.label.copyWith(
                    color: AppColors.paperRaised,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (actionIcon != null)
          IconButton(
            onPressed: onAction,
            tooltip: actionTooltip,
            icon: Icon(actionIcon, color: AppColors.paperRaised),
          ),
      ],
    ),
  );
}
