import 'package:flutter/material.dart';

import 'tokens.dart';

/// The app's one full-width primary button shape: icon plus Persian text,
/// [AppSpacing.targetPrimary] (64dp) tall.
///
/// Relies on the theme's `filledButtonTheme` (min height, radius, and text
/// style already wired in `app_theme.dart`) rather than re-specifying any of
/// that here.
///
/// When [busy] is true the button is disabled (taps are ignored regardless
/// of [onPressed]) and a small spinner replaces [icon] — the double-tap
/// guard for actions that trigger an async save/submit.
final class PrimaryAction extends StatelessWidget {
  const PrimaryAction({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.busy = false,
    super.key,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSpacing.targetPrimary),
      child: SizedBox(
        width: double.infinity,
        child: FilledButton(
          onPressed: busy ? null : onPressed,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (busy)
                const SizedBox(
                  width: AppSpacing.xl,
                  height: AppSpacing.xl,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.onAmber,
                  ),
                )
              else
                Icon(icon, size: AppSpacing.xl),
              const SizedBox(width: AppSpacing.sm),
              Flexible(child: Text(label, textAlign: TextAlign.center)),
            ],
          ),
        ),
      ),
    );
  }
}
