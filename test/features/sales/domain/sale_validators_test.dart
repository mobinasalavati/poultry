import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/messages.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';
import 'package:poultryfarm/features/sales/domain/sale_models.dart';
import 'package:poultryfarm/features/sales/domain/sale_validators.dart';

final arrival = DateTime.utc(2026, 12, 1);
final today = DateTime.utc(2026, 12, 10);

SaleDraft draft({
  int birds = 10,
  double? weight,
  int amount = 1000,
  DateTime? date,
  String? note,
}) => SaleDraft(
  flockId: const FlockId('f1'),
  date: date ?? DateTime.utc(2026, 12, 5),
  birds: birds,
  totalWeightKg: weight,
  totalAmount: MoneyRial(amount),
  note: note,
);

List<String> errorsOf(SaleDraft d) =>
    validateSaleDraft(d, arrivalDate: arrival, today: today).errors;

void main() {
  test('a minimal draft (no weight, no note) is valid', () {
    expect(
      validateSaleDraft(draft(), arrivalDate: arrival, today: today).isValid,
      isTrue,
    );
  });

  test('zero or negative birds are invalid', () {
    expect(errorsOf(draft(birds: 0)), [CoreMessages.errorSaleBirdsInvalid]);
    expect(errorsOf(draft(birds: -3)), [CoreMessages.errorSaleBirdsInvalid]);
  });

  test('a zero amount is invalid', () {
    expect(errorsOf(draft(amount: 0)), [CoreMessages.errorSaleAmountInvalid]);
  });

  test('zero or negative weight is invalid, a null weight is fine', () {
    expect(errorsOf(draft(weight: 0)), [CoreMessages.errorSaleWeightInvalid]);
    expect(errorsOf(draft(weight: -1)), [CoreMessages.errorSaleWeightInvalid]);
    expect(errorsOf(draft(weight: 1850.5)), isEmpty);
  });

  test('a date before the arrival day is invalid, the arrival day is not', () {
    expect(errorsOf(draft(date: DateTime.utc(2026, 11, 30))), [
      CoreMessages.errorSaleBeforeArrival,
    ]);
    expect(errorsOf(draft(date: arrival)), isEmpty);
  });

  test('a date after today is invalid, today is not', () {
    expect(errorsOf(draft(date: DateTime.utc(2026, 12, 11))), [
      CoreMessages.errorSaleInFuture,
    ]);
    expect(errorsOf(draft(date: today)), isEmpty);
  });

  test('a due date before the sale date is invalid, the same day is not', () {
    expect(
      errorsOf(
        SaleDraft(
          flockId: const FlockId('f1'),
          date: DateTime.utc(2026, 12, 5),
          birds: 10,
          totalAmount: const MoneyRial(1000),
          dueDate: DateTime.utc(2026, 12, 4),
        ),
      ),
      [CoreMessages.errorSaleDueBeforeSale],
    );
    expect(
      errorsOf(
        SaleDraft(
          flockId: const FlockId('f1'),
          date: DateTime.utc(2026, 12, 5),
          birds: 10,
          totalAmount: const MoneyRial(1000),
          dueDate: DateTime.utc(2026, 12, 5),
        ),
      ),
      isEmpty,
    );
  });
}
