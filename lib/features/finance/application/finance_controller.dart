import '../data/finance_repository.dart';
import '../domain/finance_models.dart';
import '../../flocks/domain/flock_models.dart';

final class FinanceController {
  const FinanceController(this.repository);

  final FinanceRepository repository;

  Future<void> saveFinancialEntry(FinancialEntryDraft draft) =>
      repository.save(draft);

  Future<void> saveAllFinancialEntries(List<FinancialEntryDraft> drafts) =>
      repository.saveAll(drafts);

  Future<void> updateFinancialEntry(String id, FinancialEntryDraft draft) =>
      repository.update(id, draft);

  Stream<FinanceSummary> watchFinanceSummary(FlockId flockId) =>
      repository.watchSummary(flockId);

  Stream<List<FinancialEntry>> watchEntries(FlockId flockId) =>
      repository.watchEntries(flockId);

  Future<void> deleteEntry(String id) => repository.delete(id);
}
