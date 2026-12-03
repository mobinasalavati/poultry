import '../../../core/date/day_key.dart';
import '../data/finance_repository.dart';
import '../domain/finance_models.dart';
import '../../flocks/domain/flock_models.dart';

final class FinanceController {
  const FinanceController(this.repository);

  final FinanceRepository repository;

  /// Every date a person picks is a calendar day (a Jalali pick is local
  /// midnight; see `calendarDay`), so it is normalised here before a draft
  /// reaches the repository. A draft whose dates already are day keys passes
  /// through untouched.
  FinancialEntryDraft _normalize(FinancialEntryDraft draft) {
    final entryDate = calendarDay(draft.entryDate);
    final dueDate = draft.dueDate == null ? null : calendarDay(draft.dueDate!);
    if (entryDate == draft.entryDate && dueDate == draft.dueDate) return draft;
    return FinancialEntryDraft(
      flockId: draft.flockId,
      category: draft.category,
      item: draft.item,
      amount: draft.amount,
      direction: draft.direction,
      entryDate: entryDate,
      paymentMethod: draft.paymentMethod,
      dueDate: dueDate,
      note: draft.note,
      settlement: draft.settlement,
    );
  }

  Future<void> saveFinancialEntry(FinancialEntryDraft draft) =>
      repository.save(_normalize(draft));

  Future<void> saveAllFinancialEntries(List<FinancialEntryDraft> drafts) =>
      repository.saveAll([for (final draft in drafts) _normalize(draft)]);

  Future<void> updateFinancialEntry(String id, FinancialEntryDraft draft) =>
      repository.update(id, _normalize(draft));

  Stream<FinanceSummary> watchFinanceSummary(FlockId flockId) =>
      repository.watchSummary(flockId);

  Stream<List<FinancialEntry>> watchEntries(FlockId flockId) =>
      repository.watchEntries(flockId);

  Future<void> deleteEntry(String id) => repository.delete(id);
}
