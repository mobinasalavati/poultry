enum CurrencyUnit { toman, rial }

final class MoneyRial {
  const MoneyRial(this.value);

  final int value;

  MoneyRial operator +(MoneyRial other) => MoneyRial(value + other.value);

  MoneyRial operator -(MoneyRial other) => MoneyRial(value - other.value);

  @override
  bool operator ==(Object other) => other is MoneyRial && other.value == value;

  @override
  int get hashCode => value.hashCode;
}

MoneyRial displayToRial({required int amount, required CurrencyUnit unit}) {
  return MoneyRial(
    switch (unit) {
      CurrencyUnit.toman => amount * 10,
      CurrencyUnit.rial => amount,
    },
  );
}

int rialToDisplay(MoneyRial amount, CurrencyUnit unit) {
  return switch (unit) {
    CurrencyUnit.toman => amount.value ~/ 10,
    CurrencyUnit.rial => amount.value,
  };
}
