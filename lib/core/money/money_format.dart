import '../format/persian_numerals.dart';
import 'money.dart';

/// Renders a canonical-rial amount in the farmer's selected display unit,
/// with Persian digits, thousands separators, and the unit name.
///
/// e.g. formatMoney(MoneyRial(500000), CurrencyUnit.toman) == '۵۰,۰۰۰ تومان'
String formatMoney(MoneyRial amount, CurrencyUnit unit) {
  final displayValue = rialToDisplay(amount, unit);
  final digits = groupThousandsDigits(displayValue.abs().toString());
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
