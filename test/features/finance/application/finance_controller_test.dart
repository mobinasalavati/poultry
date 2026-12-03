import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/features/finance/application/finance_controller.dart';
import 'package:poultryfarm/features/finance/data/finance_repository.dart';
import 'package:poultryfarm/features/finance/domain/finance_models.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';

void main() {
  test('saves a financial entry through the repository', () async {
    final repository = _FakeFinanceRepository();
    final controller = FinanceController(repository);
    final draft = FinancialEntryDraft(
      flockId: const FlockId('flock-1'),
      category: 'دان',
      amount: const MoneyRial(12500),
      direction: FinanceDirection.expense,
      entryDate: DateTime.utc(2026, 1, 2),
      paymentMethod: PaymentMethod.cash,
    );

    await controller.saveFinancialEntry(draft);

    expect(repository.saved, same(draft));
  });

  test('saves a batch of financial entries through the repository', () async {
    final repository = _FakeFinanceRepository();
    final controller = FinanceController(repository);
    final drafts = [
      FinancialEntryDraft(
        flockId: const FlockId('flock-1'),
        category: 'خوراک دام',
        amount: const MoneyRial(1000),
        direction: FinanceDirection.expense,
        entryDate: DateTime.utc(2026, 1, 2),
        paymentMethod: PaymentMethod.cash,
      ),
      FinancialEntryDraft(
        flockId: const FlockId('flock-1'),
        category: 'خوراک دام',
        amount: const MoneyRial(2000),
        direction: FinanceDirection.expense,
        entryDate: DateTime.utc(2026, 1, 3),
        paymentMethod: PaymentMethod.cash,
      ),
    ];

    await controller.saveAllFinancialEntries(drafts);

    expect(repository.savedAll, orderedEquals(drafts));
  });

  test('updates a financial entry through the repository', () async {
    final repository = _FakeFinanceRepository();
    final controller = FinanceController(repository);
    final draft = FinancialEntryDraft(
      flockId: const FlockId('flock-1'),
      category: 'دان',
      amount: const MoneyRial(2000),
      direction: FinanceDirection.expense,
      entryDate: DateTime.utc(2026, 1, 2),
      paymentMethod: PaymentMethod.cash,
    );

    await controller.updateFinancialEntry('entry-1', draft);

    expect(repository.updatedId, 'entry-1');
    expect(repository.updated, same(draft));
  });
}

final class _FakeFinanceRepository implements FinanceRepository {
  FinancialEntryDraft? saved;
  List<FinancialEntryDraft>? savedAll;
  String? updatedId;
  FinancialEntryDraft? updated;

  @override
  Future<void> save(FinancialEntryDraft draft) async => saved = draft;

  @override
  Future<void> saveAll(List<FinancialEntryDraft> drafts) async {
    savedAll = drafts;
  }

  @override
  Future<void> update(String id, FinancialEntryDraft draft) async {
    updatedId = id;
    updated = draft;
  }

  @override
  Stream<FinanceSummary> watchSummary(FlockId flockId, {DateTime? start, DateTime? end}) => Stream.value(
        const FinanceSummary(
          totalExpenses: MoneyRial(0),
          totalIncome: MoneyRial(0),
        ),
      );

  @override
  Stream<List<FinancialEntry>> watchEntries(FlockId flockId) => Stream.value(const []);

  @override
  Future<void> delete(String id) async {}
}
