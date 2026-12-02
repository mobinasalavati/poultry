import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/database/app_database.dart' as db;
import 'package:poultryfarm/core/messages.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/features/finance/domain/finance_models.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';
import 'package:poultryfarm/features/sales/data/sales_repository.dart';
import 'package:poultryfarm/features/sales/data/stock_repository.dart';
import 'package:poultryfarm/features/sales/domain/sale_models.dart';

import '../../../support/database.dart';

const flockId = FlockId('flock-1');
final arrival = DateTime.utc(2026, 1, 1);
DateTime day(int d) => DateTime.utc(2026, 1, d);

void main() {
  late db.AppDatabase database;
  late DriftSalesRepository sales;
  late DriftStockRepository stock;

  setUp(() async {
    database = newTestDatabase();
    await seedActiveFlock(database, initialBirds: 100, arrivalDate: arrival);
    sales = DriftSalesRepository(database, now: () => DateTime.utc(2026, 2, 1));
    stock = DriftStockRepository(database);
  });

  tearDown(() => database.close());

  SaleDraft draft({
    int birds = 30,
    int amount = 12000000,
    double? weight,
    DateTime? date,
    String? note,
    String? adoptEntryId,
  }) => SaleDraft(
    flockId: flockId,
    date: date ?? day(10),
    birds: birds,
    totalWeightKg: weight,
    totalAmount: MoneyRial(amount),
    note: note,
    adoptEntryId: adoptEntryId,
  );

  Future<void> addMortality(int d, int dead) =>
      database.into(database.dailyFlockLogs).insert(
        db.DailyFlockLogsCompanion.insert(
          id: 'log-$d',
          flockId: flockId.value,
          logDate: day(d),
          mortalityCount: dead,
          feedKg: 0,
          waterLiters: 0,
          lastEditedAt: day(d),
        ),
      );

  Future<int> count(String table) async {
    final row = await database
        .customSelect('SELECT COUNT(*) AS c FROM $table')
        .getSingle();
    return row.read<int>('c');
  }

  Future<void> complete() => database.customStatement(
    "UPDATE flocks SET status = 'completed' WHERE id = 'flock-1'",
  );

  Future<String> addIncome({
    int amount = 5000000,
    String id = 'inc-1',
    String flock = 'flock-1',
    String direction = 'income',
  }) async {
    await database.into(database.financialEntries).insert(
      db.FinancialEntriesCompanion.insert(
        id: id,
        flockId: flock,
        category: saleIncomeCategory,
        amountRial: amount,
        direction: direction,
        entryDate: day(8),
        paymentMethod: 'cash',
        createdAt: day(8),
      ),
    );
    return id;
  }

  test('create stores the sale and one linked income entry', () async {
    final sale = await sales.create(draft());

    expect(await count('flock_sales'), 1);
    expect(await count('financial_entries'), 1);
    final entry = await database.select(database.financialEntries).getSingle();
    expect(entry.id, sale.financialEntryId);
    expect(entry.amountRial, 12000000);
    expect(entry.direction, 'income');
    expect(entry.category, saleIncomeCategory);
    expect(entry.paymentMethod, 'cash');
    expect(entry.entryDate.toUtc(), day(10));
    expect(sale.birds, 30);
    expect(sale.date, day(10));
    expect(sale.entryAdopted, isFalse);
  });

  test('two sales reduce live birds', () async {
    await sales.create(draft(birds: 30, date: day(10)));
    await sales.create(draft(birds: 40, date: day(11)));

    expect(await stock.liveBirds(flockId), 30);
    expect(await stock.soldBirds(flockId), 70);
  });

  test('a sale larger than the stock is rejected and writes nothing', () async {
    await expectLater(
      sales.create(draft(birds: 101)),
      throwsA(
        isA<StateError>().having(
          (e) => e.message,
          'message',
          CoreMessages.errorStockNegative,
        ),
      ),
    );
    expect(await count('flock_sales'), 0);
    expect(await count('financial_entries'), 0);
  });

  test('mortality and a sale on the same day are summed', () async {
    await addMortality(10, 5);
    await expectLater(
      sales.create(draft(birds: 96, date: day(10))),
      throwsA(isA<StateError>()),
    );
    expect(await count('flock_sales'), 0);
    // 95 fits exactly: 100 - 5 - 95 = 0.
    await sales.create(draft(birds: 95, date: day(10)));
    expect(await stock.liveBirds(flockId), 0);
  });

  test('raising an earlier sale breaks a later day', () async {
    final first = await sales.create(draft(birds: 40, date: day(5)));
    await sales.create(draft(birds: 55, date: day(7)));

    await expectLater(
      sales.update(first.id, draft(birds: 60, date: day(5))),
      throwsA(isA<StateError>()),
    );
    final row = await (database.select(
      database.flockSales,
    )..where((s) => s.id.equals(first.id))).getSingle();
    expect(row.birds, 40);
  });

  test('a failing income insert rolls the sale back', () async {
    await database.customStatement(
      'CREATE TRIGGER fail_income BEFORE INSERT ON financial_entries '
      "BEGIN SELECT RAISE(ABORT, 'x'); END",
    );
    await expectLater(sales.create(draft()), throwsA(anything));
    expect(await count('flock_sales'), 0);
    expect(await count('financial_entries'), 0);
  });

  test('a failing sale insert rolls the income entry back', () async {
    await database.customStatement(
      'CREATE TRIGGER fail_sale BEFORE INSERT ON flock_sales '
      "BEGIN SELECT RAISE(ABORT, 'x'); END",
    );
    await expectLater(sales.create(draft()), throwsA(anything));
    expect(await count('flock_sales'), 0);
    expect(await count('financial_entries'), 0);
  });

  test('update rewrites sale and income entry together', () async {
    final sale = await sales.create(draft(birds: 30, date: day(10)));

    await sales.update(
      sale.id,
      draft(
        birds: 35,
        amount: 15000000,
        weight: 70,
        date: day(11),
        note: 'اصلاح',
      ),
    );

    final updated = (await sales.listFor(flockId)).single;
    expect(updated.birds, 35);
    expect(updated.totalWeightKg, 70);
    expect(updated.date, day(11));
    expect(updated.note, 'اصلاح');
    final entry = await database.select(database.financialEntries).getSingle();
    expect(entry.amountRial, 15000000);
    expect(entry.entryDate.toUtc(), day(11));
    expect(entry.note, 'اصلاح');
  });

  test('delete removes both rows and restores live birds', () async {
    final sale = await sales.create(draft(birds: 30));
    expect(await stock.liveBirds(flockId), 70);

    await sales.delete(sale.id);

    expect(await count('flock_sales'), 0);
    expect(await count('financial_entries'), 0);
    expect(await stock.liveBirds(flockId), 100);
  });

  test('an unknown sale id is reported', () async {
    await expectLater(
      sales.update('nope', draft()),
      throwsA(
        isA<StateError>().having(
          (e) => e.message,
          'message',
          CoreMessages.errorSaleNotFound,
        ),
      ),
    );
    await expectLater(sales.delete('nope'), throwsA(isA<StateError>()));
  });

  group('a completed flock', () {
    test('rejects create and delete', () async {
      final sale = await sales.create(draft());
      await complete();

      await expectLater(
        sales.create(draft(date: day(12))),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            CoreMessages.errorSaleFlockNotActive,
          ),
        ),
      );
      await expectLater(sales.delete(sale.id), throwsA(isA<StateError>()));
      expect(await count('flock_sales'), 1);
    });

    test('allows amount and note edits', () async {
      final sale = await sales.create(draft(weight: 60));
      await complete();

      await sales.update(
        sale.id,
        draft(weight: 60, amount: 13000000, note: 'غلط تایپی'),
      );

      final updated = (await sales.listFor(flockId)).single;
      expect(updated.totalAmount.value, 13000000);
      expect(updated.note, 'غلط تایپی');
      final entry = await database
          .select(database.financialEntries)
          .getSingle();
      expect(entry.amountRial, 13000000);
    });

    test('rejects date, birds and weight edits', () async {
      final sale = await sales.create(draft(weight: 60));
      await complete();

      for (final changed in [
        draft(weight: 60, date: day(11)),
        draft(weight: 60, birds: 31),
        draft(weight: 61),
        draft(),
      ]) {
        await expectLater(
          sales.update(sale.id, changed),
          throwsA(
            isA<StateError>().having(
              (e) => e.message,
              'message',
              CoreMessages.errorSaleCompletedEditLimited,
            ),
          ),
        );
      }
    });
  });

  test('a date before arrival or after today is rejected', () async {
    await expectLater(
      sales.create(draft(date: DateTime.utc(2025, 12, 31))),
      throwsA(isA<ArgumentError>()),
    );
    await expectLater(
      sales.create(draft(date: DateTime.utc(2026, 2, 2))),
      throwsA(isA<ArgumentError>()),
    );
    expect(await count('flock_sales'), 0);
  });

  test('a sale on the arrival day is allowed', () async {
    await sales.create(draft(date: arrival));
    expect(await count('flock_sales'), 1);
  });

  test('invalid values are rejected before anything is written', () async {
    await expectLater(
      sales.create(draft(birds: 0)),
      throwsA(isA<ArgumentError>()),
    );
    await expectLater(
      sales.create(draft(amount: 0)),
      throwsA(isA<ArgumentError>()),
    );
    expect(await count('financial_entries'), 0);
  });

  group('adopting an existing income entry', () {
    test('creates no second income', () async {
      final entryId = await addIncome(amount: 5000000);

      final sale = await sales.create(
        draft(birds: 40, amount: 1, adoptEntryId: entryId),
      );

      expect(await count('financial_entries'), 1);
      expect(sale.financialEntryId, entryId);
      expect(sale.entryAdopted, isTrue);
      expect(sale.totalAmount.value, 5000000);
      expect(await stock.liveBirds(flockId), 60);
    });

    test('an entry already linked, of another flock, an expense or missing '
        'cannot be adopted', () async {
      await seedActiveFlock(
        database,
        id: 'flock-2',
        farmId: 'farm-2',
        arrivalDate: arrival,
      );
      final linked = await addIncome(id: 'inc-linked');
      await sales.create(draft(birds: 10, adoptEntryId: linked));
      final other = await addIncome(id: 'inc-other', flock: 'flock-2');
      final expense = await addIncome(id: 'exp-1', direction: 'expense');

      for (final id in [linked, other, expense, 'missing']) {
        await expectLater(
          sales.create(draft(birds: 5, adoptEntryId: id)),
          throwsA(
            isA<StateError>().having(
              (e) => e.message,
              'message',
              CoreMessages.errorSaleAdoptInvalid,
            ),
          ),
        );
      }
      expect(await count('flock_sales'), 1);
    });

    test('adoptableIncomeFor lists only unlinked income of the flock', () async {
      final free = await addIncome(id: 'inc-free');
      final linked = await addIncome(id: 'inc-linked');
      await addIncome(id: 'exp-1', direction: 'expense');
      await sales.create(draft(birds: 10, adoptEntryId: linked));

      final adoptable = await sales.adoptableIncomeFor(flockId);

      expect(adoptable.map((e) => e.id), [free]);
      expect(adoptable.single.direction, FinanceDirection.income);
    });

    test('deleting an adopted sale keeps the entry', () async {
      final entryId = await addIncome();
      final sale = await sales.create(draft(birds: 40, adoptEntryId: entryId));

      await sales.delete(sale.id);

      expect(await count('flock_sales'), 0);
      expect(await count('financial_entries'), 1);
      expect(await stock.liveBirds(flockId), 100);
    });

    test('editing an adopted sale updates the entry amount', () async {
      final entryId = await addIncome(amount: 5000000);
      final sale = await sales.create(draft(birds: 40, adoptEntryId: entryId));

      await sales.update(sale.id, draft(birds: 40, amount: 6000000));

      final entry = await database
          .select(database.financialEntries)
          .getSingle();
      expect(entry.amountRial, 6000000);
      expect((await sales.listFor(flockId)).single.totalAmount.value, 6000000);
    });
  });

  test('a note containing the item separator round-trips', () async {
    await sales.create(draft(note: 'الف | ب | ج'));

    expect((await sales.listFor(flockId)).single.note, 'الف | ب | ج');
  });

  test('sales list newest first', () async {
    await sales.create(draft(birds: 10, date: day(5)));
    await sales.create(draft(birds: 20, date: day(9)));

    final list = await sales.listFor(flockId);
    expect(list.map((s) => s.birds), [20, 10]);
    expect((await sales.watchFor(flockId).first).map((s) => s.birds), [
      20,
      10,
    ]);
  });

  test('sales of a flock that does not exist are rejected', () async {
    await expectLater(
      sales.create(
        SaleDraft(
          flockId: const FlockId('ghost'),
          date: day(5),
          birds: 1,
          totalAmount: const MoneyRial(1),
        ),
      ),
      throwsA(
        isA<StateError>().having(
          (e) => e.message,
          'message',
          CoreMessages.errorFlockNotFound,
        ),
      ),
    );
  });
}
