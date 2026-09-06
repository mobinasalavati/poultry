import 'package:flutter/material.dart';

import 'primary_action.dart';
import 'tokens.dart';

/// A centered empty-state message with a mandatory follow-up action.
///
/// The design system's copy rule is that every empty state must offer an
/// action — this widget's constructor makes [onAction]/[actionLabel]
/// required rather than optional, so there is no way to build a dead-end
/// empty state with this component.
final class EmptyState extends StatelessWidget {
  const EmptyState({
    required this.message,
    required this.actionLabel,
    required this.onAction,
    this.icon = Icons.add,
    super.key,
  });

  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  /// The action button's icon. Defaults to [Icons.add] (the overwhelmingly
  /// common "nothing here yet — create one" case). Callers whose action
  /// isn't a creation flow (e.g. a read-only screen offering to go back)
  /// should pass a matching icon instead of leaving the default.
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTypography.body.copyWith(color: AppColors.ink),
          ),
          const SizedBox(height: AppSpacing.xl),
          PrimaryAction(
            label: actionLabel,
            icon: icon,
            onPressed: onAction,
          ),
        ],
      ),
    );
  }
}
