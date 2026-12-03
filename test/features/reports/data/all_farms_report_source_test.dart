import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/database/app_database.dart'
    hide Farm, Flock, FlockCloseout;
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/features/daily_logs/data/daily_log_repository.dart';
import 'package:poultryfarm/features/daily_logs/domain/daily_log_models.dart';
import 'package:poultryfarm/features/finance/data/counterparty_repository.dart';
import 'package:poultryfarm/features/finance/data/finance_repository.dart';
import 'package:poultryfarm/features/finance/data/settlement_repository.dart';
import 'package:poultryfarm/features/finance/domain/finance_models.dart';
import 'package:poultryfarm/features/finance/domain/settlement_models.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';
import 'package:poultryfarm/features/reports/data/all_farms_report_source.dart';
import 'package:poultryfarm/features/reports/domain/report_financial_models.dart';

import '../../../support/database.dart';
import '../../../support/farm_fakes.dart';

void main() {
  late AppDatabase database;
  late DriftAllFarmsReportSource source;

  setUp(() async {
    database = newTestDatabase();
    source = DriftAllFarmsReportSource(database);
    // Farm A is active; farm B is archived (its flock is completed).
    await seedActiveFlock(database, id: 'flock-a', farmId: 'farm-a');
    await seedActiveFlock(database, id: 'flock-b', farmId: 'farm-b');
    await (database.update(database.flocks)
          ..where((flock) => flock.id.equals('flock-b')))
        .write(const FlocksCompanion(status: Value('completed')));
    await (database.update(database.farms)
          ..where((farm) => farm.id.equals('farm-b')))
        .write(const FarmsCompanion(status: Value('archived')));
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

  group('allocations and flock farms', () {
    final now = DateTime.utc(2026, 3, 1);
    late String buyer;

    setUp(() async {
      buyer = (await DriftCounterpartyRepository(
        database,
      ).create(const CounterpartyDraft(name: 'خریدار'))).id;
    });

    Future<String> creditDeal(String flockId, int amount, int day) async {
      await DriftFinanceRepository(database, now: () => now).save(
        FinancialEntryDraft(
          flockId: FlockId(flockId),
          category: 'فروش',
          amount: MoneyRial(amount),
          direction: FinanceDirection.income,
          entryDate: DateTime.utc(2026, 1, day),
          paymentMethod: PaymentMethod.credit,
          settlement: DealSettlement(
            counterpartyId: buyer,
            paid: const MoneyRial(0),
          ),
        ),
      );
      final rows = await database.select(database.financialEntries).get();
      return rows
          .singleWhere(
            (row) =>
                row.flockId == flockId &&
                row.amountRial == amount &&
                row.entryDate.toUtc() == DateTime.utc(2026, 1, day),
          )
          .id;
    }

    SettlementDraft receipt(int day, List<(String, int)> shares) {
      return SettlementDraft(
        direction: SettlementDirection.receipt,
        counterpartyId: buyer,
        date: DateTime.utc(2026, 2, day),
        amount: MoneyRial(shares.fold<int>(0, (sum, s) => sum + s.$2)),
        method: SettlementMethod.cash,
        allocations: [
          for (final (entryId, amount) in shares)
            SettlementAllocationDraft(
              entryId: entryId,
              amount: MoneyRial(amount),
            ),
        ],
      );
    }

    DriftSettlementRepository documents() =>
        DriftSettlementRepository(database, now: () => now);

    test('allocations carry the document date and the share', () async {
      final deal = await creditDeal('flock-a', 1000, 5);
      await documents().create(receipt(10, [(deal, 400)]));

      final allocations = await source.watchAllocations().first;

      expect(allocations, hasLength(1));
      expect(allocations.single.entryId, deal);
      expect(allocations.single.date.toUtc(), DateTime.utc(2026, 2, 10));
      expect(allocations.single.amount, const MoneyRial(400));
    });

    test(
      'a document paying two deals yields one allocation per deal',
      () async {
        final a = await creditDeal('flock-a', 1000, 5);
        final b = await creditDeal('flock-b', 500, 6);
        await documents().create(receipt(12, [(a, 300), (b, 200)]));

        final allocations = await source.watchAllocations().first;

        expect(
          {for (final x in allocations) x.entryId: x.amount.value},
          {a: 300, b: 200},
        );
        expect(allocations.map((x) => x.date.toUtc()).toSet(), {
          DateTime.utc(2026, 2, 12),
        });
      },
    );

    test('deleting a document removes its allocations', () async {
      final deal = await creditDeal('flock-a', 1000, 5);
      final document = await documents().create(receipt(10, [(deal, 400)]));
      expect(await source.watchAllocations().first, hasLength(1));

      await documents().delete(document.id);

      expect(await source.watchAllocations().first, isEmpty);
    });

    test(
      "moving a document's share to another deal shows the new entry id",
      () async {
        final a = await creditDeal('flock-a', 1000, 5);
        final b = await creditDeal('flock-a', 800, 6);
        final document = await documents().create(receipt(10, [(a, 400)]));

        await documents().update(document.id, receipt(10, [(b, 400)]));

        final allocations = await source.watchAllocations().first;
        expect(allocations.map((x) => x.entryId), [b]);
      },
    );

    test('flock farms list every flock with its farm name, archived farms '
        'included', () async {
      await (database.update(database.farms)
            ..where((farm) => farm.id.equals('farm-a')))
          .write(const FarmsCompanion(name: Value('مرغداری الف')));
      await (database.update(database.farms)
            ..where((farm) => farm.id.equals('farm-b')))
          .write(const FarmsCompanion(name: Value('مرغداری ب')));

      final flockFarms = await source.watchFlockFarms().first;

      final byFlock = {for (final item in flockFarms) item.flockId.value: item};
      expect(byFlock.keys.toSet(), {'flock-a', 'flock-b'});
      expect(byFlock['flock-a']!.farmName, 'مرغداری الف');
      expect(byFlock['flock-a']!.farmId.value, 'farm-a');
      expect(byFlock['flock-b']!.farmName, 'مرغداری ب');
    });
  });

  group('FakeAllFarmsReportSource', () {
    ReportAllocation share(int amount) => ReportAllocation(
      entryId: 'e',
      date: DateTime.utc(2026, 1, 2),
      amount: MoneyRial(amount),
    );

    test('setAllocations pushes to an open watchAllocations stream', () async {
      final fake = FakeAllFarmsReportSource(allocations: [share(1)]);
      final seen = <int>[];
      final subscription = fake.watchAllocations().listen(
        (list) => seen.add(list.fold<int>(0, (s, a) => s + a.amount.value)),
      );
      await pumpEventQueue();
      fake.setAllocations([share(7)]);
      await pumpEventQueue();

      expect(seen, [1, 7]);
      await subscription.cancel();
    });

    test(
      'hasAllocationListener is false after the subscription is cancelled',
      () async {
        final fake = FakeAllFarmsReportSource();
        expect(fake.hasAllocationListener, isFalse);
        final subscription = fake.watchAllocations().listen((_) {});
        await pumpEventQueue();
        expect(fake.hasAllocationListener, isTrue);

        await subscription.cancel();

        expect(fake.hasAllocationListener, isFalse);
      },
    );
  });
}
