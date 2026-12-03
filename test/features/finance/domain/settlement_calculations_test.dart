import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/messages.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/features/finance/domain/finance_models.dart';
import 'package:poultryfarm/features/finance/domain/settlement_calculations.dart';
import 'package:poultryfarm/features/finance/domain/settlement_models.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';

OpenDeal openDeal(
  String id, {
  required int remaining,
  DateTime? due,
  DateTime? day,
  FinanceDirection direction = FinanceDirection.income,
}) => OpenDeal(
  entry: FinancialEntry(
    id: id,
    flockId: const FlockId('f1'),
    category: 'sale',
    amount: MoneyRial(remaining),
    direction: direction,
    entryDate: day ?? DateTime.utc(2026, 1, 1),
    paymentMethod: PaymentMethod.credit,
    dueDate: due,
    counterpartyId: 'c1',
    settlementState: EntrySettlementState.tracked,
  ),
  farmName: 'farm',
  flockName: 'flock',
  remaining: MoneyRial(remaining),
);

SettlementDraft draft({
  required int amount,
  required Map<String, int> shares,
  DateTime? date,
}) => SettlementDraft(
  direction: SettlementDirection.receipt,
  counterpartyId: 'c1',
  date: date ?? DateTime.utc(2026, 1, 20),
  amount: MoneyRial(amount),
  method: SettlementMethod.cash,
  allocations: [
    for (final e in shares.entries)
      SettlementAllocationDraft(entryId: e.key, amount: MoneyRial(e.value)),
  ],
);

Map<String, OpenDeal> byId(List<OpenDeal> deals) => {
  for (final d in deals) d.entry.id: d,
};

void main() {
  final today = DateTime.utc(2026, 2, 1);

  group('suggestAllocations', () {
    test('suggests the oldest due date first and fills each deal to its '
        'remaining', () {
      final suggestion = suggestAllocations(
        amount: const MoneyRial(100),
        deals: [
          openDeal('A', remaining: 40, due: DateTime.utc(2026, 1, 10)),
          openDeal('B', remaining: 50, due: DateTime.utc(2026, 1, 5)),
          openDeal('C', remaining: 30),
        ],
      );
      expect(
        suggestion.allocations.map((a) => (a.entryId, a.amount.value)).toList(),
        [('B', 50), ('A', 40), ('C', 10)],
      );
      expect(suggestion.unallocated.value, 0);
    });

    test('deals without a due date come after deals with one, then by deal '
        'date, then by id', () {
      final suggestion = suggestAllocations(
        amount: const MoneyRial(1000),
        deals: [
          openDeal('z', remaining: 1, day: DateTime.utc(2026, 1, 3)),
          openDeal('b', remaining: 1, day: DateTime.utc(2026, 1, 2)),
          openDeal('a', remaining: 1, day: DateTime.utc(2026, 1, 2)),
          openDeal('d', remaining: 1, due: DateTime.utc(2026, 3, 1)),
        ],
      );
      expect(
        suggestion.allocations.map((a) => a.entryId).toList(),
        ['d', 'a', 'b', 'z'],
      );
    });

    test('an amount above the total remaining leaves the rest unallocated', () {
      final suggestion = suggestAllocations(
        amount: const MoneyRial(500),
        deals: [openDeal('A', remaining: 40), openDeal('B', remaining: 60)],
      );
      expect(suggestion.unallocated.value, 400);
      expect(
        suggestion.allocations.fold<int>(0, (s, a) => s + a.amount.value),
        100,
      );
    });

    test('every share is a whole rial, the shares add up exactly and a deal '
        'that would get zero gets no share', () {
      final suggestion = suggestAllocations(
        amount: const MoneyRial(1),
        deals: [
          openDeal('A', remaining: 7, due: DateTime.utc(2026, 1, 1)),
          openDeal('B', remaining: 7, due: DateTime.utc(2026, 1, 2)),
          openDeal('C', remaining: 7, due: DateTime.utc(2026, 1, 3)),
        ],
      );
      expect(suggestion.allocations.length, 1);
      expect(suggestion.allocations.single.entryId, 'A');
      expect(suggestion.allocations.single.amount.value, 1);
      expect(suggestion.unallocated.value, 0);
    });
  });

  group('validateSettlementDraft', () {
    final deals = byId([
      openDeal('A', remaining: 50, day: DateTime.utc(2026, 1, 10)),
      openDeal('B', remaining: 30, day: DateTime.utc(2026, 1, 12)),
    ]);

    test('rejects shares that do not add up to the amount', () {
      expect(
        validateSettlementDraft(
          draft(amount: 100, shares: {'A': 50, 'B': 30}),
          deals: deals,
          today: today,
        ),
        CoreMessages.errorSettlementSharesMismatch,
      );
    });

    test('rejects a zero share', () {
      expect(
        validateSettlementDraft(
          draft(amount: 50, shares: {'A': 50, 'B': 0}),
          deals: deals,
          today: today,
        ),
        CoreMessages.errorSettlementAmountInvalid,
      );
    });

    test('rejects a share above its remaining', () {
      expect(
        validateSettlementDraft(
          draft(amount: 60, shares: {'A': 60}),
          deals: deals,
          today: today,
        ),
        CoreMessages.errorSettlementOverRemaining,
      );
    });

    test('rejects a future date', () {
      expect(
        validateSettlementDraft(
          draft(amount: 10, shares: {'A': 10}, date: DateTime.utc(2026, 2, 2)),
          deals: deals,
          today: today,
        ),
        CoreMessages.errorSettlementInFuture,
      );
    });

    test('rejects a date before the deal', () {
      expect(
        validateSettlementDraft(
          draft(amount: 10, shares: {'B': 10}, date: DateTime.utc(2026, 1, 11)),
          deals: deals,
          today: today,
        ),
        CoreMessages.errorSettlementBeforeDeal,
      );
    });

    test('accepts shares that add up and respect every remaining', () {
      expect(
        validateSettlementDraft(
          draft(amount: 80, shares: {'A': 50, 'B': 30}),
          deals: deals,
          today: today,
        ),
        isNull,
      );
    });

    test('accepts today even when the clock passes a local midnight', () {
      expect(
        validateSettlementDraft(
          draft(amount: 10, shares: {'A': 10}, date: DateTime.utc(2026, 2, 1)),
          deals: deals,
          today: DateTime(2026, 2, 1),
        ),
        isNull,
      );
    });
  });
}
