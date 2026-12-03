import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/database/app_database.dart' as db;
import 'package:poultryfarm/core/messages.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/features/finance/data/counterparty_repository.dart';
import 'package:poultryfarm/features/finance/data/settlement_ledger.dart';
import 'package:poultryfarm/features/finance/domain/finance_models.dart';
import 'package:poultryfarm/features/finance/domain/settlement_models.dart';
import 'package:uuid/uuid.dart';

import '../../../support/database.dart';
import '../../../support/ledger_seed.dart';

void main() {
  late db.AppDatabase database;
  late String flock;
  late String c1;
  late String c2;
  const uuid = Uuid();
  final now = DateTime.utc(2026, 1, 20);

  setUp(() async {
    database = newTestDatabase();
    addTearDown(database.close);
    flock = await seedActiveFlock(database);
    final people = DriftCounterpartyRepository(database);
    c1 = (await people.create(const CounterpartyDraft(name: 'الف'))).id;
    c2 = (await people.create(const CounterpartyDraft(name: 'ب'))).id;
  });

  Future<String> origin(
    String entryId,
    int amount, {
    String? counterparty,
    DateTime? date,
  }) => insertSettlementDocument(
    database,
    uuid: uuid,
    now: now,
    direction: SettlementDirection.receipt,
    counterpartyId: counterparty,
    date: date ?? DateTime.utc(2026, 1, 10),
    method: SettlementMethod.cash,
    originEntryId: entryId,
    allocations: [
      SettlementAllocationDraft(entryId: entryId, amount: MoneyRial(amount)),
    ],
  );

  Future<db.Settlement> docRow(String id) => (database.select(
    database.settlements,
  )..where((row) => row.id.equals(id))).getSingle();

  Future<List<db.SettlementAllocation>> allocationsOf(String entryId) =>
      (database.select(database.settlementAllocations)
            ..where((row) => row.financialEntryId.equals(entryId)))
          .get();

  Future<void> sync(
    String entryId, {
    int oldAmount = 100,
    int newAmount = 100,
    DateTime? oldDay,
    DateTime? newDay,
    String? newCounterparty,
  }) => syncOriginDocument(
    database,
    entryId: entryId,
    oldAmountRial: oldAmount,
    newAmountRial: newAmount,
    oldDay: oldDay ?? DateTime.utc(2026, 1, 10),
    newDay: newDay ?? DateTime.utc(2026, 1, 10),
    newCounterpartyId: newCounterparty,
  );

  group('syncOriginDocument', () {
    test('follows a new total only when the origin paid the whole deal and '
        'nothing else is allocated', () async {
      final deal = await seedDeal(database, flockId: flock, amountRial: 100);
      final doc = await origin(deal, 100);
      await sync(deal, newAmount: 150);
      expect((await docRow(doc)).amountRial, 150);
      expect((await allocationsOf(deal)).single.amountRial, 150);
    });

    test('leaves the origin document alone for a partial payment', () async {
      final deal = await seedDeal(
        database,
        flockId: flock,
        amountRial: 100,
        counterpartyId: c1,
      );
      final doc = await origin(deal, 40, counterparty: c1);
      await sync(deal, newAmount: 150, newCounterparty: c1);
      expect((await docRow(doc)).amountRial, 40);
    });

    test('a new total of 0 deletes the origin document', () async {
      final deal = await seedDeal(database, flockId: flock, amountRial: 100);
      await origin(deal, 100);
      await sync(deal, newAmount: 0);
      expect(await database.select(database.settlements).get(), isEmpty);
      expect(await allocationsOf(deal), isEmpty);
    });

    test('moves the origin document day with the deal', () async {
      final deal = await seedDeal(database, flockId: flock, amountRial: 100);
      final doc = await origin(deal, 100);
      await sync(deal, newDay: DateTime.utc(2026, 1, 12));
      expect((await docRow(doc)).settledOn.toUtc(), DateTime.utc(2026, 1, 12));
    });

    test('keeps the day of a document that was dated later than the deal',
        () async {
      final deal = await seedDeal(
        database,
        flockId: flock,
        amountRial: 100,
        counterpartyId: c1,
      );
      final doc = await origin(
        deal,
        40,
        counterparty: c1,
        date: DateTime.utc(2026, 1, 15),
      );
      await sync(deal, newDay: DateTime.utc(2026, 1, 12), newCounterparty: c1);
      expect((await docRow(doc)).settledOn.toUtc(), DateTime.utc(2026, 1, 15));
    });

    test('moves the origin counterparty (including to none) when only the '
        'origin is allocated', () async {
      final deal = await seedDeal(database, flockId: flock, amountRial: 100);
      final doc = await origin(deal, 100);
      await sync(deal, newCounterparty: c2);
      expect((await docRow(doc)).counterpartyId, c2);
      await sync(deal);
      expect((await docRow(doc)).counterpartyId, isNull);
    });

    test('refuses a counterparty change when another document is allocated',
        () async {
      final deal = await seedDeal(
        database,
        flockId: flock,
        amountRial: 100,
        counterpartyId: c1,
      );
      await origin(deal, 40, counterparty: c1);
      await seedAllocation(database, entryId: deal, amountRial: 20);
      await expectLater(
        sync(deal, newCounterparty: c2),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            CoreMessages.errorSettlementPartyMismatch,
          ),
        ),
      );
    });
  });

  group('removeDealSettlements', () {
    test('deletes only a lone origin document and clears origin ids that '
        'point at the deleted deal', () async {
      final deal = await seedDeal(database, flockId: flock, amountRial: 100);
      await origin(deal, 100);
      await database.into(database.settlements).insert(
            db.SettlementsCompanion.insert(
              id: 'stale',
              direction: 'receipt',
              settledOn: DateTime.utc(2026, 1, 11),
              amountRial: 5,
              method: 'cash',
              originEntryId: Value(deal),
              createdAt: DateTime.utc(2026, 1, 11),
              updatedAt: DateTime.utc(2026, 1, 11),
            ),
          );
      await removeDealSettlements(database, deal);
      final remaining = await database.select(database.settlements).get();
      expect(remaining.single.id, 'stale');
      expect(remaining.single.originEntryId, isNull);
      expect(await allocationsOf(deal), isEmpty);
    });

    test('refuses when another document is allocated', () async {
      final deal = await seedDeal(
        database,
        flockId: flock,
        amountRial: 100,
        counterpartyId: c1,
      );
      await origin(deal, 40, counterparty: c1);
      await seedAllocation(database, entryId: deal, amountRial: 20);
      await expectLater(
        removeDealSettlements(database, deal),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            CoreMessages.errorEntryHasSettlements,
          ),
        ),
      );
      expect(await allocationsOf(deal), hasLength(2));
    });

    test("deleting a deal never removes another deal's share", () async {
      final first = await seedDeal(
        database,
        flockId: flock,
        amountRial: 100,
        counterpartyId: c1,
      );
      final second = await seedDeal(
        database,
        flockId: flock,
        amountRial: 100,
        counterpartyId: c1,
      );
      // One ordinary document pays both deals (not an origin document).
      final doc = await insertSettlementDocument(
        database,
        uuid: uuid,
        now: now,
        direction: SettlementDirection.receipt,
        counterpartyId: c1,
        date: DateTime.utc(2026, 1, 12),
        method: SettlementMethod.cash,
        allocations: [
          SettlementAllocationDraft(entryId: first, amount: const MoneyRial(60)),
          SettlementAllocationDraft(entryId: second, amount: const MoneyRial(40)),
        ],
      );
      await expectLater(
        removeDealSettlements(database, first),
        throwsA(isA<StateError>()),
      );
      expect(await allocationsOf(second), hasLength(1));
      expect((await docRow(doc)).amountRial, 100);
    });
  });

  group('ensureSettlementsConsistent', () {
    test('accepts a consistent ledger and rejects an over-allocated deal',
        () async {
      final deal = await seedDeal(
        database,
        flockId: flock,
        amountRial: 100,
        counterpartyId: c1,
      );
      await seedAllocation(database, entryId: deal, amountRial: 60);
      await ensureSettlementsConsistent(database, entryIds: [deal]);
      await seedAllocation(database, entryId: deal, amountRial: 60);
      await expectLater(
        ensureSettlementsConsistent(database, entryIds: [deal]),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            CoreMessages.errorSettlementOverRemaining,
          ),
        ),
      );
    });

    test('follows documents to the other deals they pay', () async {
      final a = await seedDeal(
        database,
        flockId: flock,
        amountRial: 100,
        counterpartyId: c1,
      );
      final b = await seedDeal(
        database,
        flockId: flock,
        amountRial: 100,
        counterpartyId: c2,
      );
      // A document of c1 that also (wrongly) pays c2's deal b.
      await insertSettlementDocument(
        database,
        uuid: uuid,
        now: now,
        direction: SettlementDirection.receipt,
        counterpartyId: c1,
        date: DateTime.utc(2026, 1, 12),
        method: SettlementMethod.cash,
        allocations: [
          SettlementAllocationDraft(entryId: a, amount: const MoneyRial(10)),
          SettlementAllocationDraft(entryId: b, amount: const MoneyRial(10)),
        ],
      );
      await expectLater(
        ensureSettlementsConsistent(database, entryIds: [a]),
        throwsA(isA<StateError>()),
      );
    });

    test('an instant-dated entry and a same-day document are consistent',
        () async {
      final deal = await seedDeal(
        database,
        flockId: flock,
        amountRial: 100,
        counterpartyId: c1,
        entryDate: DateTime.utc(2026, 1, 11, 20, 30),
      );
      await seedAllocation(
        database,
        entryId: deal,
        amountRial: 10,
        date: DateTime.utc(2026, 1, 11),
      );
      await ensureSettlementsConsistent(database, entryIds: [deal]);
    });
  });
}
