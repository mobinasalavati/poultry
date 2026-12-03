import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/database/app_database.dart' as db;
import 'package:poultryfarm/core/messages.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/features/finance/data/counterparty_repository.dart';
import 'package:poultryfarm/features/finance/data/settlement_repository.dart';
import 'package:poultryfarm/features/finance/domain/finance_models.dart';
import 'package:poultryfarm/features/finance/domain/settlement_models.dart';

import '../../../support/database.dart';
import '../../../support/ledger_seed.dart';

void main() {
  late db.AppDatabase database;
  late DriftSettlementRepository repository;
  late DriftCounterpartyRepository people;
  late String flockA;
  late String flockB;
  late String c1;
  late String c2;

  setUp(() async {
    database = newTestDatabase();
    addTearDown(database.close);
    repository = DriftSettlementRepository(
      database,
      now: () => DateTime(2026, 2, 1, 10),
    );
    people = DriftCounterpartyRepository(database);
    flockA = await seedActiveFlock(database, id: 'flock-a', farmId: 'farm-1');
    flockB = await seedActiveFlock(
      database,
      id: 'flock-b',
      farmId: 'farm-2',
      name: 'گله دوم',
    );
    c1 = (await people.create(const CounterpartyDraft(name: 'الف'))).id;
    c2 = (await people.create(const CounterpartyDraft(name: 'ب'))).id;
  });

  SettlementDraft receipt(
    Map<String, int> shares, {
    String? counterparty,
    SettlementDirection direction = SettlementDirection.receipt,
    DateTime? date,
    int? amount,
    bool noCounterparty = false,
  }) => SettlementDraft(
    direction: direction,
    counterpartyId: noCounterparty ? null : (counterparty ?? c1),
    date: date ?? DateTime.utc(2026, 1, 20),
    amount: MoneyRial(amount ?? shares.values.fold(0, (a, b) => a + b)),
    method: SettlementMethod.cash,
    allocations: [
      for (final e in shares.entries)
        SettlementAllocationDraft(entryId: e.key, amount: MoneyRial(e.value)),
    ],
  );

  Future<int> remainingOf(String entryId, {String? person}) async {
    final deals = await repository.openDealsFor(
      person ?? c1,
      SettlementDirection.receipt,
    );
    final match = deals.where((d) => d.entry.id == entryId);
    return match.isEmpty ? 0 : match.single.remaining.value;
  }

  Future<(int, int)> counts() async => (
    (await database.select(database.settlements).get()).length,
    (await database.select(database.settlementAllocations).get()).length,
  );

  Future<void> expectRejected(
    Future<Object?> Function() action,
    String message,
  ) async {
    final before = await counts();
    await expectLater(
      action(),
      throwsA(
        isA<StateError>().having((e) => e.message, 'message', message),
      ),
    );
    expect(await counts(), before);
  }

  group('acceptance', () {
    test('a 100 million deal with a 30 million receipt leaves 70 million; '
        'the next receipt only reduces that', () async {
      final deal = await seedDeal(
        database,
        flockId: flockA,
        amountRial: 100000000,
        counterpartyId: c1,
      );
      await repository.create(receipt({deal: 30000000}));
      expect(await remainingOf(deal), 70000000);
      await repository.create(receipt({deal: 20000000}));
      expect(await remainingOf(deal), 50000000);
    });

    test('one receipt settles deals of two farms; the document is stored once '
        'and its shares add up', () async {
      final a = await seedDeal(
        database,
        flockId: flockA,
        amountRial: 40,
        counterpartyId: c1,
      );
      final b = await seedDeal(
        database,
        flockId: flockB,
        amountRial: 60,
        counterpartyId: c1,
      );
      final created = await repository.create(receipt({a: 30, b: 20}));
      expect(created.amount.value, 50);
      expect(created.allocations, hasLength(2));
      expect(await counts(), (1, 2));
      expect(await remainingOf(a), 10);
      expect(await remainingOf(b), 40);
      final balance = (await people.watchBalances().first).firstWhere(
        (x) => x.counterparty.id == c1,
      );
      expect(balance.receivable.value, 50);
    });

    test('a payment (expense deal) obeys the same rules', () async {
      final deal = await seedDeal(
        database,
        flockId: flockA,
        amountRial: 90,
        direction: FinanceDirection.expense,
        counterpartyId: c1,
      );
      await repository.create(
        receipt({deal: 50}, direction: SettlementDirection.payment),
      );
      final open = await repository.openDealsFor(
        c1,
        SettlementDirection.payment,
      );
      expect(open.single.remaining.value, 40);
      await expectRejected(
        () => repository.create(
          receipt({deal: 41}, direction: SettlementDirection.payment),
        ),
        CoreMessages.errorSettlementOverRemaining,
      );
    });
  });

  group('rejections leave the tables unchanged', () {
    late String deal;
    setUp(() async {
      deal = await seedDeal(
        database,
        flockId: flockA,
        amountRial: 100,
        counterpartyId: c1,
      );
    });

    test('a share above the deal remaining', () async {
      await expectRejected(
        () => repository.create(receipt({deal: 101})),
        CoreMessages.errorSettlementOverRemaining,
      );
    });

    test('a share of zero', () async {
      final other = await seedDeal(
        database,
        flockId: flockA,
        amountRial: 10,
        counterpartyId: c1,
      );
      await expectRejected(
        () => repository.create(receipt({deal: 50, other: 0})),
        CoreMessages.errorSettlementAmountInvalid,
      );
    });

    test('shares that do not add up to the amount', () async {
      await expectRejected(
        () => repository.create(receipt({deal: 50}, amount: 60)),
        CoreMessages.errorSettlementSharesMismatch,
      );
    });

    test('a date before the deal', () async {
      await expectRejected(
        () => repository.create(
          receipt({deal: 10}, date: DateTime.utc(2026, 1, 9)),
        ),
        CoreMessages.errorSettlementBeforeDeal,
      );
    });

    test('a date after today', () async {
      await expectRejected(
        () => repository.create(
          receipt({deal: 10}, date: DateTime.utc(2026, 2, 2)),
        ),
        CoreMessages.errorSettlementInFuture,
      );
    });

    test('a deal of another counterparty', () async {
      await expectRejected(
        () => repository.create(receipt({deal: 10}, counterparty: c2)),
        CoreMessages.errorSettlementPartyMismatch,
      );
    });

    test('an income deal on a payment document', () async {
      await expectRejected(
        () => repository.create(
          receipt({deal: 10}, direction: SettlementDirection.payment),
        ),
        CoreMessages.errorSettlementDirectionMismatch,
      );
    });

    test('an unreviewed deal', () async {
      final old = await seedDeal(
        database,
        flockId: flockA,
        counterpartyId: c1,
        state: EntrySettlementState.unreviewed,
      );
      await expectRejected(
        () => repository.create(receipt({old: 10})),
        CoreMessages.errorSettlementNotTracked,
      );
    });

    test('a counterparty-less document with two allocations', () async {
      final x = await seedDeal(database, flockId: flockA, amountRial: 10);
      final y = await seedDeal(database, flockId: flockA, amountRial: 10);
      await expectRejected(
        () => repository.create(receipt({x: 5, y: 5}, noCounterparty: true)),
        CoreMessages.errorSettlementPartyMismatch,
      );
    });

    test('a document for an unknown counterparty', () async {
      await expectRejected(
        () => repository.create(receipt({deal: 10}, counterparty: 'ghost')),
        CoreMessages.errorCounterpartyNotFound,
      );
    });
  });

  test('a document for an archived counterparty is accepted', () async {
    final deal = await seedDeal(
      database,
      flockId: flockA,
      amountRial: 100,
      counterpartyId: c1,
    );
    await people.setArchived(c1, true);
    await repository.create(receipt({deal: 10}));
    expect(await remainingOf(deal), 90);
  });

  group('editing and deleting a document', () {
    late String deal;
    late String other;
    setUp(() async {
      deal = await seedDeal(
        database,
        flockId: flockA,
        amountRial: 100,
        counterpartyId: c1,
      );
      other = await seedDeal(
        database,
        flockId: flockB,
        amountRial: 50,
        counterpartyId: c1,
      );
    });

    test('editing a document counts its own old share as available again',
        () async {
      final doc = await repository.create(receipt({deal: 60}));
      final open = await repository.openDealsFor(
        c1,
        SettlementDirection.receipt,
        includingSettlementId: doc.id,
      );
      expect(open.firstWhere((d) => d.entry.id == deal).remaining.value, 100);
      await repository.update(doc.id, receipt({deal: 100}));
      expect(await remainingOf(deal), 0);
    });

    test('lowering a share frees remaining', () async {
      final doc = await repository.create(receipt({deal: 60}));
      await repository.update(doc.id, receipt({deal: 30}));
      expect(await remainingOf(deal), 70);
    });

    test('dropping a deal from the document frees that deal', () async {
      final doc = await repository.create(receipt({deal: 60, other: 20}));
      await repository.update(doc.id, receipt({deal: 60}));
      expect(await remainingOf(other), 50);
      expect(await counts(), (1, 1));
    });

    test('deleting a document restores the balances and removes its '
        'allocations', () async {
      final doc = await repository.create(receipt({deal: 60, other: 20}));
      await repository.delete(doc.id);
      expect(await remainingOf(deal), 100);
      expect(await remainingOf(other), 50);
      expect(await counts(), (0, 0));
    });

    test('an update that fails halfway keeps the old allocations', () async {
      final doc = await repository.create(receipt({deal: 60}));
      await expectRejected(
        () => repository.update(doc.id, receipt({deal: 101})),
        CoreMessages.errorSettlementOverRemaining,
      );
      expect(await remainingOf(deal), 40);
    });

    test('an origin document edited to also pay another deal stops being an '
        'origin; deleting the first deal is then refused', () async {
      final origin = await seedAllocation(
        database,
        entryId: deal,
        amountRial: 100,
        origin: true,
      );
      expect(
        (await database.select(database.settlements).getSingle())
            .originEntryId,
        deal,
      );
      await repository.update(origin, receipt({deal: 60, other: 40}));
      expect(
        (await database.select(database.settlements).getSingle())
            .originEntryId,
        isNull,
      );
    });

    test('an origin document edited but still one share to its entry stays '
        'an origin', () async {
      final origin = await seedAllocation(
        database,
        entryId: deal,
        amountRial: 100,
        origin: true,
      );
      await repository.update(origin, receipt({deal: 70}));
      expect(
        (await database.select(database.settlements).getSingle())
            .originEntryId,
        deal,
      );
    });

    test('an update to an unknown document is refused', () async {
      await expectRejected(
        () => repository.update('ghost', receipt({deal: 10})),
        CoreMessages.errorSettlementNotFound,
      );
    });
  });

  group('settleLegacyEntry', () {
    late String old;
    setUp(() async {
      old = await seedDeal(
        database,
        flockId: flockA,
        amountRial: 1000,
        state: EntrySettlementState.unreviewed,
      );
    });

    Future<db.FinancialEntry> entryRow(String id) => (database.select(
      database.financialEntries,
    )..where((row) => row.id.equals(id))).getSingle();

    test('marks an unreviewed deal paid in full on a date and the document '
        'has that entry as origin', () async {
      await repository.settleLegacyEntry(
        old,
        const DealSettlement(paid: MoneyRial(1000)),
        paidOn: DateTime.utc(2026, 1, 15),
      );
      expect((await entryRow(old)).settlementState, 'tracked');
      final doc = await database.select(database.settlements).getSingle();
      expect(doc.originEntryId, old);
      expect(doc.amountRial, 1000);
      expect(doc.counterpartyId, isNull);
      expect(doc.direction, 'receipt');
    });

    test('unpaid with a counterparty', () async {
      await repository.settleLegacyEntry(
        old,
        DealSettlement(counterpartyId: c1, paid: const MoneyRial(0)),
      );
      final row = await entryRow(old);
      expect(row.settlementState, 'tracked');
      expect(row.counterpartyId, c1);
      expect(await counts(), (0, 0));
      expect(await remainingOf(old), 1000);
    });

    test('partial needs a counterparty', () async {
      await expectRejected(
        () => repository.settleLegacyEntry(
          old,
          const DealSettlement(paid: MoneyRial(400)),
          paidOn: DateTime.utc(2026, 1, 15),
        ),
        CoreMessages.errorCounterpartyRequiredForBalance,
      );
      expect((await entryRow(old)).settlementState, 'unreviewed');
    });

    test('refuses a deal that is already tracked', () async {
      final tracked = await seedDeal(database, flockId: flockA, counterpartyId: c1);
      await expectRejected(
        () => repository.settleLegacyEntry(
          tracked,
          DealSettlement(counterpartyId: c1, paid: const MoneyRial(0)),
        ),
        CoreMessages.errorEntryAlreadyTracked,
      );
    });

    test('refuses paid above total and a payment without a date', () async {
      await expectRejected(
        () => repository.settleLegacyEntry(
          old,
          const DealSettlement(paid: MoneyRial(1001)),
          paidOn: DateTime.utc(2026, 1, 15),
        ),
        CoreMessages.errorInitialPaymentExceedsTotal,
      );
      await expectRejected(
        () => repository.settleLegacyEntry(
          old,
          const DealSettlement(paid: MoneyRial(1000)),
        ),
        CoreMessages.errorSettlementInvalidData,
      );
    });

    test('refuses a payment dated in the future or before the deal', () async {
      await expectRejected(
        () => repository.settleLegacyEntry(
          old,
          const DealSettlement(paid: MoneyRial(1000)),
          paidOn: DateTime.utc(2026, 2, 2),
        ),
        CoreMessages.errorSettlementInFuture,
      );
      await expectRejected(
        () => repository.settleLegacyEntry(
          old,
          const DealSettlement(paid: MoneyRial(1000)),
          paidOn: DateTime.utc(2026, 1, 9),
        ),
        CoreMessages.errorSettlementBeforeDeal,
      );
    });

    test('works for a sale-owned entry', () async {
      final saleEntry = await seedDeal(
        database,
        flockId: flockA,
        amountRial: 500,
        state: EntrySettlementState.unreviewed,
      );
      await database.into(database.flockSales).insert(
            db.FlockSalesCompanion.insert(
              id: 'sale-1',
              flockId: flockA,
              saleDate: DateTime.utc(2026, 1, 10),
              birds: 5,
              totalAmountRial: 500,
              financialEntryId: saleEntry,
              note: const Value(null),
              createdAt: DateTime.utc(2026, 1, 10),
              updatedAt: DateTime.utc(2026, 1, 10),
            ),
          );
      await repository.settleLegacyEntry(
        saleEntry,
        const DealSettlement(paid: MoneyRial(500)),
        paidOn: DateTime.utc(2026, 1, 12),
      );
      expect((await entryRow(saleEntry)).settlementState, 'tracked');
    });

    test('stores the due date and refuses one before the deal', () async {
      await repository.settleLegacyEntry(
        old,
        DealSettlement(counterpartyId: c1, paid: const MoneyRial(0)),
        dueDate: DateTime.utc(2026, 3, 1),
      );
      expect((await entryRow(old)).dueDate!.toUtc(), DateTime.utc(2026, 3, 1));

      final other = await seedDeal(
        database,
        flockId: flockA,
        state: EntrySettlementState.unreviewed,
      );
      await expectRejected(
        () => repository.settleLegacyEntry(
          other,
          DealSettlement(counterpartyId: c1, paid: const MoneyRial(0)),
          dueDate: DateTime.utc(2026, 1, 9),
        ),
        CoreMessages.errorDealDueBeforeEntry,
      );
    });

    test('settleLegacyEntry lowers the unreviewed count', () async {
      expect(await people.watchUnreviewedDealCount().first, 1);
      await repository.settleLegacyEntry(
        old,
        DealSettlement(counterpartyId: c1, paid: const MoneyRial(0)),
      );
      expect(await people.watchUnreviewedDealCount().first, 0);
    });
  });

  test('openDealsFor lists only tracked deals of that person and direction '
      'with farm and flock names, none fully settled', () async {
    final open = await seedDeal(
      database,
      flockId: flockA,
      amountRial: 100,
      counterpartyId: c1,
    );
    final done = await seedDeal(
      database,
      flockId: flockA,
      amountRial: 50,
      counterpartyId: c1,
    );
    await seedAllocation(database, entryId: done, amountRial: 50);
    await seedDeal(database, flockId: flockA, counterpartyId: c2);
    await seedDeal(
      database,
      flockId: flockA,
      direction: FinanceDirection.expense,
      counterpartyId: c1,
    );
    await seedDeal(
      database,
      flockId: flockA,
      counterpartyId: c1,
      state: EntrySettlementState.unreviewed,
    );
    final deals = await repository.openDealsFor(
      c1,
      SettlementDirection.receipt,
    );
    expect(deals, hasLength(1));
    expect(deals.single.entry.id, open);
    expect(deals.single.flockName, 'گله اول');
    expect(deals.single.farmName, 'مرغداری آزمون');
    expect(deals.single.remaining.value, 100);
  });

  test('watchFor lists a counterparty documents with their shares', () async {
    final deal = await seedDeal(
      database,
      flockId: flockA,
      amountRial: 100,
      counterpartyId: c1,
    );
    await repository.create(receipt({deal: 30}));
    final docs = await repository.watchFor(c1).first;
    expect(docs, hasLength(1));
    expect(docs.single.allocations.single.entryId, deal);
    expect(docs.single.amount.value, 30);
    expect(await repository.watchFor(c2).first, isEmpty);
  });
}
