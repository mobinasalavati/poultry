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
    final persianValue = value.split('').map((character) {
      const latin = '0123456789';
      const persian = '۰۱۲۳۴۵۶۷۸۹';
      final index = latin.indexOf(character);
      return index < 0 ? character : persian[index];
    }).join();
    return '$persianValue ${unit == CurrencyUnit.toman ? 'تومان' : 'ریال'}';
  }
}
