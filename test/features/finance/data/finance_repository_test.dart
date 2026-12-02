import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/database/app_database.dart' hide FinancialEntry;
import 'package:poultryfarm/core/messages.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/features/finance/data/finance_repository.dart';
import 'package:poultryfarm/features/sales/data/sales_repository.dart';
import 'package:poultryfarm/features/sales/domain/sale_models.dart';
import 'package:poultryfarm/features/finance/domain/finance_models.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';
import '../../../support/database.dart';

void main() {
  late AppDatabase database;
  late FinanceRepository repository;
  const flockId = FlockId('flock-1');

  setUp(() async {
    database = AppDatabase(NativeDatabase.memory());
    repository = DriftFinanceRepository(database);
    await seedFarm(database);
    await database.createActiveFlock(
      FlocksCompanion.insert(
        farmId: 'farm-1',
        id: flockId.value,
        name: 'گله اول',
        initialBirds: 100,
        arrivalDate: DateTime.utc(2026, 1, 1),
        status: 'active',
        createdAt: DateTime.utc(2026, 1, 1),
        updatedAt: DateTime.utc(2026, 1, 1),
      ),
    );
  });

  tearDown(() => database.close());

  test('saves entries and aggregates income and expenses in rial', () async {
    await repository.save(
      FinancialEntryDraft(
        flockId: flockId,
        category: 'دان',
        amount: const MoneyRial(12500),
        direction: FinanceDirection.expense,
        entryDate: DateTime.utc(2026, 1, 2),
        paymentMethod: PaymentMethod.cash,
      ),
    );
    await repository.save(
      FinancialEntryDraft(
        flockId: flockId,
        category: 'فروش',
        amount: const MoneyRial(20000),
        direction: FinanceDirection.income,
        entryDate: DateTime.utc(2026, 1, 3),
        paymentMethod: PaymentMethod.cash,
      ),
    );

    final summary = await repository.watchSummary(flockId).first;
    expect(summary.totalExpenses.value, 12500);
    expect(summary.totalIncome.value, 20000);
    expect(summary.profit.value, 7500);
  });

  test('saves an income entry and reads it back via watchEntries', () async {
    await repository.save(
      FinancialEntryDraft(
        flockId: flockId,
        category: 'فروش مرغ',
        amount: const MoneyRial(8500000),
        direction: FinanceDirection.income,
        entryDate: DateTime.utc(2026, 1, 5),
        paymentMethod: PaymentMethod.cash,
      ),
    );

    final entries = await repository.watchEntries(flockId).first;
    expect(entries, hasLength(1));
    expect(entries.single.direction, FinanceDirection.income);
    expect(entries.single.amount.value, 8500000);
  });

  test('watchEntries returns entries newest first', () async {
    await repository.save(
      FinancialEntryDraft(
        flockId: flockId,
        category: 'دان',
        amount: const MoneyRial(1000),
        direction: FinanceDirection.expense,
        entryDate: DateTime.utc(2026, 1, 2),
        paymentMethod: PaymentMethod.cash,
      ),
    );
    await repository.save(
      FinancialEntryDraft(
        flockId: flockId,
        category: 'دارو',
        amount: const MoneyRial(2000),
        direction: FinanceDirection.expense,
        entryDate: DateTime.utc(2026, 1, 9),
        paymentMethod: PaymentMethod.cash,
      ),
    );

    final entries = await repository.watchEntries(flockId).first;
    expect(entries, hasLength(2));
    expect(entries[0].category, 'دارو');
    expect(entries[1].category, 'دان');
  });

  test('delete removes one entry and the summary updates', () async {
    await repository.save(
      FinancialEntryDraft(
        flockId: flockId,
        category: 'دان',
        amount: const MoneyRial(1000),
        direction: FinanceDirection.expense,
        entryDate: DateTime.utc(2026, 1, 2),
        paymentMethod: PaymentMethod.cash,
      ),
    );
    await repository.save(
      FinancialEntryDraft(
        flockId: flockId,
        category: 'دارو',
        amount: const MoneyRial(2000),
        direction: FinanceDirection.expense,
        entryDate: DateTime.utc(2026, 1, 9),
        paymentMethod: PaymentMethod.cash,
      ),
    );

    final entries = await repository.watchEntries(flockId).first;
    final toDelete = entries.firstWhere((entry) => entry.category == 'دان');
    await repository.delete(toDelete.id);

    final remaining = await repository.watchEntries(flockId).first;
    expect(remaining, hasLength(1));
    expect(remaining.single.category, 'دارو');

    final summary = await repository.watchSummary(flockId).first;
    expect(summary.totalExpenses.value, 2000);
  });

  test('an entry saved with a non-empty item round-trips through FinancialEntry.item', () async {
    await repository.save(
      FinancialEntryDraft(
        flockId: flockId,
        category: 'دان',
        item: 'دان استارتر',
        amount: const MoneyRial(1000),
        direction: FinanceDirection.expense,
        entryDate: DateTime.utc(2026, 1, 2),
        paymentMethod: PaymentMethod.cash,
      ),
    );

    final entries = await repository.watchEntries(flockId).first;
    expect(entries.single.item, 'دان استارتر');
    expect(entries.single.note, isNull);
  });

  test('watchEntries breaks an entryDate tie by createdAt, newest first', () async {
    // Simulates several entries saved in one visit to the (now non-popping)
    // finance screen, which all stamp the same `entryDate` (the screen's
    // single captured `widget.date`) — inserted directly so `createdAt` can
    // be controlled, since `save()` always stamps `DateTime.now()`.
    final entryDate = DateTime.utc(2026, 1, 2);
    await database.into(database.financialEntries).insert(
          FinancialEntriesCompanion.insert(
            id: 'first',
            flockId: flockId.value,
            category: 'اول',
            amountRial: 1000,
            direction: FinanceDirection.expense.name,
            entryDate: entryDate,
            paymentMethod: PaymentMethod.cash.name,
            createdAt: DateTime.utc(2026, 1, 2, 8),
          ),
        );
    await database.into(database.financialEntries).insert(
          FinancialEntriesCompanion.insert(
            id: 'second',
            flockId: flockId.value,
            category: 'دوم',
            amountRial: 2000,
            direction: FinanceDirection.expense.name,
            entryDate: entryDate,
            paymentMethod: PaymentMethod.cash.name,
            createdAt: DateTime.utc(2026, 1, 2, 9),
          ),
        );
    final entries = await repository.watchEntries(flockId).first;
    expect(entries, hasLength(2));
    expect(entries[0].category, 'دوم');
    expect(entries[1].category, 'اول');
  });

  test('update overwrites an existing entry\'s fields, keeping its id', () async {
    await repository.save(
      FinancialEntryDraft(
        flockId: flockId,
        category: 'دان',
        item: 'دان استارتر',
        amount: const MoneyRial(1000),
        direction: FinanceDirection.expense,
        entryDate: DateTime.utc(2026, 1, 2),
        paymentMethod: PaymentMethod.cash,
      ),
    );
    final saved = (await repository.watchEntries(flockId).first).single;

    await repository.update(
      saved.id,
      FinancialEntryDraft(
        flockId: flockId,
        category: 'دارو',
        item: 'ویتامین',
        amount: const MoneyRial(3000),
        direction: FinanceDirection.expense,
        entryDate: DateTime.utc(2026, 1, 9),
        paymentMethod: PaymentMethod.check,
      ),
    );

    final entries = await repository.watchEntries(flockId).first;
    expect(entries, hasLength(1));
    expect(entries.single.id, saved.id);
    expect(entries.single.category, 'دارو');
    expect(entries.single.item, 'ویتامین');
    expect(entries.single.amount.value, 3000);
    expect(entries.single.paymentMethod, PaymentMethod.check);
    expect(entries.single.entryDate, DateTime.utc(2026, 1, 9));

    final summary = await repository.watchSummary(flockId).first;
    expect(summary.totalExpenses.value, 3000);
  });

  test('update rejects a negative amount', () async {
    await repository.save(
      FinancialEntryDraft(
        flockId: flockId,
        category: 'دان',
        amount: const MoneyRial(1000),
        direction: FinanceDirection.expense,
        entryDate: DateTime.utc(2026, 1, 2),
        paymentMethod: PaymentMethod.cash,
      ),
    );
    final saved = (await repository.watchEntries(flockId).first).single;

    expect(
      () => repository.update(
        saved.id,
        FinancialEntryDraft(
          flockId: flockId,
          category: 'دان',
          amount: const MoneyRial(-1),
          direction: FinanceDirection.expense,
          entryDate: DateTime.utc(2026, 1, 2),
          paymentMethod: PaymentMethod.cash,
        ),
      ),
      throwsArgumentError,
    );
  });

  test('watchEntries strips the legacy خرید: prefix from rows written before plan 012', () async {
    await database.into(database.financialEntries).insert(
          FinancialEntriesCompanion.insert(
            id: 'legacy-1',
            flockId: flockId.value,
            category: 'دان',
            amountRial: 1000,
            direction: FinanceDirection.expense.name,
            entryDate: DateTime.utc(2026, 1, 2),
            paymentMethod: PaymentMethod.cash.name,
            note: const Value('خرید: دان'),
            createdAt: DateTime.utc(2026, 1, 2),
          ),
        );

    final entries = await repository.watchEntries(flockId).first;
    expect(entries.single.item, 'دان');
    expect(entries.single.note, isNull);
  });

  test('saveAll inserts every draft in one call', () async {
    await repository.saveAll([
      FinancialEntryDraft(
        flockId: flockId,
        category: 'خوراک دام',
        item: 'ذرت',
        amount: const MoneyRial(500000),
        direction: FinanceDirection.expense,
        entryDate: DateTime.utc(2026, 1, 2),
        paymentMethod: PaymentMethod.cash,
      ),
      FinancialEntryDraft(
        flockId: flockId,
        category: 'خوراک دام',
        item: 'روغن',
        amount: const MoneyRial(200000),
        direction: FinanceDirection.expense,
        entryDate: DateTime.utc(2026, 1, 3),
        paymentMethod: PaymentMethod.cash,
      ),
    ]);

    final entries = await repository.watchEntries(flockId).first;
    expect(entries, hasLength(2));
    expect(entries.map((entry) => entry.item), containsAll(['ذرت', 'روغن']));

    final summary = await repository.watchSummary(flockId).first;
    expect(summary.totalExpenses.value, 700000);
  });

  test('saveAll rejects the whole batch if one draft has a negative amount', () async {
    expect(
      () => repository.saveAll([
        FinancialEntryDraft(
          flockId: flockId,
          category: 'خوراک دام',
          amount: const MoneyRial(1000),
          direction: FinanceDirection.expense,
          entryDate: DateTime.utc(2026, 1, 2),
          paymentMethod: PaymentMethod.cash,
        ),
        FinancialEntryDraft(
          flockId: flockId,
          category: 'خوراک دام',
          amount: const MoneyRial(-1),
          direction: FinanceDirection.expense,
          entryDate: DateTime.utc(2026, 1, 2),
          paymentMethod: PaymentMethod.cash,
        ),
      ]),
      throwsArgumentError,
    );

    final entries = await repository.watchEntries(flockId).first;
    expect(entries, isEmpty, reason: 'a rejected batch must save nothing, not just skip the bad row');
  });

  group('entries owned by a sale', () {
    late DriftSalesRepository sales;

    setUp(() {
      sales = DriftSalesRepository(
        database,
        now: () => DateTime.utc(2026, 2, 1),
      );
    });

    Future<Sale> sell() => sales.create(
          SaleDraft(
            flockId: flockId,
            date: DateTime.utc(2026, 1, 5),
            birds: 10,
            totalAmount: const MoneyRial(5000),
          ),
        );

    FinancialEntryDraft edited() => FinancialEntryDraft(
          flockId: flockId,
          category: 'فروش مرغ',
          amount: const MoneyRial(9999),
          direction: FinanceDirection.income,
          entryDate: DateTime.utc(2026, 1, 5),
          paymentMethod: PaymentMethod.cash,
        );

    test('an income entry created by a sale cannot be deleted or edited here',
        () async {
      final sale = await sell();

      for (final action in [
        () => repository.delete(sale.financialEntryId),
        () => repository.update(sale.financialEntryId, edited()),
      ]) {
        await expectLater(
          action(),
          throwsA(
            isA<StateError>().having(
              (e) => e.message,
              'message',
              CoreMessages.errorEntryOwnedBySale,
            ),
          ),
        );
      }

      final entry = await database.select(database.financialEntries).getSingle();
      expect(entry.amountRial, 5000);
      expect(await database.select(database.flockSales).get(), hasLength(1));
    });

    test('ordinary entries can still be edited and deleted', () async {
      await repository.save(edited());
      final entry = await database.select(database.financialEntries).getSingle();

      await repository.update(
        entry.id,
        FinancialEntryDraft(
          flockId: flockId,
          category: 'فروش کود',
          amount: const MoneyRial(1),
          direction: FinanceDirection.income,
          entryDate: DateTime.utc(2026, 1, 6),
          paymentMethod: PaymentMethod.cash,
        ),
      );
      expect(
        (await database.select(database.financialEntries).getSingle()).category,
        'فروش کود',
      );

      await repository.delete(entry.id);
      expect(await database.select(database.financialEntries).get(), isEmpty);
    });

    test('watchEntries marks sale-owned entries with the sale id', () async {
      final sale = await sell();
      await repository.save(edited());

      final entries = await repository.watchEntries(flockId).first;

      expect(entries, hasLength(2));
      final owned = entries.singleWhere((e) => e.id == sale.financialEntryId);
      final plain = entries.singleWhere((e) => e.id != sale.financialEntryId);
      expect(owned.saleId, sale.id);
      expect(plain.saleId, isNull);
    });

    test('the entry stream refreshes when a sale appears', () async {
      await repository.save(edited());
      final emissions = <List<FinancialEntry>>[];
      final sub = repository.watchEntries(flockId).listen(emissions.add);
      addTearDown(sub.cancel);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      final adoptable = await sales.adoptableIncomeFor(flockId);

      await sales.create(
        SaleDraft(
          flockId: flockId,
          date: DateTime.utc(2026, 1, 5),
          birds: 10,
          totalAmount: const MoneyRial(1),
          adoptEntryId: adoptable.single.id,
        ),
      );
      final deadline = DateTime.now().add(const Duration(seconds: 5));
      while (emissions.isEmpty || emissions.last.single.saleId == null) {
        if (DateTime.now().isAfter(deadline)) fail('stream never refreshed');
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
    });
  });
}
