import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/format/persian_numerals.dart';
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
    this.groupThousands = false,
    this.readOnly = false,
    this.helper,
    super.key,
  });

  /// Optional one-line hint shown under the field. Null leaves the field
  /// exactly as before.
  final String? helper;

  /// Shows the value but refuses edits (e.g. an amount fixed by a linked
  /// record).
  final bool readOnly;

  final String label;

  /// e.g. 'قطعه', 'کیلوگرم', 'لیتر', 'درجه'.
  final String unit;
  final TextEditingController controller;
  final bool allowDecimal;

  /// Live-inserts Persian thousands separators as the farmer types (e.g.
  /// typing "50000" renders "۵۰,۰۰۰"). Opt-in: only large money amounts
  /// benefit from grouping; short counts/weights elsewhere stay as typed.
  /// `tryParsePersianInt`/`tryParsePersianDouble` (persian_numerals.dart)
  /// already strip the separator back out at parse time, so callers reading
  /// [controller].text at submit time need no change.
  final bool groupThousands;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      readOnly: readOnly,
      keyboardType: TextInputType.numberWithOptions(decimal: allowDecimal),
      inputFormatters: groupThousands
          ? const [_ThousandsSeparatorFormatter()]
          : null,
      style: AppTypography.body.copyWith(color: AppColors.ink),
      decoration: InputDecoration(
        labelText: label,
        suffixText: unit,
        helperText: helper,
        helperStyle: helper == null
            ? null
            : AppTypography.label.copyWith(color: AppColors.inkMuted),
        helperMaxLines: helper == null ? null : 3,
      ),
    );
  }
}

final _digitPattern = RegExp('[0-9۰-۹]');

/// Reformats the field's full text on every edit: strips to bare digits,
/// then regroups with [groupThousandsDigits]. The cursor is kept in place by
/// counting digits before it in the incoming value and walking that many
/// digits into the regrouped string.
final class _ThousandsSeparatorFormatter extends TextInputFormatter {
  const _ThousandsSeparatorFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final cursor = newValue.selection.end.clamp(0, newValue.text.length);
    final digitsBeforeCursor = _digitsOnly(newValue.text.substring(0, cursor))
        .length;

    final digits = _digitsOnly(newValue.text);
    final grouped = toPersianDigits(groupThousandsDigits(digits));

    var seen = 0;
    var offset = 0;
    for (var i = 0; i < grouped.length; i++) {
      if (_digitPattern.hasMatch(grouped[i])) {
        seen++;
        if (seen == digitsBeforeCursor) {
          offset = i + 1;
          break;
        }
      }
      offset = i + 1;
    }
    if (digitsBeforeCursor == 0) offset = 0;

    return TextEditingValue(
      text: grouped,
      selection: TextSelection.collapsed(offset: offset),
    );
  }
}

String _digitsOnly(String value) =>
    toLatinDigits(value).replaceAll(RegExp('[^0-9]'), '');
