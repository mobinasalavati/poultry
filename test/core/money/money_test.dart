import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/money/money.dart';

void main() {
  test('converts entered toman to canonical rial', () {
    expect(
      displayToRial(amount: 1250, unit: CurrencyUnit.toman).value,
      12500,
    );
  });

  test('leaves entered rial unchanged', () {
    expect(displayToRial(amount: 1250, unit: CurrencyUnit.rial).value, 1250);
  });

  test('converts canonical rial for display', () {
    expect(rialToDisplay(const MoneyRial(12500), CurrencyUnit.toman), 1250);
    expect(rialToDisplay(const MoneyRial(1250), CurrencyUnit.rial), 1250);
  });
}
