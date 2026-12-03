import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/database/app_database.dart' as db;
import 'package:poultryfarm/core/messages.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/features/finance/data/counterparty_repository.dart';
import 'package:poultryfarm/features/finance/domain/finance_models.dart';
import 'package:poultryfarm/features/finance/domain/settlement_models.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';
import 'package:poultryfarm/features/sales/data/sales_repository.dart';
import 'package:poultryfarm/features/sales/domain/sale_models.dart';

import '../../../support/database.dart';
import '../../../support/ledger_seed.dart';

const flockId = FlockId('flock-1');
DateTime day(int d) => DateTime.utc(2026, 1, d);

void main() {
  late db.AppDatabase database;
  late DriftSalesRepository sales;
  late String c1;
  late String c2;

  setUp(() async {
    database = newTestDatabase();
    addTearDown(database.close);
    await seedActiveFlock(
      database,
      initialBirds: 1000,
      arrivalDate: DateTime.utc(2026, 1, 1),
    );
    sales = DriftSalesRepository(database, now: () => DateTime.utc(2026, 2, 1));
    final people = DriftCounterpartyRepository(database);
    c1 = (await people.create(const CounterpartyDraft(name: 'خریدار'))).id;
    c2 = (await people.create(const CounterpartyDraft(name: 'دیگری'))).id;
  });

  SaleDraft draft({
    int amount = 100,
    DealSettlement? settlement,
    DateTime? date,
    DateTime? dueDate,
    String? adoptEntryId,
  }) => SaleDraft(
    flockId: flockId,
    date: date ?? day(10),
    birds: 10,
    totalAmount: MoneyRial(amount),
    settlement: settlement,
    dueDate: dueDate,
    adoptEntryId: adoptEntryId,
  );

  DealSettlement paid(int amount, {String? buyer}) => DealSettlement(
    counterpartyId: buyer,
    paid: MoneyRial(amount),
  );

  Future<db.FinancialEntry> entryOf(Sale sale) =>
      (database.select(database.financialEntries)
            ..where((row) => row.id.equals(sale.financialEntryId)))
          .getSingle();
  Future<List<db.Settlement>> documents() =>
      database.select(database.settlements).get();
  Future<List<db.SettlementAllocation>> shares() =>
      database.select(database.settlementAllocations).get();

  Future<void> expectRejected(
    Future<Object?> Function() action,
    String message,
  ) async {
    final before = (
      (await database.select(database.flockSales).get()).length,
      (await database.select(database.financialEntries).get()).length,
      (await documents()).length,
    );
    await expectLater(
      action(),
      throwsA(
        anyOf(
          isA<StateError>().having((e) => e.message, 'message', message),
          isA<ArgumentError>().having((e) => e.message, 'message', message),
        ),
      ),
    );
    expect((
      (await database.select(database.flockSales).get()).length,
      (await database.select(database.financialEntries).get()).length,
      (await documents()).length,
    ), before);
  }

  group('creating', () {
    test('a credit sale with a buyer and 30 of 100 received leaves 70 '
        'receivable and one origin receipt document', () async {
      final sale = await sales.create(
        draft(
          settlement: paid(30, buyer: c1),
          dueDate: day(30),
        ),
      );
      expect(sale.counterpartyId, c1);
      expect(sale.settlementState, EntrySettlementState.tracked);
      expect(sale.settled.value, 30);
      expect(sale.remaining!.value, 70);
      final entry = await entryOf(sale);
      expect(entry.dueDate!.toUtc(), day(30));
      expect(entry.counterpartyId, c1);
      final doc = (await documents()).single;
      expect(doc.originEntryId, entry.id);
      expect(doc.direction, 'receipt');
      expect(doc.settledOn.toUtc(), day(10));
      expect((await shares()).single.amountRial, 30);
      final listed = (await sales.listFor(flockId)).single;
      expect(listed.remaining!.value, 70);
      expect(listed.counterpartyId, c1);
    });

    test('a fully paid sale without a buyer writes a document with no '
        'counterparty', () async {
      await sales.create(draft(settlement: paid(100)));
      expect((await documents()).single.counterpartyId, isNull);
    });

    test('a sale with a balance and no buyer is rejected and writes nothing',
        () async {
      await expectRejected(
        () => sales.create(draft(settlement: paid(40))),
        CoreMessages.errorCounterpartyRequiredForBalance,
      );
    });

    test('paid above the sale total, a negative paid amount and a due date '
        'before the sale are rejected', () async {
      await expectRejected(
        () => sales.create(draft(settlement: paid(101))),
        CoreMessages.errorInitialPaymentExceedsTotal,
      );
      await expectRejected(
        () => sales.create(draft(settlement: paid(-1, buyer: c1))),
        CoreMessages.errorInitialPaymentNegative,
      );
      await expectRejected(
        () => sales.create(
          draft(settlement: paid(0, buyer: c1), dueDate: day(9)),
        ),
        CoreMessages.errorSaleDueBeforeSale,
      );
    });

    test('a sale without settlement stays unreviewed as before', () async {
      final sale = await sales.create(draft());
      expect(sale.settlementState, EntrySettlementState.unreviewed);
      expect(sale.remaining, isNull);
      expect(await documents(), isEmpty);
    });

    test('an adopting sale ignores settlement and due date and keeps the '
        'entry state', () async {
      final entryId = await seedDeal(
        database,
        flockId: 'flock-1',
        amountRial: 500,
        state: EntrySettlementState.unreviewed,
      );
      final sale = await sales.create(
        draft(
          settlement: paid(500),
          dueDate: day(30),
          adoptEntryId: entryId,
        ),
      );
      final entry = await entryOf(sale);
      expect(entry.settlementState, 'unreviewed');
      expect(entry.dueDate, isNull);
      expect(await documents(), isEmpty);
    });
  });

  group('correcting', () {
    test('correcting the amount of a fully paid sale changes the receipt '
        'with it', () async {
      final sale = await sales.create(draft(settlement: paid(100)));
      await sales.update(sale.id, draft(amount: 150));
      expect((await documents()).single.amountRial, 150);
      expect((await shares()).single.amountRial, 150);
    });

    test('editing the amount of a part-paid sale below what was received is '
        'rejected', () async {
      final sale = await sales.create(
        draft(settlement: paid(40, buyer: c1)),
      );
      await sales.update(sale.id, draft(amount: 120));
      expect((await documents()).single.amountRial, 40);
      await expectRejected(
        () => sales.update(sale.id, draft(amount: 30)),
        CoreMessages.errorSettlementOverRemaining,
      );
    });

    test('moving the sale date after another receipt is rejected, and moves '
        'the origin receipt otherwise', () async {
      final cash = await sales.create(draft(settlement: paid(100)));
      await sales.update(cash.id, draft(date: day(12)));
      expect((await documents()).single.settledOn.toUtc(), day(12));

      final partial = await sales.create(
        draft(settlement: paid(40, buyer: c1), date: day(10)),
      );
      await seedAllocation(
        database,
        entryId: partial.financialEntryId,
        amountRial: 10,
        date: day(11),
      );
      await expectRejected(
        () => sales.update(partial.id, draft(date: day(13))),
        CoreMessages.errorSettlementBeforeDeal,
      );
    });

    test('adding a buyer later to a cash sale moves its receipt to the '
        'buyer', () async {
      final sale = await sales.create(draft(settlement: paid(100)));
      await sales.update(
        sale.id,
        draft(settlement: paid(0, buyer: c1), dueDate: day(20)),
      );
      expect((await entryOf(sale)).counterpartyId, c1);
      expect((await documents()).single.counterpartyId, c1);
      expect((await entryOf(sale)).dueDate!.toUtc(), day(20));
    });

    test('changing the buyer of a sale that another receipt settles is '
        'rejected', () async {
      final sale = await sales.create(draft(settlement: paid(40, buyer: c1)));
      await seedAllocation(
        database,
        entryId: sale.financialEntryId,
        amountRial: 20,
      );
      await expectRejected(
        () => sales.update(sale.id, draft(settlement: paid(0, buyer: c2))),
        CoreMessages.errorSettlementPartyMismatch,
      );
    });

    test('the buyer and due date can be edited on a completed flock',
        () async {
      final sale = await sales.create(draft(settlement: paid(0, buyer: c1)));
      await database.customStatement(
        "UPDATE flocks SET status = 'completed' WHERE id = 'flock-1'",
      );
      await sales.update(
        sale.id,
        draft(settlement: paid(0, buyer: c2), dueDate: day(25)),
      );
      final entry = await entryOf(sale);
      expect(entry.counterpartyId, c2);
      expect(entry.dueDate!.toUtc(), day(25));
    });

    test('deleting a fully paid sale removes its receipt; deleting a sale '
        'another receipt settles is rejected; an adopted sale can still be '
        'deleted', () async {
      final cash = await sales.create(draft(settlement: paid(100)));
      await sales.delete(cash.id);
      expect(await documents(), isEmpty);
      expect(await shares(), isEmpty);

      final partial = await sales.create(
        draft(settlement: paid(40, buyer: c1), date: day(10)),
      );
      await seedAllocation(
        database,
        entryId: partial.financialEntryId,
        amountRial: 20,
      );
      await expectRejected(
        () => sales.delete(partial.id),
        CoreMessages.errorEntryHasSettlements,
      );

      final adoptedEntry = await seedDeal(
        database,
        flockId: 'flock-1',
        amountRial: 200,
        counterpartyId: c1,
      );
      await seedAllocation(database, entryId: adoptedEntry, amountRial: 50);
      final adopted = await sales.create(draft(adoptEntryId: adoptedEntry));
      await sales.delete(adopted.id);
      expect(
        await (database.select(database.financialEntries)
              ..where((row) => row.id.equals(adoptedEntry)))
            .get(),
        hasLength(1),
      );
    });
  });
}
