import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/features/finance/domain/finance_calculations.dart';

void main() {
  test('calculates profit when income is below expenses', () {
    expect(
      profit(
        income: const MoneyRial(900),
        expenses: const MoneyRial(1000),
      ).value,
      -100,
    );
  });

  test('returns null for cost per kilogram without sold weight', () {
    expect(costPerKg(expenses: const MoneyRial(1000), soldKg: null), isNull);
    expect(costPerKg(expenses: const MoneyRial(1000), soldKg: 0), isNull);
  });

  test('returns null for cost per bird without sold birds', () {
    expect(costPerBird(expenses: const MoneyRial(1000), soldBirds: null), isNull);
    expect(costPerBird(expenses: const MoneyRial(1000), soldBirds: 0), isNull);
  });

  test('calculates cost metrics with positive denominators', () {
    expect(costPerKg(expenses: const MoneyRial(1000), soldKg: 2), 500);
    expect(costPerBird(expenses: const MoneyRial(1000), soldBirds: 4), 250);
  });
}
