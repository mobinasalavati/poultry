import '../../../core/date/day_key.dart';
import '../../../core/messages.dart';
import '../../../core/validation.dart';
import 'sale_models.dart';

/// Checks a sale draft on its own. Whether the birds fit the stock is the
/// data layer's job (`ensureStockNotNegative`), because it needs the logs.
ValidationResult validateSaleDraft(
  SaleDraft draft, {
  required DateTime arrivalDate,
  required DateTime today,
}) {
  final errors = <String>[];
  if (draft.birds <= 0) errors.add(CoreMessages.errorSaleBirdsInvalid);
  if (draft.totalAmount.value <= 0) {
    errors.add(CoreMessages.errorSaleAmountInvalid);
  }
  final weight = draft.totalWeightKg;
  if (weight != null && weight <= 0) {
    errors.add(CoreMessages.errorSaleWeightInvalid);
  }
  final day = utcDayKey(draft.date);
  if (day.isBefore(utcDayKey(arrivalDate))) {
    errors.add(CoreMessages.errorSaleBeforeArrival);
  }
  if (day.isAfter(utcDayKey(today))) {
    errors.add(CoreMessages.errorSaleInFuture);
  }
  final due = draft.dueDate;
  if (due != null && utcDayKey(due).isBefore(day)) {
    errors.add(CoreMessages.errorSaleDueBeforeSale);
  }
  return errors.isEmpty
      ? const ValidationResult.valid()
      : ValidationResult.invalid(errors);
}
