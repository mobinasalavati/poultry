import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/messages.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/features/finance/application/settlement_controller.dart';
import 'package:poultryfarm/features/finance/data/settlement_repository.dart';
import 'package:poultryfarm/features/finance/domain/finance_models.dart';
import 'package:poultryfarm/features/finance/domain/settlement_models.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';

final class _FakeRepository implements SettlementRepository {
  SettlementDraft? created;
  SettlementDraft? updated;
  DateTime? legacyPaidOn;
  DateTime? legacyDueDate;
  String? includingSettlementId;
  var calls = 0;
  List<OpenDeal> deals = [];

  @override
  Future<Settlement> create(SettlementDraft draft) async {
    calls++;
    created = draft;
    return Settlement(
      id: 's1',
      direction: draft.direction,
      counterpartyId: draft.counterpartyId,
      date: draft.date,
      amount: draft.amount,
      method: draft.method,
      allocations: const [],
    );
  }

  @override
  Future<void> update(String settlementId, SettlementDraft draft) async {
    calls++;
    updated = draft;
  }

  @override
  Future<void> delete(String settlementId) async {}

  @override
  Stream<List<Settlement>> watchFor(String counterpartyId) =>
      const Stream.empty();

  @override
  Future<List<OpenDeal>> openDealsFor(
    String counterpartyId,
    SettlementDirection direction, {
    String? includingSettlementId,
  }) async {
    this.includingSettlementId = includingSettlementId;
    return deals;
  }

  @override
  Future<void> settleLegacyEntry(
    String entryId,
    DealSettlement settlement, {
    DateTime? paidOn,
    DateTime? dueDate,
  }) async {
    calls++;
    legacyPaidOn = paidOn;
    legacyDueDate = dueDate;
  }
}

OpenDeal _deal(String id, int remaining) => OpenDeal(
  entry: FinancialEntry(
    id: id,
    flockId: const FlockId('f'),
    category: 'sale',
    amount: MoneyRial(remaining),
    direction: FinanceDirection.income,
    entryDate: DateTime.utc(2026, 1, 1),
    paymentMethod: PaymentMethod.credit,
    counterpartyId: 'c1',
    settlementState: EntrySettlementState.tracked,
  ),
  farmName: 'm',
  flockName: 'g',
  remaining: MoneyRial(remaining),
);

SettlementDraft _draft({
  DateTime? date,
  int amount = 10,
  Map<String, int>? shares,
}) => SettlementDraft(
  direction: SettlementDirection.receipt,
  counterpartyId: 'c1',
  date: date ?? DateTime.utc(2026, 1, 20),
  amount: MoneyRial(amount),
  method: SettlementMethod.cash,
  allocations: [
    for (final e in (shares ?? {'d1': amount}).entries)
      SettlementAllocationDraft(entryId: e.key, amount: MoneyRial(e.value)),
  ],
);

void main() {
  late _FakeRepository repository;
  late SettlementController controller;

  setUp(() {
    repository = _FakeRepository()..deals = [_deal('d1', 100)];
    controller = SettlementController(
      repository,
      now: () => DateTime(2026, 2, 1, 9),
    );
  });

  test('a picked local-midnight date lands on the picked calendar day',
      () async {
    await controller.create(_draft(date: DateTime(2026, 1, 20)));
    expect(repository.created!.date, DateTime.utc(2026, 1, 20));
    await controller.update('s1', _draft(date: DateTime(2026, 1, 21)));
    expect(repository.updated!.date, DateTime.utc(2026, 1, 21));
  });

  test('paidOn and dueDate go through calendarDay too', () async {
    await controller.settleLegacyEntry(
      'e1',
      const DealSettlement(paid: MoneyRial(1)),
      paidOn: DateTime(2026, 1, 20),
      dueDate: DateTime(2026, 3, 5),
    );
    expect(repository.legacyPaidOn, DateTime.utc(2026, 1, 20));
    expect(repository.legacyDueDate, DateTime.utc(2026, 3, 5));
  });

  test('validation runs before the repository is called', () async {
    await expectLater(
      controller.create(_draft(amount: 500)),
      throwsA(
        isA<StateError>().having(
          (e) => e.message,
          'message',
          CoreMessages.errorSettlementOverRemaining,
        ),
      ),
    );
    expect(repository.calls, 0);
  });

  test('an update loads the open deals as if the document did not exist',
      () async {
    await controller.update('s9', _draft());
    expect(repository.includingSettlementId, 's9');
    expect(repository.calls, 1);
  });
}
