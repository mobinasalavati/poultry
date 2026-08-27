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
}
