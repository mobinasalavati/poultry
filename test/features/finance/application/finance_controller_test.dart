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

  test('formats canonical rial in selected display unit', () {
    final controller = FinanceController(_FakeFinanceRepository());

    expect(controller.formatMoney(const MoneyRial(12500), CurrencyUnit.toman), '۱٬۲۵۰ تومان');
    expect(controller.formatMoney(const MoneyRial(12500), CurrencyUnit.rial), '۱۲٬۵۰۰ ریال');
  });
}

final class _FakeFinanceRepository implements FinanceRepository {
  FinancialEntryDraft? saved;

  @override
  Future<void> save(FinancialEntryDraft draft) async => saved = draft;

  @override
  Stream<FinanceSummary> watchSummary(FlockId flockId, {DateTime? start, DateTime? end}) => Stream.value(
        const FinanceSummary(
          totalExpenses: MoneyRial(0),
          totalIncome: MoneyRial(0),
        ),
      );
}
