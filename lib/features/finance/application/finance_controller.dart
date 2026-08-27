import '../../../core/money/money.dart';
import '../../../core/money/money_format.dart' as money_format;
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

  String formatMoney(MoneyRial amount, CurrencyUnit unit) =>
      money_format.formatMoney(amount, unit);
}
