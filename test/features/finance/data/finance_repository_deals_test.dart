import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/database/app_database.dart' as db;
import 'package:poultryfarm/core/messages.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/features/finance/data/counterparty_repository.dart';
import 'package:poultryfarm/features/finance/data/finance_repository.dart';
import 'package:poultryfarm/features/finance/domain/finance_models.dart';
import 'package:poultryfarm/features/finance/domain/settlement_models.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';

import '../../../support/database.dart';
import '../../../support/ledger_seed.dart';

void main() {
  late db.AppDatabase database;
  late DriftFinanceRepository repository;
  late DriftCounterpartyRepository people;
  late String c1;
  late String c2;
  const flockId = FlockId('flock-1');

  setUp(() async {
    database = newTestDatabase();
    addTearDown(database.close);
    repository = DriftFinanceRepository(database);
    people = DriftCounterpartyRepository(database);
    await seedActiveFlock(database);
    c1 = (await people.create(const CounterpartyDraft(name: 'الف'))).id;
    c2 = (await people.create(const CounterpartyDraft(name: 'ب'))).id;
  });

  FinancialEntryDraft draft({
    int amount = 100,
    FinanceDirection direction = FinanceDirection.income,
    DealSettlement? settlement,
    DateTime? entryDate,
    DateTime? dueDate,
  }) => FinancialEntryDraft(
    flockId: flockId,
    category: 'فروش',
    amount: MoneyRial(amount),
    direction: direction,
    entryDate: entryDate ?? DateTime.utc(2026, 1, 10),
    dueDate: dueDate,
    settlement: settlement,
  );

  Future<List<db.FinancialEntry>> entries() =>
      database.select(database.financialEntries).get();
  Future<List<db.Settlement>> documents() =>
      database.select(database.settlements).get();
  Future<List<db.SettlementAllocation>> shares() =>
      database.select(database.settlementAllocations).get();

  Future<String> createDeal(FinancialEntryDraft d) async {
    await repository.save(d);
    return (await entries()).last.id;
  }

  Future<void> expectRejected(
    Future<Object?> Function() action,
    String message,
  ) async {
    final before = (
      (await entries()).length,
      (await documents()).length,
      (await shares()).length,
    );
    await expectLater(
      action(),
      throwsA(
        isA<StateError>().having((e) => e.message, 'message', message),
      ),
    );
    expect((
      (await entries()).length,
      (await documents()).length,
      (await shares()).length,
    ), before);
  }

  group('creating a deal', () {
    test('a cash-in-full draft writes a tracked entry, one origin document '
        'and one allocation of the whole amount', () async {
      await repository.save(
        draft(settlement: const DealSettlement(paid: MoneyRial(100))),
      );
      final entry = (await entries()).single;
      expect(entry.settlementState, 'tracked');
      expect(entry.paymentMethod, 'cash');
      final doc = (await documents()).single;
      expect(doc.originEntryId, entry.id);
      expect(doc.direction, 'receipt');
      expect(doc.amountRial, 100);
      expect(doc.counterpartyId, isNull);
      expect(doc.settledOn.toUtc(), DateTime.utc(2026, 1, 10));
      final share = (await shares()).single;
      expect(share.financialEntryId, entry.id);
      expect(share.amountRial, 100);
    });

    test('a credit draft with a counterparty writes a tracked entry and no '
        'document', () async {
      await repository.save(
        draft(
          settlement: DealSettlement(
            counterpartyId: c1,
            paid: const MoneyRial(0),
          ),
          dueDate: DateTime.utc(2026, 2, 1),
        ),
      );
      final entry = (await entries()).single;
      expect(entry.settlementState, 'tracked');
      expect(entry.counterpartyId, c1);
      expect(entry.paymentMethod, 'credit');
      expect(entry.dueDate!.toUtc(), DateTime.utc(2026, 2, 1));
      expect(await documents(), isEmpty);
    });

    test('a partial draft writes a document for the paid part and the entry '
        'shows the remaining', () async {
      await repository.save(
        draft(
          settlement: DealSettlement(
            counterpartyId: c1,
            paid: const MoneyRial(30),
            method: SettlementMethod.transfer,
          ),
        ),
      );
      final listed = (await repository.watchEntries(flockId).first).single;
      expect(listed.settled.value, 30);
      expect(listed.remaining!.value, 70);
      expect((await documents()).single.method, 'transfer');
    });

    test('a draft without settlement is saved unreviewed with no document, '
        'as before', () async {
      await repository.save(draft());
      final entry = (await entries()).single;
      expect(entry.settlementState, 'unreviewed');
      expect(entry.counterpartyId, isNull);
      expect(await documents(), isEmpty);
      expect(
        (await repository.watchEntries(flockId).first).single.remaining,
        isNull,
      );
    });

    test('a zero-amount cash deal writes no document', () async {
      await repository.save(
        draft(
          amount: 0,
          settlement: const DealSettlement(paid: MoneyRial(0)),
        ),
      );
      expect((await entries()).single.settlementState, 'tracked');
      expect(await documents(), isEmpty);
    });

    test('rejections write nothing', () async {
      await expectRejected(
        () => repository.save(
          draft(settlement: const DealSettlement(paid: MoneyRial(101))),
        ),
        CoreMessages.errorInitialPaymentExceedsTotal,
      );
      await expectRejected(
        () => repository.save(
          draft(
            settlement: DealSettlement(
              counterpartyId: c1,
              paid: const MoneyRial(-1),
            ),
          ),
        ),
        CoreMessages.errorInitialPaymentNegative,
      );
      await expectRejected(
        () => repository.save(
          draft(settlement: const DealSettlement(paid: MoneyRial(40))),
        ),
        CoreMessages.errorCounterpartyRequiredForBalance,
      );
      await expectRejected(
        () => repository.save(
          draft(
            settlement: const DealSettlement(
              counterpartyId: 'ghost',
              paid: MoneyRial(0),
            ),
          ),
        ),
        CoreMessages.errorCounterpartyNotFound,
      );
      await people.setArchived(c2, true);
      await expectRejected(
        () => repository.save(
          draft(
            settlement: DealSettlement(
              counterpartyId: c2,
              paid: const MoneyRial(0),
            ),
          ),
        ),
        CoreMessages.errorCounterpartyArchived,
      );
      await expectRejected(
        () => repository.save(
          draft(
            dueDate: DateTime.utc(2026, 1, 9),
            settlement: DealSettlement(
              counterpartyId: c1,
              paid: const MoneyRial(0),
            ),
          ),
        ),
        CoreMessages.errorDealDueBeforeEntry,
      );
    });

    test('saveAll with settlement writes one document per row, all or '
        'nothing', () async {
      await repository.saveAll([
        draft(settlement: const DealSettlement(paid: MoneyRial(100))),
        draft(
          amount: 50,
          settlement: const DealSettlement(paid: MoneyRial(50)),
        ),
      ]);
      expect(await entries(), hasLength(2));
      expect(await documents(), hasLength(2));

      await expectRejected(
        () => repository.saveAll([
          draft(settlement: const DealSettlement(paid: MoneyRial(100))),
          draft(settlement: const DealSettlement(paid: MoneyRial(40))),
        ]),
        CoreMessages.errorCounterpartyRequiredForBalance,
      );
    });
  });

  group('correcting a deal', () {
    test('changing the total of a cash expense changes its paid part with '
        'it', () async {
      final id = await createDeal(
        draft(
          direction: FinanceDirection.expense,
          settlement: const DealSettlement(paid: MoneyRial(100)),
        ),
      );
      await repository.update(
        id,
        draft(direction: FinanceDirection.expense, amount: 150),
      );
      expect((await documents()).single.amountRial, 150);
      expect((await shares()).single.amountRial, 150);
      expect((await documents()).single.direction, 'payment');
    });

    test('changing the total of a partial deal keeps the paid part and '
        'refuses a total below it', () async {
      final id = await createDeal(
        draft(
          settlement: DealSettlement(
            counterpartyId: c1,
            paid: const MoneyRial(40),
          ),
        ),
      );
      await repository.update(id, draft(amount: 150));
      expect((await documents()).single.amountRial, 40);
      await expectRejected(
        () => repository.update(id, draft(amount: 30)),
        CoreMessages.errorSettlementOverRemaining,
      );
      expect((await entries()).single.amountRial, 150);
    });

    test('changing the total of a cash deal to zero removes its origin '
        'document', () async {
      final id = await createDeal(
        draft(settlement: const DealSettlement(paid: MoneyRial(100))),
      );
      await repository.update(id, draft(amount: 0));
      expect(await documents(), isEmpty);
      expect(await shares(), isEmpty);
    });

    test('adding a counterparty later to a cash deal moves its document to '
        'that counterparty', () async {
      final id = await createDeal(
        draft(settlement: const DealSettlement(paid: MoneyRial(100))),
      );
      await repository.update(
        id,
        draft(
          settlement: DealSettlement(
            counterpartyId: c1,
            paid: const MoneyRial(0),
          ),
        ),
      );
      expect((await entries()).single.counterpartyId, c1);
      expect((await documents()).single.counterpartyId, c1);
    });

    test('clearing the counterparty of a deal that still has a balance is '
        'rejected', () async {
      final id = await createDeal(
        draft(
          settlement: DealSettlement(
            counterpartyId: c1,
            paid: const MoneyRial(0),
          ),
        ),
      );
      await expectRejected(
        () => repository.update(
          id,
          draft(settlement: const DealSettlement(paid: MoneyRial(0))),
        ),
        CoreMessages.errorCounterpartyRequiredForBalance,
      );
      expect((await entries()).single.counterpartyId, c1);
    });

    test('update with settlement null keeps the counterparty', () async {
      final id = await createDeal(
        draft(
          settlement: DealSettlement(
            counterpartyId: c1,
            paid: const MoneyRial(0),
          ),
        ),
      );
      await repository.update(id, draft(amount: 120));
      final entry = (await entries()).single;
      expect(entry.counterpartyId, c1);
      expect(entry.amountRial, 120);
    });

    test('an unchanged archived counterparty does not block an update',
        () async {
      final id = await createDeal(
        draft(
          settlement: DealSettlement(
            counterpartyId: c1,
            paid: const MoneyRial(0),
          ),
        ),
      );
      await people.setArchived(c1, true);
      await repository.update(id, draft(amount: 120));
      await repository.update(
        id,
        draft(
          amount: 130,
          settlement: DealSettlement(
            counterpartyId: c1,
            paid: const MoneyRial(0),
          ),
        ),
      );
      expect((await entries()).single.amountRial, 130);
    });

    test('moving a deal to an archived counterparty is rejected', () async {
      final id = await createDeal(
        draft(
          settlement: DealSettlement(
            counterpartyId: c1,
            paid: const MoneyRial(0),
          ),
        ),
      );
      await people.setArchived(c2, true);
      await expectRejected(
        () => repository.update(
          id,
          draft(
            settlement: DealSettlement(
              counterpartyId: c2,
              paid: const MoneyRial(0),
            ),
          ),
        ),
        CoreMessages.errorCounterpartyArchived,
      );
    });

    test('the origin document day moves with the deal; a date after another '
        'settlement is refused', () async {
      final cash = await createDeal(
        draft(settlement: const DealSettlement(paid: MoneyRial(100))),
      );
      await repository.update(cash, draft(entryDate: DateTime.utc(2026, 1, 12)));
      expect(
        (await documents()).single.settledOn.toUtc(),
        DateTime.utc(2026, 1, 12),
      );

      final partial = await createDeal(
        draft(
          settlement: DealSettlement(
            counterpartyId: c1,
            paid: const MoneyRial(40),
          ),
        ),
      );
      await seedAllocation(
        database,
        entryId: partial,
        amountRial: 10,
        date: DateTime.utc(2026, 1, 11),
      );
      await expectRejected(
        () => repository.update(
          partial,
          draft(entryDate: DateTime.utc(2026, 1, 13)),
        ),
        CoreMessages.errorSettlementBeforeDeal,
      );
    });

    test('update refuses changing the counterparty when another document is '
        'allocated', () async {
      final id = await createDeal(
        draft(
          settlement: DealSettlement(
            counterpartyId: c1,
            paid: const MoneyRial(40),
          ),
        ),
      );
      await seedAllocation(database, entryId: id, amountRial: 20);
      await expectRejected(
        () => repository.update(
          id,
          draft(
            settlement: DealSettlement(
              counterpartyId: c2,
              paid: const MoneyRial(0),
            ),
          ),
        ),
        CoreMessages.errorSettlementPartyMismatch,
      );
    });

    test('changing the direction of a tracked entry is rejected and nothing '
        'changes; an unreviewed entry may change it', () async {
      final tracked = await createDeal(
        draft(settlement: const DealSettlement(paid: MoneyRial(100))),
      );
      await expectRejected(
        () => repository.update(
          tracked,
          draft(direction: FinanceDirection.expense),
        ),
        CoreMessages.errorEntryDirectionLocked,
      );
      expect((await entries()).single.direction, 'income');

      final old = await seedDeal(
        database,
        flockId: 'flock-1',
        state: EntrySettlementState.unreviewed,
      );
      await repository.update(old, draft(direction: FinanceDirection.expense));
      expect(
        (await entries()).firstWhere((e) => e.id == old).direction,
        'expense',
      );
    });

    test('a negative amount and a due date before the entry day are '
        'rejected', () async {
      final id = await createDeal(draft());
      await expectLater(
        repository.update(id, draft(amount: -1)),
        throwsA(isA<ArgumentError>()),
      );
      await expectRejected(
        () => repository.update(
          id,
          draft(dueDate: DateTime.utc(2026, 1, 9)),
        ),
        CoreMessages.errorDealDueBeforeEntry,
      );
    });

    test('delete removes a cash deal together with its origin document',
        () async {
      final id = await createDeal(
        draft(settlement: const DealSettlement(paid: MoneyRial(100))),
      );
      await repository.delete(id);
      expect(await entries(), isEmpty);
      expect(await documents(), isEmpty);
      expect(await shares(), isEmpty);
    });

    test('delete refuses a deal that another document settles', () async {
      final id = await createDeal(
        draft(
          settlement: DealSettlement(
            counterpartyId: c1,
            paid: const MoneyRial(40),
          ),
        ),
      );
      await seedAllocation(database, entryId: id, amountRial: 20);
      await expectRejected(
        () => repository.delete(id),
        CoreMessages.errorEntryHasSettlements,
      );
    });
  });

  test('watchEntries reports settled and remaining and refreshes when a '
      'settlement is added', () async {
    final id = await createDeal(
      draft(
        settlement: DealSettlement(
          counterpartyId: c1,
          paid: const MoneyRial(0),
        ),
      ),
    );
    final seen = <int>[];
    final sub = repository
        .watchEntries(flockId)
        .listen((list) => seen.add(list.single.settled.value));
    await pumpEventQueue();
    expect(seen.last, 0);
    await seedAllocation(database, entryId: id, amountRial: 30);
    await pumpEventQueue();
    expect(seen.last, 30);
    await sub.cancel();
  });
}
