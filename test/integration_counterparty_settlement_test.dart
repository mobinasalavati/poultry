import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/backup/backup_crypto.dart';
import 'package:poultryfarm/core/backup/backup_service.dart';
import 'package:poultryfarm/core/backup/database_backup_data.dart';
import 'package:poultryfarm/core/database/app_database.dart' as db;
import 'package:poultryfarm/core/messages.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/features/finance/application/finance_controller.dart';
import 'package:poultryfarm/features/finance/application/settlement_controller.dart';
import 'package:poultryfarm/features/finance/data/counterparty_repository.dart';
import 'package:poultryfarm/features/finance/data/finance_repository.dart';
import 'package:poultryfarm/features/finance/data/settlement_repository.dart';
import 'package:poultryfarm/features/finance/domain/finance_models.dart';
import 'package:poultryfarm/features/finance/domain/settlement_models.dart';
import 'package:poultryfarm/features/flocks/data/flock_repository.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';
import 'package:poultryfarm/features/sales/application/sales_controller.dart';
import 'package:poultryfarm/features/sales/data/sales_repository.dart';
import 'package:poultryfarm/features/sales/data/stock_repository.dart';
import 'package:poultryfarm/features/sales/domain/sale_models.dart';

import 'generated_migrations/schema.dart';
import 'support/database.dart';

