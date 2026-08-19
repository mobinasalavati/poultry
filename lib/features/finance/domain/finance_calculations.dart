import '../../../core/money/money.dart';

MoneyRial profit({
  required MoneyRial income,
  required MoneyRial expenses,
}) {
  return income - expenses;
}

double? costPerKg({
  required MoneyRial expenses,
  required double? soldKg,
}) {
  if (soldKg == null || soldKg <= 0) {
    return null;
  }
  return expenses.value / soldKg;
}

double? costPerBird({
  required MoneyRial expenses,
  required int? soldBirds,
}) {
  if (soldBirds == null || soldBirds <= 0) {
    return null;
  }
  return expenses.value / soldBirds;
}
