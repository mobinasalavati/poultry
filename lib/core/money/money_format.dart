import '../format/persian_numerals.dart';
import 'money.dart';

/// Renders a canonical-rial amount in the farmer's selected display unit,
/// as an unsigned magnitude with Persian digits, separators, and the unit name.
/// Callers identify direction or a negative net result with labels and colors;
/// the source amount and all monetary arithmetic retain their actual signs.
///
/// e.g. formatMoney(MoneyRial(500000), CurrencyUnit.toman) == '۵۰,۰۰۰ تومان'
String formatMoney(MoneyRial amount, CurrencyUnit unit) {
  final displayValue = rialToDisplay(amount, unit);
  final digits = groupThousandsDigits(displayValue.abs().toString());
  return '${toPersianDigits(digits)} ${currencyLabel(unit)}';
}

/// The unit's Persian name, for input labels: 'تومان' or 'ریال'.
String currencyLabel(CurrencyUnit unit) {
  return switch (unit) {
    CurrencyUnit.toman => 'تومان',
    CurrencyUnit.rial => 'ریال',
  };
}