/// End to end through the real repositories and controllers (a real in-memory
/// database, plain `test()` — see KNOWN_ISSUES.md): credit sales, shared
/// settlement documents, backup and the close-out interplay.
void main() {
  // Restores and migrations deliberately open a second in-memory database.
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  const flock1 = FlockId('flock-1');
  const flock2 = FlockId('flock-2');
  final now = DateTime.utc(2026, 2, 1);
  DateTime day(int d) => DateTime.utc(2026, 1, d);

  late db.AppDatabase database;
  late DriftFinanceRepository financeRepository;
  late FinanceController finance;
  late SalesController sales;
  late SettlementController settlements;
  late DriftCounterpartyRepository people;
  late String buyer;
  late String other;

  setUp(() async {
    database = newTestDatabase();
    addTearDown(database.close);
    await seedActiveFlock(database, initialBirds: 1000);
    await seedActiveFlock(
      database,
      id: 'flock-2',
      farmId: 'farm-2',
      initialBirds: 500,
    );
    financeRepository = DriftFinanceRepository(database, now: () => now);
    finance = FinanceController(financeRepository);
    sales = SalesController(
      DriftSalesRepository(database, now: () => now),
      DriftStockRepository(database),
    );
    settlements = SettlementController(
      DriftSettlementRepository(database, now: () => now),
      now: () => now,
    );
    people = DriftCounterpartyRepository(database);
    buyer = (await people.create(const CounterpartyDraft(name: 'خریدار'))).id;
    other = (await people.create(const CounterpartyDraft(name: 'دیگری'))).id;
  });

  Future<CounterpartyBalance> balanceOf(
    DriftCounterpartyRepository repository,
    String id,
  ) async {
    final all = await repository.watchBalances().first;
    return all.singleWhere((balance) => balance.counterparty.id == id);
  }

  SaleDraft saleDraft({
    required int amount,
    int birds = 100,
    DealSettlement? settlement,
    DateTime? dueDate,
  }) => SaleDraft(
    flockId: flock1,
    date: day(10),
    birds: birds,
    totalAmount: MoneyRial(amount),
    settlement: settlement,
    dueDate: dueDate,
  );

  FinancialEntryDraft dealDraft({
    required FlockId flockId,
    required FinanceDirection direction,
    required int amount,
    DealSettlement? settlement,
    DateTime? entryDate,
  }) => FinancialEntryDraft(
    flockId: flockId,
    category: direction == FinanceDirection.income ? 'فروش' : 'خوراک',
    item: 'مورد',
    amount: MoneyRial(amount),
    direction: direction,
    entryDate: entryDate ?? day(10),
    settlement: settlement,
  );

  SettlementDraft receipt({
    required String counterpartyId,
    required int amount,
    required List<(String, int)> shares,
    DateTime? date,
    SettlementDirection direction = SettlementDirection.receipt,
  }) => SettlementDraft(
    direction: direction,
    counterpartyId: counterpartyId,
    date: date ?? day(20),
    amount: MoneyRial(amount),
    method: SettlementMethod.cash,
    allocations: [
      for (final (entryId, share) in shares)
        SettlementAllocationDraft(entryId: entryId, amount: MoneyRial(share)),
    ],
  );

  Future<List<db.FinancialEntry>> entries() =>
      database.select(database.financialEntries).get();
  Future<List<db.Settlement>> documents() =>
      database.select(database.settlements).get();
  Future<List<db.SettlementAllocation>> shares() =>
      database.select(database.settlementAllocations).get();

  test('spec scenario: sale 100M, receive 30M, owe 70M; the next receipt '
      'only lowers that', () async {
    await sales.save(
      saleDraft(
        amount: 100000000,
        settlement: DealSettlement(
          counterpartyId: buyer,
          paid: const MoneyRial(30000000),
        ),
        dueDate: day(30),
      ),
    );
    final entry = (await entries()).single;
    expect((await balanceOf(people, buyer)).receivable.value, 70000000);

    await settlements.create(
      receipt(
        counterpartyId: buyer,
        amount: 20000000,
        shares: [(entry.id, 20000000)],
      ),
    );

    expect((await balanceOf(people, buyer)).receivable.value, 50000000);
    final sale = (await entries()).single;
    expect(sale.amountRial, 100000000, reason: 'the total never moves');
  });

  test('one receipt of 50M settles a deal of farm A and a deal of farm B; '
      'the document exists once; the balance drops by exactly 50M', () async {
    await finance.saveFinancialEntry(
      dealDraft(
        flockId: flock1,
        direction: FinanceDirection.income,
        amount: 40000000,
        settlement: DealSettlement(
          counterpartyId: buyer,
          paid: const MoneyRial(0),
        ),
      ),
    );
    await finance.saveFinancialEntry(
      dealDraft(
        flockId: flock2,
        direction: FinanceDirection.income,
        amount: 30000000,
        settlement: DealSettlement(
          counterpartyId: buyer,
          paid: const MoneyRial(0),
        ),
      ),
    );
    final all = await entries();
    final a = all.singleWhere((e) => e.flockId == 'flock-1');
    final b = all.singleWhere((e) => e.flockId == 'flock-2');
    final before = (await balanceOf(people, buyer)).receivable.value;
    expect(before, 70000000);

    await settlements.create(
      receipt(
        counterpartyId: buyer,
        amount: 50000000,
        shares: [(a.id, 30000000), (b.id, 20000000)],
      ),
    );

    expect(await documents(), hasLength(1));
    expect(await shares(), hasLength(2));
    expect(
      before - (await balanceOf(people, buyer)).receivable.value,
      50000000,
    );
  });

  test('a payment settles an expense deal and the payable falls', () async {
    await finance.saveFinancialEntry(
      dealDraft(
        flockId: flock1,
        direction: FinanceDirection.expense,
        amount: 8000000,
        settlement: DealSettlement(
          counterpartyId: buyer,
          paid: const MoneyRial(0),
        ),
      ),
    );
    expect((await balanceOf(people, buyer)).payable.value, 8000000);
    final entry = (await entries()).single;

    await settlements.create(
      receipt(
        counterpartyId: buyer,
        amount: 3000000,
        shares: [(entry.id, 3000000)],
        direction: SettlementDirection.payment,
      ),
    );

    final balance = await balanceOf(people, buyer);
    expect(balance.payable.value, 5000000);
    expect(balance.receivable.value, 0);
  });

  test('a cash deal creates one document and one allocation; correcting its '
      'total and deleting it leave no orphan document', () async {
    await finance.saveFinancialEntry(
      dealDraft(
        flockId: flock1,
        direction: FinanceDirection.income,
        amount: 1000,
        settlement: const DealSettlement(paid: MoneyRial(1000)),
      ),
    );
    expect(await documents(), hasLength(1));
    expect(await shares(), hasLength(1));
    final entry = (await entries()).single;

    await finance.updateFinancialEntry(
      entry.id,
      dealDraft(
        flockId: flock1,
        direction: FinanceDirection.income,
        amount: 1500,
      ),
    );
    expect((await documents()).single.amountRial, 1500);
    expect((await shares()).single.amountRial, 1500);

    await finance.deleteEntry(entry.id);
    expect(await entries(), isEmpty);
    expect(await documents(), isEmpty);
    expect(await shares(), isEmpty);
  });

  test('an unreviewed sale stays out of the balance until settleLegacyEntry, '
      'then enters it', () async {
    await sales.save(saleDraft(amount: 9000000));
    final entry = (await entries()).single;
    expect(entry.settlementState, 'unreviewed');
    expect(
      (await balanceOf(people, buyer)).receivable.value,
      0,
      reason: 'an unreviewed deal is outside every balance',
    );

    await settlements.settleLegacyEntry(
      entry.id,
      DealSettlement(counterpartyId: buyer, paid: const MoneyRial(0)),
      dueDate: day(25),
    );

    expect((await balanceOf(people, buyer)).receivable.value, 9000000);
  });

  group('backup', () {
    Future<void> restoreInto(db.AppDatabase target) async {
      final service = BackupService(
        crypto: BackupCrypto(),
        exportData: () => exportDatabaseData(database),
        replaceData: (data) => replaceDatabaseData(target, data),
        verifyPin: (_) async => true,
        now: () => now,
      );
      final bytes = await service.exportBackup(password: 'secret123');
      await service.restoreBackup(
        bytes,
        password: 'secret123',
        currentPin: '1234',
      );
    }

    test('export, wipe, restore keeps balances identical', () async {
      await sales.save(
        saleDraft(
          amount: 100000000,
          settlement: DealSettlement(
            counterpartyId: buyer,
            paid: const MoneyRial(30000000),
          ),
          dueDate: day(30),
        ),
      );
      await finance.saveFinancialEntry(
        dealDraft(
          flockId: flock2,
          direction: FinanceDirection.expense,
          amount: 5000000,
          settlement: DealSettlement(
            counterpartyId: other,
            paid: const MoneyRial(0),
          ),
        ),
      );
      final expected = await people.watchBalances().first;

      final restored = newTestDatabase();
      addTearDown(restored.close);
      await restoreInto(restored);

      final after = await DriftCounterpartyRepository(restored)
          .watchBalances()
          .first;
      expect(after, expected);
      expect(await restored.select(restored.settlements).get(), hasLength(1));
    });

    test('a cash deal\'s origin document edited to also pay a second deal '
        'keeps both balances right, protects the first deal from deletion '
        'and restores from a backup', () async {
      await finance.saveFinancialEntry(
        dealDraft(
          flockId: flock1,
          direction: FinanceDirection.income,
          amount: 50000000,
          settlement: DealSettlement(
            counterpartyId: buyer,
            paid: const MoneyRial(50000000),
          ),
        ),
      );
      await finance.saveFinancialEntry(
        dealDraft(
          flockId: flock1,
          direction: FinanceDirection.income,
          amount: 50000000,
          settlement: DealSettlement(
            counterpartyId: buyer,
            paid: const MoneyRial(0),
          ),
        ),
      );
      final all = await entries();
      final origin = (await documents()).single;
      final firstId = origin.originEntryId!;
      final secondId = all.firstWhere((e) => e.id != firstId).id;

      await settlements.update(
        origin.id,
        receipt(
          counterpartyId: buyer,
          amount: 70000000,
          date: day(10),
          shares: [(firstId, 50000000), (secondId, 20000000)],
        ),
      );

      expect((await balanceOf(people, buyer)).receivable.value, 30000000);
      await expectLater(
        financeRepository.delete(firstId),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            CoreMessages.errorEntryHasSettlements,
          ),
        ),
      );

      final restored = newTestDatabase();
      addTearDown(restored.close);
      await restoreInto(restored);
      expect(
        (await balanceOf(
          DriftCounterpartyRepository(restored),
          buyer,
        )).receivable.value,
        30000000,
      );
    });
  });

  test('closing the cycle does not block a late buyer change, a late total '
      'correction or a late receipt', () async {
    await sales.save(
      saleDraft(
        amount: 100000000,
        birds: 1000,
        settlement: DealSettlement(
          counterpartyId: buyer,
          paid: const MoneyRial(30000000),
        ),
      ),
    );
    await DriftFlockRepository(
      database,
      now: () => now,
    ).complete(flock1, day(20));
    final saleRow = await database.select(database.flockSales).getSingle();

    // Late buyer change and late total correction (a completed flock edits
    // only the amount, the note, and now the buyer and due date).
    await sales.save(
      saleDraft(
        amount: 120000000,
        birds: 1000,
        settlement: DealSettlement(
          counterpartyId: other,
          paid: const MoneyRial(0),
        ),
        dueDate: day(28),
      ),
      editingId: saleRow.id,
    );
    final entry = (await entries()).single;
    expect(entry.counterpartyId, other);
    expect(entry.amountRial, 120000000);

    await settlements.create(
      receipt(
        counterpartyId: other,
        amount: 20000000,
        shares: [(entry.id, 20000000)],
        date: day(25),
      ),
    );
    expect((await balanceOf(people, other)).receivable.value, 70000000);
  });

  test('a v4 database (entries, a sale, a closed flock) opens at v5 and keeps '
      'its data', () async {
    final verifier = SchemaVerifier(GeneratedHelper());
    final schema = await verifier.schemaAt(4);
    final raw = schema.rawDatabase;
    raw.execute(
      'INSERT INTO app_profiles (id, display_name, currency_unit, feed_unit, '
      'water_unit, locale, biometric_enabled, last_selected_farm_id, '
      'created_at, updated_at) '
      "VALUES ('p', 'مزرعه', 'rial', 'kilogram', 'liter', 'fa', 0, 'farm-1', "
      '1700000000, 1700000000)',
    );
    raw.execute(
      'INSERT INTO farms (id, name, kind, status, created_at, updated_at) '
      "VALUES ('farm-1', 'مزرعه', 'owned', 'active', 1700000000, 1700000000)",
    );
    raw.execute(
      'INSERT INTO flocks (id, farm_id, name, initial_birds, arrival_date, '
      'status, created_at, updated_at) '
      "VALUES ('f-1', 'farm-1', 'گله', 100, 1700000000, 'completed', "
      '1700000000, 1700000000)',
    );
    raw.execute(
      'INSERT INTO financial_entries (id, flock_id, category, amount_rial, '
      'direction, entry_date, payment_method, note, created_at) '
      "VALUES ('fin-1', 'f-1', 'saleIncome', 5000000, 'income', 1700086400, "
      "'cash', 'فروش', 1700086400)",
    );
    raw.execute(
      'INSERT INTO flock_sales (id, flock_id, sale_date, birds, '
      'total_weight_kg, total_amount_rial, financial_entry_id, entry_adopted, '
      'note, created_at, updated_at) '
      "VALUES ('sale-1', 'f-1', 1700086400, 10, 20.0, 5000000, 'fin-1', 0, "
      'NULL, 1700086400, 1700086400)',
    );

    final upgraded = db.AppDatabase(schema.newConnection());
    addTearDown(upgraded.close);

    final entry = await upgraded.select(upgraded.financialEntries).getSingle();
    expect(entry.amountRial, 5000000);
    expect(entry.settlementState, 'unreviewed');
    expect(entry.counterpartyId, isNull);
    expect(await upgraded.select(upgraded.flockSales).get(), hasLength(1));
    expect(await upgraded.select(upgraded.settlements).get(), isEmpty);
  });
}
