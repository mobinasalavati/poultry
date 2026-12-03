import '../../../core/date/day_key.dart';
import '../../finance/domain/finance_models.dart';
import '../../flocks/domain/flock_models.dart';
import '../data/sales_repository.dart';
import '../data/stock_repository.dart';
import '../domain/sale_models.dart';

final class SalesController {
  const SalesController(this.repository, this.stock);

  final SalesRepository repository;
  final StockRepository stock;

  Stream<List<Sale>> watchSales(FlockId flockId) =>
      repository.watchFor(flockId);

  Stream<int> watchSoldBirds(FlockId flockId) => stock.watchSoldBirds(flockId);

  Future<int> liveBirds(FlockId flockId) => stock.liveBirds(flockId);

  Future<List<FinancialEntry>> adoptableIncome(FlockId flockId) =>
      repository.adoptableIncomeFor(flockId);

  /// Creates a sale, or updates [editingId]. The picked date becomes a
  /// calendar day first (a Jalali pick is local midnight; see `calendarDay`).
  /// Repository `ArgumentError` / `StateError` propagate unchanged so the
  /// screen can show their Persian message.
  Future<void> save(SaleDraft draft, {String? editingId}) async {
    final normalized = SaleDraft(
      flockId: draft.flockId,
      date: calendarDay(draft.date),
      birds: draft.birds,
      totalWeightKg: draft.totalWeightKg,
      totalAmount: draft.totalAmount,
      note: draft.note,
      adoptEntryId: draft.adoptEntryId,
      settlement: draft.settlement,
      dueDate: draft.dueDate == null ? null : calendarDay(draft.dueDate!),
    );
    if (editingId == null) {
      await repository.create(normalized);
    } else {
      await repository.update(editingId, normalized);
    }
  }

  Future<void> delete(String saleId) => repository.delete(saleId);
}
