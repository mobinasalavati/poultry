import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/core/money/money_format.dart';

void main() {
  group('formatMoney', () {
    test('formats toman with Persian digits and thousands separator', () {
      expect(
        formatMoney(const MoneyRial(500000), CurrencyUnit.toman),
        '۵۰٬۰۰۰ تومان',
      );
    });

    test('formats rial without unit conversion', () {
      expect(
        formatMoney(const MoneyRial(500000), CurrencyUnit.rial),
        '۵۰۰٬۰۰۰ ریال',
      );
    });

    test('renders zero as the digit, a space, and the unit word', () {
      expect(formatMoney(const MoneyRial(0), CurrencyUnit.toman), '۰ تومان');
    });

    test('renders a loss with a plain ASCII "-" before the digits', () {
      // Deliberate choice (plan 008 controller ruling): sign-before-digits,
      // plain ASCII '-', NO bidi control characters.
      expect(
        formatMoney(const MoneyRial(-500000), CurrencyUnit.toman),
        '-۵۰٬۰۰۰ تومان',
      );
    });

    test('truncates when converting rial to toman', () {
      // Intended behaviour is truncation, matching rialToDisplay: 125 ~/ 10 == 12.
      expect(formatMoney(const MoneyRial(125), CurrencyUnit.toman), '۱۲ تومان');
    });
  });

  group('currencyLabel', () {
    test('returns the Persian unit name', () {
      expect(currencyLabel(CurrencyUnit.toman), 'تومان');
      expect(currencyLabel(CurrencyUnit.rial), 'ریال');
    });
  });
}
