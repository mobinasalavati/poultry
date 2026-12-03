import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/features/finance/domain/finance_models.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';

FinancialEntry entry({
  EntrySettlementState state = EntrySettlementState.unreviewed,
  MoneyRial settled = const MoneyRial(0),
  String? counterpartyId,
  DateTime? dueDate,
}) => FinancialEntry(
  id: 'e1',
  flockId: const FlockId('f1'),
  category: 'sale',
  amount: const MoneyRial(1000),
  direction: FinanceDirection.income,
  entryDate: DateTime.utc(2026, 1, 1),
  paymentMethod: PaymentMethod.cash,
  settlementState: state,
  settled: settled,
  counterpartyId: counterpartyId,
  dueDate: dueDate,
);

void main() {
  test('remaining is null for an unreviewed entry and amount minus settled '
      'for a tracked one', () {
    expect(entry().remaining, isNull);
    expect(
      entry(
        state: EntrySettlementState.tracked,
        settled: const MoneyRial(300),
      ).remaining,
      const MoneyRial(700),
    );
  });

  test('equality includes the new fields', () {
    expect(entry(), entry());
    expect(entry(counterpartyId: 'c1') == entry(), isFalse);
    expect(
      entry(dueDate: DateTime.utc(2026, 2, 1)) == entry(),
      isFalse,
    );
    expect(
      entry(settled: const MoneyRial(5)) == entry(),
      isFalse,
    );
    expect(
      entry(state: EntrySettlementState.tracked) == entry(),
      isFalse,
    );
  });

  test('a draft needs no payment method', () {
    final draft = FinancialEntryDraft(
      flockId: const FlockId('f1'),
      category: 'feed',
      amount: const MoneyRial(1),
      direction: FinanceDirection.expense,
      entryDate: DateTime.utc(2026, 1, 1),
    );
    expect(draft.paymentMethod, isNull);
    expect(draft.settlement, isNull);
  });
}
