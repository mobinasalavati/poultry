import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/database/app_database.dart'
    hide Farm, Flock, FlockCloseout;
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/features/daily_logs/data/daily_log_repository.dart';
import 'package:poultryfarm/features/daily_logs/domain/daily_log_models.dart';
import 'package:poultryfarm/features/finance/data/finance_repository.dart';
import 'package:poultryfarm/features/finance/domain/finance_models.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';
import 'package:poultryfarm/features/reports/data/all_farms_report_source.dart';

import '../../../support/database.dart';

void main() {
  late AppDatabase database;
  late DriftAllFarmsReportSource source;

  setUp(() async {
    database = newTestDatabase();
    source = DriftAllFarmsReportSource(database);
    // Farm A is active; farm B is archived (its flock is completed).
    await seedActiveFlock(database, id: 'flock-a', farmId: 'farm-a');
    await seedActiveFlock(database, id: 'flock-b', farmId: 'farm-b');
    await (database.update(
      database.flocks,
    )..where((flock) => flock.id.equals('flock-b'))).write(
      const FlocksCompanion(status: Value('completed')),
    );
    await (database.update(
      database.farms,
    )..where((farm) => farm.id.equals('farm-b'))).write(
      const FarmsCompanion(status: Value('archived')),
    );
  });

  tearDown(() => database.close());

  Future<void> entry(String flockId, int amount, int day) {
    return DriftFinanceRepository(database).save(
      FinancialEntryDraft(
        flockId: FlockId(flockId),
        category: 'فروش',
        amount: MoneyRial(amount),
        direction: FinanceDirection.income,
        entryDate: DateTime.utc(2026, 1, day),
        paymentMethod: PaymentMethod.cash,
      ),
    );
  }

  Future<void> log(String flockId, int mortality, int day) {
    return DriftDailyLogRepository(database).upsert(
      DailyLogDraft(
        flockId: FlockId(flockId),
        date: DateTime.utc(2026, 1, day),
        mortalityCount: mortality,
        feedKg: 1,
        waterLiters: 1,
      ),
    );
  }

  test('watchEntries returns every farm\'s entries, archived farms included, '
      'newest first', () async {
    await entry('flock-a', 100, 2);
    await entry('flock-b', 200, 5);
    await entry('flock-a', 300, 9);

    final entries = await source.watchEntries().first;

    expect(entries.map((e) => e.amount.value), [300, 200, 100]);
    expect(entries.map((e) => e.flockId.value), [
      'flock-a',
      'flock-b',
      'flock-a',
    ]);
  });

  test('watchLogs returns the logs of every flock', () async {
    await log('flock-a', 1, 2);
    await log('flock-b', 2, 3);

    final logs = await source.watchLogs().first;

    expect(logs.map((l) => l.flockId.value).toSet(), {'flock-a', 'flock-b'});
    expect(logs.map((l) => l.mortalityCount).fold<int>(0, (a, b) => a + b), 3);
  });

  test('both streams follow later writes', () async {
    final next = source.watchEntries().firstWhere((list) => list.length == 1);
    await entry('flock-b', 50, 4);
    expect((await next).single.amount.value, 50);
  });
}
