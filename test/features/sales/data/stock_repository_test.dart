import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/database/app_database.dart' as db;
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';
import 'package:poultryfarm/features/sales/data/sales_repository.dart';
import 'package:poultryfarm/features/sales/data/stock_repository.dart';
import 'package:poultryfarm/features/sales/domain/sale_models.dart';

import '../../../support/database.dart';

const flockId = FlockId('flock-1');
DateTime day(int d) => DateTime.utc(2026, 1, d);

void main() {
  late db.AppDatabase database;
  late DriftSalesRepository sales;
  late DriftStockRepository stock;

  setUp(() async {
    database = newTestDatabase();
    await seedActiveFlock(database, initialBirds: 100);
    sales = DriftSalesRepository(database, now: () => DateTime.utc(2026, 2, 1));
    stock = DriftStockRepository(database);
  });

  tearDown(() => database.close());

  SaleDraft draft(int birds, int d) => SaleDraft(
    flockId: flockId,
    date: day(d),
    birds: birds,
    totalAmount: const MoneyRial(1000),
  );

  test('liveBirds counts mortality and sales cycle-wide', () async {
    await database.into(database.dailyFlockLogs).insert(
      db.DailyFlockLogsCompanion.insert(
        id: 'log-1',
        flockId: flockId.value,
        logDate: day(3),
        mortalityCount: 4,
        feedKg: 0,
        waterLiters: 0,
        lastEditedAt: day(3),
      ),
    );
    await sales.create(draft(30, 5));
    await sales.create(draft(20, 9));

    expect(await stock.liveBirds(flockId), 46);
    expect(await stock.soldBirds(flockId), 50);
  });

  test('liveBirds never goes below zero for legacy data', () async {
    await database.customStatement(
      'UPDATE flocks SET initial_birds = 5 WHERE id = ?',
      [flockId.value],
    );
    await database.into(database.dailyFlockLogs).insert(
      db.DailyFlockLogsCompanion.insert(
        id: 'log-1',
        flockId: flockId.value,
        logDate: day(3),
        mortalityCount: 9,
        feedKg: 0,
        waterLiters: 0,
        lastEditedAt: day(3),
      ),
    );

    expect(await stock.liveBirds(flockId), 0);
  });

  test('a flock with no sales has sold zero birds', () async {
    expect(await stock.soldBirds(flockId), 0);
  });

  test('watchSoldBirds re-emits after a sale and after a delete', () async {
    final emitted = <int>[];
    final sub = stock.watchSoldBirds(flockId).listen(emitted.add);
    addTearDown(sub.cancel);

    Future<void> until(int value) async {
      final deadline = DateTime.now().add(const Duration(seconds: 5));
      while (emitted.isEmpty || emitted.last != value) {
        if (DateTime.now().isAfter(deadline)) {
          fail('never saw $value in $emitted');
        }
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
    }

    await until(0);
    final sale = await sales.create(draft(30, 5));
    await until(30);
    await sales.delete(sale.id);
    await until(0);
    expect(emitted.last, 0);
  });
}
