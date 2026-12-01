import 'package:flutter/material.dart';

import '../app_strings.dart';
import 'primary_action.dart';
import 'tokens.dart';

/// Pinned save feedback and actions, with clearance for the native keyboard.
final class EntryFooter extends StatelessWidget {
  const EntryFooter({
    required this.onSave,
    required this.busy,
    this.label = AppStrings.save,
    this.icon = Icons.check,
    this.error,
    this.secondary,
    super.key,
  });

  final VoidCallback? onSave;
  final bool busy;
  final String label;
  final IconData icon;
  final String? error;
  final Widget? secondary;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: AppColors.paperRaised,
      border: Border(top: BorderSide(color: AppColors.rule)),
    ),
    child: SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.sm + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Text(
                  error!,
                  style: AppTypography.label.copyWith(color: AppColors.rust),
                ),
              ),
            PrimaryAction(
              label: label,
              icon: icon,
              onPressed: onSave,
              busy: busy,
            ),
            ?secondary,
          ],
        ),
      ),
    ),
  );
}
