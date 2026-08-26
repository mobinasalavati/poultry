import '../../../core/format/persian_numerals.dart';
import '../../../core/money/money.dart';
import '../data/finance_repository.dart';
import '../domain/finance_models.dart';
import '../../flocks/domain/flock_models.dart';

final class FinanceController {
  const FinanceController(this.repository);

  final FinanceRepository repository;

  Future<void> saveFinancialEntry(FinancialEntryDraft draft) =>
      repository.save(draft);

  Stream<FinanceSummary> watchFinanceSummary(FlockId flockId) =>
      repository.watchSummary(flockId);

  String formatMoney(MoneyRial amount, CurrencyUnit unit) {
    final value = rialToDisplay(amount, unit).toString();
    final persianValue = toPersianDigits(value);
    return '$persianValue ${unit == CurrencyUnit.toman ? 'تومان' : 'ریال'}';
  }
}
