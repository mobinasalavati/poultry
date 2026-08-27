import 'package:poultryfarm/core/format/persian_numerals.dart';
import 'package:poultryfarm/core/money/money.dart';

/// Persian thousands separator (U+066C), used instead of an ASCII ','.
const _thousandsSeparator = '٬';

/// Renders a canonical-rial amount in the farmer's selected display unit,
/// with Persian digits, thousands separators, and the unit name.
///
/// e.g. formatMoney(MoneyRial(500000), CurrencyUnit.toman) == '۵۰٬۰۰۰ تومان'
String formatMoney(MoneyRial amount, CurrencyUnit unit) {
  final displayValue = rialToDisplay(amount, unit);
  final digits = _groupThousands(displayValue.abs().toString());
  // Deliberate choice (plan 008 controller ruling): a loss is shown with a
  // plain ASCII '-' prefix before the digits, with NO bidi control characters.
  final sign = displayValue < 0 ? '-' : '';
  return '$sign${toPersianDigits(digits)} ${currencyLabel(unit)}';
}

/// The unit's Persian name, for input labels: 'تومان' or 'ریال'.
String currencyLabel(CurrencyUnit unit) {
  return switch (unit) {
    CurrencyUnit.toman => 'تومان',
    CurrencyUnit.rial => 'ریال',
  };
}

/// Groups a base-10 digit string every 3 places from the right with the
/// Persian thousands separator.
String _groupThousands(String digits) {
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i != 0 && (digits.length - i) % 3 == 0) {
      buffer.write(_thousandsSeparator);
    }
    buffer.write(digits[i]);
  }
  return buffer.toString();
}
