import 'package:flutter/material.dart';

import 'tokens.dart';

/// A numeric input field with a unit suffix, sized to
/// [AppSpacing.targetSecondary] (56dp).
///
/// This widget is the *field* only: it wires up the numeric keyboard
/// ([TextInputType.numberWithOptions]) and displays [unit] as an
/// [InputDecoration.suffixText], but it does not parse or validate on every
/// keystroke. Callers read [controller].text and parse it with
/// `tryParsePersianInt`/`tryParsePersianDouble` (from
/// `lib/core/format/persian_numerals.dart`) at submit time — matching how
/// existing screens (e.g. `daily_log_screen.dart`) validate on save rather
/// than per-keystroke.
///
/// Border/fill/radius come from the theme's `inputDecorationTheme`
/// (`app_theme.dart`) and are not re-specified here.
///
/// [AppSpacing.targetSecondary] (56dp) is not enforced with an explicit
/// `SizedBox` here: the theme's outlined-field content padding
/// (`AppSpacing.lg` vertical) already yields Material 3's standard ~56dp
/// outlined text field height, and hard-constraining a `TextField`'s height
/// risks a layout overflow from its internal `InputDecorator`. A widget
/// test asserts the rendered height meets the 56dp target.
final class NumberField extends StatelessWidget {
  const NumberField({
    required this.label,
    required this.unit,
    required this.controller,
    this.allowDecimal = false,
    super.key,
  });

  final String label;

  /// e.g. 'قطعه', 'کیلوگرم', 'لیتر', 'درجه'.
  final String unit;
  final TextEditingController controller;
  final bool allowDecimal;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.numberWithOptions(decimal: allowDecimal),
      style: AppTypography.body.copyWith(color: AppColors.ink),
      decoration: InputDecoration(
        labelText: label,
        suffixText: unit,
      ),
    );
  }
}
