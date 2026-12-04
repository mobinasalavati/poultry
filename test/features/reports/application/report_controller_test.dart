import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/database/app_database.dart'
    show AppDatabase, FlockCloseoutsCompanion;
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/features/daily_logs/data/daily_log_repository.dart';
import 'package:poultryfarm/features/daily_logs/domain/daily_log_models.dart';
import 'package:poultryfarm/features/finance/data/finance_repository.dart';
import 'package:poultryfarm/features/finance/domain/finance_models.dart';
import 'package:poultryfarm/features/flocks/data/flock_repository.dart';
import 'package:poultryfarm/features/farms/data/farm_repository.dart';
import 'package:poultryfarm/features/farms/domain/farm_models.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';
import 'package:poultryfarm/features/reports/application/report_controller.dart';
import 'package:poultryfarm/features/reports/data/all_farms_report_source.dart';
import 'package:poultryfarm/features/reports/domain/report_event_models.dart';
import 'package:poultryfarm/features/reports/domain/report_financial_models.dart';
import 'package:poultryfarm/features/reports/domain/report_models.dart';
import 'package:poultryfarm/features/sales/data/sales_repository.dart';
import 'package:poultryfarm/features/sales/data/stock_repository.dart';
import 'package:poultryfarm/features/sales/domain/sale_models.dart';
import 'package:shamsi_date/shamsi_date.dart';

import '../../../support/database.dart' show seedFarm;
import '../../../support/farm_fakes.dart';
import '../../../support/fakes.dart';

const _scope = FarmReportScope(FarmId('farm-1'));

void main() {
  test('returns an empty state when there is no active flock', () async {
    final controller = ReportController(
      stockRepository: FakeStockRepository(),
      farmRepository: FakeFarmRepository([fakeFarm('farm-1')]),
      allFarmsSource: FakeAllFarmsReportSource(),

      flockRepository: _FakeFlockRepository(null),
      dailyLogRepository: _FakeDailyLogRepository(),
      financeRepository: _FakeFinanceRepository(),
    );

    final state = await controller.watchReport(scope: _scope).first;
    expect(state.flock, isNull);
    expect(state.period, ReportPeriod.monthly);
  });

  test('aggregates daily and financial values for the active flock', () async {
    final flock = _flock();
    final summary = const FinanceSummary(
      totalExpenses: MoneyRial(150),
      totalIncome: MoneyRial(400),
    );
    final controller = ReportController(
      stockRepository: FakeStockRepository(),
      farmRepository: FakeFarmRepository([fakeFarm('farm-1')]),
      allFarmsSource: FakeAllFarmsReportSource(),

      flockRepository: _FakeFlockRepository(flock),
      dailyLogRepository: _FakeDailyLogRepository([
        _log(flock.id, mortalityCount: 3, feedKg: 12.5, waterLiters: 20),
        _log(flock.id, mortalityCount: 2, feedKg: 10, waterLiters: 18),
      ]),
      financeRepository: _FakeFinanceRepository(summary),
    );

    // The fixture rows are dated in January 2026 (see `_log`), so anchor the
    // report on that month explicitly rather than leaning on the retired
    // "no arguments means lifetime totals" path.
    final report = await controller
        .watchReport(scope: _scope, now: DateTime.utc(2026, 1, 15))
        .first;

    expect(report.flock?.initialBirds, 100);
    expect(report.dailyRecordCount, 2);
    expect(report.totalMortality, 5);
    expect(report.totalFeedKg, 22.5);
    expect(report.totalWaterLiters, 38);
    expect(report.financeSummary, summary);
  });

  test('builds Iranian report periods from Jalali calendar boundaries', () {
    final now = DateTime(2026, 3, 25);
    final nowJalali = Jalali.fromDateTime(now);

    expect(
      ReportRange.forPeriod(ReportPeriod.daily, now: now).start,
      DateTime(2026, 3, 25),
    );

    final week = ReportRange.forPeriod(ReportPeriod.weekly, now: now);
    // Jalali weekDay: 1 = شنبه (Saturday) .. 7 = جمعه (Friday).
    expect(Jalali.fromDateTime(week.start).weekDay, 1);
    expect(week.end.difference(week.start).inDays, 7);
    expect(week.contains(now), isTrue);

    final month = ReportRange.forPeriod(ReportPeriod.monthly, now: now);
    final monthStart = Jalali.fromDateTime(month.start);
    expect(monthStart.day, 1);
    expect(monthStart.month, nowJalali.month);
    expect(monthStart.year, nowJalali.year);
    expect(
      Jalali.fromDateTime(month.end.subtract(const Duration(days: 1))).month,
      nowJalali.month,
    );
    expect(month.contains(now), isTrue);

    final year = ReportRange.forPeriod(ReportPeriod.yearly, now: now);
    expect(year.start, Jalali(nowJalali.year, 1, 1).toDateTime());
    expect(year.end, Jalali(nowJalali.year + 1, 1, 1).toDateTime());
    expect(year.contains(now), isTrue);
  });

  test(
    'financial totals exclude entries outside the selected period',
    () async {
      final flock = _flock();
      final now = DateTime(2026, 3, 15);
      final range = ReportRange.forPeriod(ReportPeriod.monthly, now: now);
      final controller = ReportController(
        stockRepository: FakeStockRepository(),
        farmRepository: FakeFarmRepository([fakeFarm('farm-1')]),
        allFarmsSource: FakeAllFarmsReportSource(),

        flockRepository: _FakeFlockRepository(flock),
        dailyLogRepository: _FakeDailyLogRepository(),
        financeRepository: _FakeFinanceRepository.dated([
          _financeEntry(
            range.start.add(const Duration(days: 5)),
            amount: 500,
            direction: FinanceDirection.income,
          ),
          // Three months earlier - well outside the selected monthly period.
          _financeEntry(
            DateTime.utc(2025, 12, 10),
            amount: 1000000,
            direction: FinanceDirection.expense,
          ),
        ]),
      );

      final report = await controller
          .watchReport(scope: _scope, period: ReportPeriod.monthly, now: now)
          .first;

      expect(report.financeSummary?.totalIncome.value, 500);
      expect(report.financeSummary?.totalExpenses.value, 0);
    },
  );

  test('financeEntries mirrors financeSummary\'s period scoping', () async {
    final flock = _flock();
    final now = DateTime(2026, 3, 15);
    final range = ReportRange.forPeriod(ReportPeriod.monthly, now: now);
    final controller = ReportController(
      stockRepository: FakeStockRepository(),
      farmRepository: FakeFarmRepository([fakeFarm('farm-1')]),
      allFarmsSource: FakeAllFarmsReportSource(),

      flockRepository: _FakeFlockRepository(flock),
      dailyLogRepository: _FakeDailyLogRepository(),
      financeRepository: _FakeFinanceRepository.dated([
        _financeEntry(
          range.start.add(const Duration(days: 5)),
          amount: 500,
          direction: FinanceDirection.income,
        ),
        // Three months earlier - well outside the selected monthly period.
        _financeEntry(
          DateTime.utc(2025, 12, 10),
          amount: 1000000,
          direction: FinanceDirection.expense,
        ),
      ]),
    );

    final report = await controller
        .watchReport(scope: _scope, period: ReportPeriod.monthly, now: now)
        .first;

    expect(report.financeEntries, hasLength(1));
    expect(report.financeEntries.single.amount.value, 500);
    expect(report.financeEntries.single.direction, FinanceDirection.income);
  });

  test('dailyLogs mirrors financeEntries\' period scoping', () async {
    final flock = _flock();
    final now = DateTime(2026, 3, 15);
    final range = ReportRange.forPeriod(ReportPeriod.monthly, now: now);
    final controller = ReportController(
      stockRepository: FakeStockRepository(),
      farmRepository: FakeFarmRepository([fakeFarm('farm-1')]),
      allFarmsSource: FakeAllFarmsReportSource(),

      flockRepository: _FakeFlockRepository(flock),
      dailyLogRepository: _FakeDailyLogRepository([
        DailyLog(
          flockId: flock.id,
          date: range.start.add(const Duration(days: 5)),
          mortalityCount: 3,
          feedKg: 10,
          waterLiters: 15,
        ),
        // Three months earlier - well outside the selected monthly period.
        DailyLog(
          flockId: flock.id,
          date: DateTime.utc(2025, 12, 10),
          mortalityCount: 99,
          feedKg: 1,
          waterLiters: 1,
        ),
      ]),
      financeRepository: _FakeFinanceRepository(),
    );

    final report = await controller
        .watchReport(scope: _scope, period: ReportPeriod.monthly, now: now)
        .first;

    expect(report.dailyLogs, hasLength(1));
    expect(report.dailyLogs.single.mortalityCount, 3);
  });

  test('financial totals include the inclusive range start and exclude the exclusive range end', () async {
    final flock = _flock();
    final now = DateTime(2026, 3, 15);
    final range = ReportRange.forPeriod(ReportPeriod.monthly, now: now);
    final controller = ReportController(
      stockRepository: FakeStockRepository(),
      farmRepository: FakeFarmRepository([fakeFarm('farm-1')]),
      allFarmsSource: FakeAllFarmsReportSource(),

      flockRepository: _FakeFlockRepository(flock),
      dailyLogRepository: _FakeDailyLogRepository(),
      financeRepository: _FakeFinanceRepository.dated([
        _financeEntry(
          range.start,
          amount: 700,
          direction: FinanceDirection.income,
        ),
        // Exactly midnight on the first day of the next month - must be excluded.
        _financeEntry(
          range.end,
          amount: 999999,
          direction: FinanceDirection.income,
        ),
      ]),
    );

    final report = await controller
        .watchReport(scope: _scope, period: ReportPeriod.monthly, now: now)
        .first;

    expect(report.financeSummary?.totalIncome.value, 700);
  });

  test('falls back to the empty state when the reported flock is completed, and '
      'picks up the next flock on the same subscription', () async {
    final first = _flock();
    final second = Flock(
      farmId: const FarmId('farm-1'),
      id: const FlockId('flock-2'),
      name: 'گله دوم',
      initialBirds: 250,
      arrivalDate: DateTime.utc(2026, 1, 20),
      status: FlockStatus.active,
    );
    final flockRepository = _FakeFlockRepository(first);
    addTearDown(flockRepository.dispose);
    final controller = ReportController(
      stockRepository: FakeStockRepository(),
      farmRepository: FakeFarmRepository([fakeFarm('farm-1')]),
      allFarmsSource: FakeAllFarmsReportSource(),

      flockRepository: flockRepository,
      dailyLogRepository: _FakeDailyLogRepository([
        _log(first.id, mortalityCount: 3, feedKg: 12.5, waterLiters: 20),
      ]),
      financeRepository: _FakeFinanceRepository(
        const FinanceSummary(
          totalExpenses: MoneyRial(150),
          totalIncome: MoneyRial(400),
        ),
      ),
    );

    final emissions = <ReportState>[];
    var closed = false;
    final subscription = controller
        .watchReport(
          scope: _scope,
          period: ReportPeriod.monthly,
          now: DateTime.utc(2026, 1, 15),
        )
        .listen(emissions.add, onDone: () => closed = true);
    addTearDown(subscription.cancel);

    await _waitFor(
      () => emissions.isNotEmpty && emissions.last.flock?.id == first.id,
    );
    expect(emissions.last.dailyRecordCount, 1);

    // The flock is completed, so watchActiveFor() reports no active flock. The
    // report must fall back to its empty state rather than stay stuck on the
    // completed flock's live data — and must not close.
    flockRepository.setActive(null);
    await _waitFor(() => emissions.last.flock == null);
    expect(emissions.last.dailyRecordCount, 0);
    expect(emissions.last.financeSummary, isNull);
    expect(emissions.last.period, ReportPeriod.monthly);
    expect(
      closed,
      isFalse,
      reason: '"no active flock" must be a state, not a terminal event',
    );

    // A new cycle starts; the same subscription must report on it.
    flockRepository.setActive(second);
    await _waitFor(() => emissions.last.flock?.id == second.id);

    expect(emissions.last.flock?.initialBirds, 250);
    expect(emissions.last.financeSummary, isNotNull);
    expect(closed, isFalse);
  }, timeout: const Timeout(Duration(seconds: 20)));

  test('re-emits after a daily log write, and .distinct() drops identical states', () async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    await seedFarm(database);
    final flockRepository = DriftFlockRepository(database);
    final dailyLogRepository = DriftDailyLogRepository(database);
    final flock = await flockRepository.create(
      FlockDraft(
        farmId: const FarmId('farm-1'),
        name: 'گله',
        initialBirds: 100,
        arrivalDate: DateTime.utc(2026, 1, 1),
      ),
    );
    final controller = ReportController(
      stockRepository: FakeStockRepository(),
      farmRepository: FakeFarmRepository([fakeFarm('farm-1')]),
      allFarmsSource: FakeAllFarmsReportSource(),

      flockRepository: flockRepository,
      dailyLogRepository: dailyLogRepository,
      // A single-value finance repo keeps `financeSummary` reference-stable
      // across daily-log ticks, so this test isolates `.distinct()`'s
      // behaviour on the daily-log source.
      financeRepository: _FakeFinanceRepository(),
    );

    final emissions = <ReportState>[];
    final subscription = controller
        .watchReport(
          scope: _scope,
          period: ReportPeriod.monthly,
          now: DateTime.utc(2026, 1, 15),
        )
        .listen(emissions.add);
    addTearDown(subscription.cancel);

    await _waitFor(() => emissions.isNotEmpty);
    expect(emissions.first.dailyRecordCount, 0);
    expect(emissions.first.totalMortality, 0);

    // (a) A write pushes a fresh state without re-calling watchReport(scope: _scope, ).
    await dailyLogRepository.upsert(
      DailyLogDraft(
        flockId: flock.id,
        date: DateTime.utc(2026, 1, 10),
        mortalityCount: 4,
        feedKg: 5,
        waterLiters: 6,
      ),
    );
    // Wait on the asserted value itself, not a count, so a stray straggler
    // emission cannot satisfy the wait with a stale state.
    await _waitFor(
      () =>
          emissions.last.dailyRecordCount == 1 &&
          emissions.last.totalMortality == 4,
    );
    expect(emissions.last.dailyRecordCount, 1);
    expect(emissions.last.totalMortality, 4);

    // (b) An identical re-write yields an equal ReportState that `.distinct()`
    // must swallow, so no extra emission reaches the listener.
    final settled = emissions.length;
    await dailyLogRepository.upsert(
      DailyLogDraft(
        flockId: flock.id,
        date: DateTime.utc(2026, 1, 10),
        mortalityCount: 4,
        feedKg: 5,
        waterLiters: 6,
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(
      emissions.length,
      settled,
      reason: 'identical consecutive ReportState must be deduplicated by .distinct()',
    );

    // Cancelling the listener must complete promptly and tear down both inner
    // Drift subscriptions.
    await subscription.cancel().timeout(
      const Duration(seconds: 5),
      onTimeout: () => fail('watchReport subscription did not cancel'),
    );
  }, timeout: const Timeout(Duration(seconds: 20)));

  test(
    're-emits after a finance entry is written, without re-calling watchReport',
    () async {
      final database = AppDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      await seedFarm(database);
      final flockRepository = DriftFlockRepository(database);
      final financeRepository = DriftFinanceRepository(database);
      final flock = await flockRepository.create(
        FlockDraft(
          farmId: const FarmId('farm-1'),
          name: 'گله',
          initialBirds: 100,
          arrivalDate: DateTime.utc(2026, 1, 1),
        ),
      );
      final controller = ReportController(
        stockRepository: FakeStockRepository(),
        farmRepository: FakeFarmRepository([fakeFarm('farm-1')]),
        allFarmsSource: FakeAllFarmsReportSource(),

        flockRepository: flockRepository,
        dailyLogRepository: DriftDailyLogRepository(database),
        financeRepository: financeRepository,
      );

      final emissions = <ReportState>[];
      final subscription = controller
          .watchReport(
            scope: _scope,
            period: ReportPeriod.monthly,
            now: DateTime.utc(2026, 1, 15),
          )
          .listen(emissions.add);
      addTearDown(subscription.cancel);

      await _waitFor(() => emissions.isNotEmpty);
      expect(emissions.first.financeSummary?.totalIncome.value, 0);

      await financeRepository.save(
        FinancialEntryDraft(
          flockId: flock.id,
          category: 'فروش',
          amount: const MoneyRial(5000),
          direction: FinanceDirection.income,
          entryDate: DateTime.utc(2026, 1, 10),
          paymentMethod: PaymentMethod.cash,
        ),
      );

      await _waitFor(
        () => emissions.last.financeSummary?.totalIncome.value == 5000,
      );
      expect(emissions.last.financeSummary?.totalIncome.value, 5000);

      await subscription.cancel().timeout(
        const Duration(seconds: 5),
        onTimeout: () => fail('watchReport subscription did not cancel'),
      );
    },
    timeout: const Timeout(Duration(seconds: 20)),
  );

  group('report scope', () {
    late AppDatabase database;
    late DriftFlockRepository flocks;
    late DriftFarmRepository farms;
    late DriftDailyLogRepository logs;
    late DriftFinanceRepository finance;
    late ReportController controller;
    late Farm farmA;
    late Farm farmB;
    final now = DateTime.utc(2026, 1, 15);

    setUp(() async {
      database = AppDatabase(NativeDatabase.memory());
      flocks = DriftFlockRepository(database);
      farms = DriftFarmRepository(database);
      logs = DriftDailyLogRepository(database);
      finance = DriftFinanceRepository(database);
      farmA = await farms.create(
        const FarmDraft(name: 'مرغداری الف', kind: FarmKind.owned),
      );
      farmB = await farms.create(
        const FarmDraft(name: 'مرغداری ب', kind: FarmKind.rented),
      );
      controller = ReportController(
        stockRepository: DriftStockRepository(database),
        flockRepository: flocks,
        dailyLogRepository: logs,
        financeRepository: finance,
        farmRepository: farms,
        allFarmsSource: DriftAllFarmsReportSource(database),
      );
    });

    tearDown(() => database.close());

    Future<Flock> newFlock(Farm farm, String name, {int birds = 100}) =>
        flocks.create(
          FlockDraft(
            farmId: farm.id,
            name: name,
            initialBirds: birds,
            arrivalDate: DateTime.utc(2026, 1, 1),
          ),
        );

    Future<void> addLog(Flock flock, int mortality, double feed, int day) =>
        logs.upsert(
          DailyLogDraft(
            flockId: flock.id,
            date: DateTime.utc(2026, 1, day),
            mortalityCount: mortality,
            feedKg: feed,
            waterLiters: 1,
          ),
        );

    Future<void> addEntry(
      Flock flock,
      int amount,
      FinanceDirection direction,
      int day,
    ) => finance.save(
      FinancialEntryDraft(
        flockId: flock.id,
        category: 'دسته',
        amount: MoneyRial(amount),
        direction: direction,
        entryDate: DateTime.utc(2026, 1, day),
        paymentMethod: PaymentMethod.cash,
      ),
    );

    // Closing through the repository now needs every bird accounted for, and
    // these tests are about reporting. So the finished state is written as
    // an older version of the app stored it: completed, with a close-out
    // that says 50 birds were sold and no sale rows behind it.
    Future<void> close(Flock flock) async {
      await database.customStatement(
        "UPDATE flocks SET status = 'completed' WHERE id = ?",
        [flock.id.value],
      );
      await database
          .into(database.flockCloseouts)
          .insert(
            FlockCloseoutsCompanion.insert(
              id: 'closeout-${flock.id.value}',
              flockId: flock.id.value,
              closedAt: DateTime.utc(2026, 1, 20),
              soldBirds: 50,
            ),
          );
    }

    test("farm scope with no flockId reports that farm's active flock "
        'only', () async {
      final a = await newFlock(farmA, 'گله الف');
      final b = await newFlock(farmB, 'گله ب');
      await addLog(a, 3, 10, 3);
      await addLog(b, 5, 20, 3);
      await addEntry(a, 1000, FinanceDirection.income, 4);
      await addEntry(b, 7000, FinanceDirection.income, 4);

      final state = await controller
          .watchReport(scope: FarmReportScope(farmA.id), now: now)
          .first;

      expect(state.flock?.id, a.id);
      expect(state.farmName, 'مرغداری الف');
      expect(state.isAllFarms, isFalse);
      expect(state.totalMortality, 3);
      expect(state.totalFeedKg, 10);
      expect(state.financeSummary?.totalIncome.value, 1000);
      expect(state.financeEntries, hasLength(1));
      expect(state.dailyLogs, hasLength(1));
    });

    test('farm scope with a closed flockId reports that cycle', () async {
      final closed = await newFlock(farmA, 'گله بسته');
      await addLog(closed, 2, 5, 3);
      await addEntry(closed, 300, FinanceDirection.expense, 4);
      await close(closed);
      final active = await newFlock(farmA, 'گله فعال', birds: 200);
      await addLog(active, 4, 9, 5);
      await addEntry(active, 900, FinanceDirection.income, 6);

      final state = await controller
          .watchReport(
            scope: FarmReportScope(farmA.id, flockId: closed.id),
            now: now,
          )
          .first;

      expect(state.flock?.id, closed.id);
      expect(state.flock?.status, FlockStatus.completed);
      expect(state.totalMortality, 2);
      expect(state.totalFeedKg, 5);
      expect(state.financeSummary?.totalExpenses.value, 300);
      expect(state.financeSummary?.totalIncome.value, 0);
    });

    test('live birds are cycle-wide: all dead and all sold, not only the '
        "period's", () async {
      final flock = await newFlock(farmA, 'گله');
      await addLog(flock, 3, 1, 3); // outside the reported period
      await addLog(flock, 2, 1, 12); // inside
      await DriftSalesRepository(
        database,
        now: () => DateTime.utc(2026, 2, 1),
      ).create(
        SaleDraft(
          flockId: flock.id,
          date: DateTime.utc(2026, 1, 5),
          birds: 30,
          totalAmount: const MoneyRial(1000),
        ),
      );

      final state = await controller
          .watchReport(
            scope: FarmReportScope(farmA.id),
            period: ReportPeriod.custom,
            customStart: DateTime.utc(2026, 1, 10),
            customEnd: DateTime.utc(2026, 1, 20),
            now: now,
          )
          .first;

      expect(state.totalMortality, 2, reason: 'period-scoped');
      expect(state.liveBirds, 65, reason: '100 - 3 - 2 - 30');
    });

    test(
      'a flock closed before sales existed uses its close-out sold birds',
      () async {
        final closed = await newFlock(farmA, 'گله بسته');
        await addLog(closed, 4, 1, 3);
        await close(closed); // legacy close-out: 50 birds sold, no sale rows

        final state = await controller
            .watchReport(
              scope: FarmReportScope(farmA.id, flockId: closed.id),
              now: now,
            )
            .first;

        expect(state.liveBirds, 46, reason: '100 - 4 - 50');
      },
    );

    test('the all-farms report has no live-bird figure', () async {
      await newFlock(farmA, 'گله');

      final state = await controller
          .watchReport(scope: const AllFarmsReportScope(), now: now)
          .first;

      expect(state.liveBirds, isNull);
    });

    test('foreign flockId throws ArgumentError', () async {
      await newFlock(farmA, 'گله الف');
      final b = await newFlock(farmB, 'گله ب');

      await expectLater(
        controller
            .watchReport(
              scope: FarmReportScope(farmA.id, flockId: b.id),
              now: now,
            )
            .first,
        throwsA(isA<ArgumentError>()),
      );
    });

    test('all-farms totals equal the sum across farms (feed, mortality, '
        'income, expense) with flock and metrics null', () async {
      final a = await newFlock(farmA, 'گله الف');
      final b = await newFlock(farmB, 'گله ب');
      await addLog(a, 3, 10, 3);
      await addLog(b, 5, 20, 3);
      await addEntry(a, 1000, FinanceDirection.income, 4);
      await addEntry(b, 7000, FinanceDirection.income, 4);
      await addEntry(a, 400, FinanceDirection.expense, 5);
      await addEntry(b, 600, FinanceDirection.expense, 5);

      final state = await controller
          .watchReport(scope: const AllFarmsReportScope(), now: now)
          .first;

      expect(state.isAllFarms, isTrue);
      expect(state.flock, isNull);
      expect(state.metrics, isNull);
      expect(state.farmName, isNull);
      expect(state.totalMortality, 8);
      expect(state.totalFeedKg, 30);
      expect(state.dailyRecordCount, 2);
      expect(state.financeSummary?.totalIncome.value, 8000);
      expect(state.financeSummary?.totalExpenses.value, 1000);
      expect(state.financeEntries, hasLength(4));
      expect(state.dailyLogs, hasLength(2));
    });

    test('all-farms includes a farm that has only closed flocks and a farm '
        'with no flocks without error', () async {
      final a = await newFlock(farmA, 'گله الف');
      final closed = await newFlock(farmB, 'گله بسته');
      await farms.create(const FarmDraft(name: 'خالی', kind: FarmKind.owned));
      await addLog(a, 1, 4, 3);
      await addLog(closed, 2, 6, 3);
      await addEntry(closed, 500, FinanceDirection.income, 4);
      await close(closed);

      final state = await controller
          .watchReport(scope: const AllFarmsReportScope(), now: now)
          .first;

      expect(state.totalMortality, 3);
      expect(state.totalFeedKg, 10);
      expect(state.financeSummary?.totalIncome.value, 500);
    });

    test('all-farms only counts rows inside the period', () async {
      final a = await newFlock(farmA, 'گله الف');
      await addLog(a, 1, 4, 3);
      await finance.save(
        FinancialEntryDraft(
          flockId: a.id,
          category: 'قدیمی',
          amount: const MoneyRial(9999),
          direction: FinanceDirection.income,
          entryDate: DateTime.utc(2025, 10, 1),
          paymentMethod: PaymentMethod.cash,
        ),
      );

      final state = await controller
          .watchReport(scope: const AllFarmsReportScope(), now: now)
          .first;

      expect(state.financeSummary?.totalIncome.value, 0);
      expect(state.financeEntries, isEmpty);
      expect(state.totalMortality, 1);
    });

    test('farm without an active flock emits the empty state', () async {
      final state = await controller
          .watchReport(scope: FarmReportScope(farmA.id), now: now)
          .first;

      expect(state.flock, isNull);
      expect(state.dailyRecordCount, 0);
      expect(state.financeSummary, isNull);
      expect(state.farmName, 'مرغداری الف');
      expect(state.isAllFarms, isFalse);
    });

    test('all-farms re-emits after a write to any farm', () async {
      final b = await newFlock(farmB, 'گله ب');
      final states = <ReportState>[];
      final subscription = controller
          .watchReport(scope: const AllFarmsReportScope(), now: now)
          .listen(states.add);
      addTearDown(subscription.cancel);
      await _waitFor(() => states.isNotEmpty);

      await addLog(b, 6, 2, 3);

      await _waitFor(() => states.last.totalMortality == 6);
    });
  });
  group('financials', () {
    final customStart = DateTime(2026, 1, 1);
    final customEnd = DateTime(2026, 1, 31);

    FinancialEntry deal(
      String id,
      int amount,
      DateTime date, {
      String flock = 'flock-1',
      FinanceDirection direction = FinanceDirection.income,
      DateTime? due,
    }) => FinancialEntry(
      id: id,
      flockId: FlockId(flock),
      category: 'فروش',
      amount: MoneyRial(amount),
      direction: direction,
      entryDate: date,
      paymentMethod: PaymentMethod.credit,
      dueDate: due,
      settlementState: EntrySettlementState.tracked,
    );

    ReportAllocation share(String entryId, DateTime date, int amount) =>
        ReportAllocation(
          entryId: entryId,
          date: date,
          amount: MoneyRial(amount),
        );

    ReportController farmController({
      required List<FinancialEntry> entries,
      required AllFarmsReportSource source,
      Flock? flock,
      DateTime Function()? clock,
      _EntriesFinanceRepository? finance,
    }) => ReportController(
      stockRepository: FakeStockRepository(),
      farmRepository: FakeFarmRepository([fakeFarm('farm-1')]),
      allFarmsSource: source,
      flockRepository: _FakeFlockRepository(flock),
      dailyLogRepository: _FakeDailyLogRepository(),
      financeRepository: finance ?? _EntriesFinanceRepository(entries),
      clock: clock,
    );

    Future<ReportState> customReport(ReportController controller) => controller
        .watchReport(
          scope: _scope,
          period: ReportPeriod.custom,
          customStart: customStart,
          customEnd: customEnd,
        )
        .first;

    test("farm report fills financials from the flock's deals and "
        'allocations', () async {
      final a = deal('a', 1000, DateTime.utc(2026, 1, 5));
      final controller = farmController(
        entries: [a],
        flock: _flock(),
        clock: () => DateTime(2026, 2, 10),
        source: FakeAllFarmsReportSource(
          allocations: [share('a', DateTime.utc(2026, 1, 10), 400)],
        ),
      );

      final state = await customReport(controller);

      expect(state.financials!.receipts, const MoneyRial(400));
      expect(state.financials!.receivable.remaining, const MoneyRial(600));
    });

    test("farm report ignores another flock's allocations", () async {
      final a = deal('a', 1000, DateTime.utc(2026, 1, 5));
      final controller = farmController(
        entries: [a],
        flock: _flock(),
        clock: () => DateTime(2026, 2, 10),
        source: FakeAllFarmsReportSource(
          allocations: [
            share('someone-elses-deal', DateTime.utc(2026, 1, 10), 900),
          ],
        ),
      );

      final state = await customReport(controller);

      expect(state.financials!.receipts, const MoneyRial(0));
      expect(state.financials!.receivable.remaining, const MoneyRial(1000));
    });

    test("all-farms report counts a shared document once and lists every "
        "farm's result", () async {
      final controller = ReportController(
        stockRepository: FakeStockRepository(),
        farmRepository: FakeFarmRepository([fakeFarm('farm-1')]),
        flockRepository: _FakeFlockRepository(null),
        dailyLogRepository: _FakeDailyLogRepository(),
        financeRepository: _FakeFinanceRepository(),
        clock: () => DateTime(2026, 2, 10),
        allFarmsSource: FakeAllFarmsReportSource(
          entries: [
            deal('a', 1000, DateTime.utc(2026, 1, 5), flock: 'f1'),
            deal('b', 500, DateTime.utc(2026, 1, 6), flock: 'f2'),
          ],
          allocations: [
            share('a', DateTime.utc(2026, 1, 10), 300),
            share('b', DateTime.utc(2026, 1, 10), 200),
          ],
          flockFarms: [
            ReportFlockFarm(
              flockId: FlockId('f1'),
              farmId: FarmId('farm-1'),
              farmName: 'الف',
              arrivalDate: DateTime.utc(2026, 1, 1),
              initialBirds: 1000,
            ),
            ReportFlockFarm(
              flockId: FlockId('f2'),
              farmId: FarmId('farm-2'),
              farmName: 'ب',
              arrivalDate: DateTime.utc(2026, 1, 1),
              initialBirds: 1000,
            ),
          ],
        ),
      );

      final state = await controller
          .watchReport(
            scope: const AllFarmsReportScope(),
            period: ReportPeriod.custom,
            customStart: customStart,
            customEnd: customEnd,
          )
          .first;

      expect(state.financials!.receipts, const MoneyRial(500));
      expect(state.financials!.farmResults.length, 2);
    });

    test('financials follow a new allocation without resubscribing', () async {
      final a = deal('a', 1000, DateTime.utc(2026, 1, 5));
      final source = FakeAllFarmsReportSource(
        allocations: [share('a', DateTime.utc(2026, 1, 10), 100)],
      );
      final finance = _EntriesFinanceRepository([a]);
      final controller = farmController(
        entries: [a],
        flock: _flock(),
        finance: finance,
        clock: () => DateTime(2026, 2, 10),
        source: source,
      );
      final states = <ReportState>[];
      final subscription = controller
          .watchReport(
            scope: _scope,
            period: ReportPeriod.custom,
            customStart: customStart,
            customEnd: customEnd,
          )
          .listen(states.add);
      addTearDown(subscription.cancel);
      await _waitFor(() => states.isNotEmpty);
      expect(states.last.financials!.receipts, const MoneyRial(100));

      source.setAllocations([share('a', DateTime.utc(2026, 1, 12), 250)]);

      await _waitFor(
        () => states.last.financials!.receipts == const MoneyRial(250),
      );
      expect(finance.watchEntriesCalls, 1);
    });

    test('balance date ignores the anchor day and follows the clock', () async {
      final anchor = DateTime(2026, 1, 1);
      final range = ReportRange.forPeriod(ReportPeriod.monthly, now: anchor);
      final lastDay = DateTime.utc(
        range.end.year,
        range.end.month,
        range.end.day - 1,
      );
      final midRange = range.start.add(const Duration(days: 10));
      final a = deal(
        'a',
        700,
        range.start.add(const Duration(days: 3)),
        due: range.start.add(const Duration(days: 4)),
      );

      // Viewing an earlier period (anchor = its first day) long after it
      // ended: the balance date is that period's last day, not the anchor.
      final past = await farmController(
        entries: [a],
        flock: _flock(),
        clock: () => range.end.add(const Duration(days: 40)),
        source: FakeAllFarmsReportSource(),
      ).watchReport(scope: _scope, now: anchor).first;
      expect(past.financials!.asOf, lastDay);
      expect(past.financials!.receivable.remaining, const MoneyRial(700));
      expect(past.financials!.receivable.overdueCount, 1);

      // The clock sits inside the range: the balance date is that day.
      final current = await farmController(
        entries: [a],
        flock: _flock(),
        clock: () => midRange,
        source: FakeAllFarmsReportSource(),
      ).watchReport(scope: _scope, now: midRange).first;
      expect(
        current.financials!.asOf,
        DateTime.utc(midRange.year, midRange.month, midRange.day),
      );
    });

    test('custom period uses customStart and customEnd', () async {
      final controller = farmController(
        entries: [deal('a', 100, DateTime.utc(2026, 1, 5))],
        flock: _flock(),
        clock: () => DateTime(2026, 3, 1),
        source: FakeAllFarmsReportSource(),
      );

      final state = await customReport(controller);

      expect(state.range!.start, customStart);
      expect(state.financials!.asOf, DateTime.utc(2026, 1, 31));
    });

    test('late allocations delay the first state', () async {
      final late = _LateSource();
      final controller = farmController(
        entries: [deal('a', 100, DateTime.utc(2026, 1, 5))],
        flock: _flock(),
        clock: () => DateTime(2026, 2, 10),
        source: late,
      );
      final states = <ReportState>[];
      final subscription = controller
          .watchReport(
            scope: _scope,
            period: ReportPeriod.custom,
            customStart: customStart,
            customEnd: customEnd,
          )
          .listen(states.add);
      addTearDown(subscription.cancel);

      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(states, isEmpty);

      late.allocations.add(const []);
      await _waitFor(() => states.isNotEmpty);
      expect(states.single.financials!.receipts, const MoneyRial(0));
      await late.close();
    });

    test(
      'cancelling the report stream cancels the allocation subscription',
      () async {
        final source = FakeAllFarmsReportSource();
        final controller = farmController(
          entries: const [],
          flock: _flock(),
          clock: () => DateTime(2026, 2, 10),
          source: source,
        );
        final subscription = controller
            .watchReport(scope: _scope, now: DateTime.utc(2026, 1, 15))
            .listen((_) {});
        await _waitFor(() => source.hasAllocationListener);

        await subscription.cancel();

        expect(source.hasAllocationListener, isFalse);
      },
    );

    test(
      'no active flock still emits an empty state with null financials',
      () async {
        final state = await farmController(
          entries: const [],
          flock: null,
          source: FakeAllFarmsReportSource(),
        ).watchReport(scope: _scope).first;

        expect(state.flock, isNull);
        expect(state.financials, isNull);
        expect(state.karnameh, isNull);
      },
    );
  });

  group('karnameh', () {
    final customStart = DateTime(2026, 1, 1);
    final customEnd = DateTime(2026, 1, 31);

    ReportFlockFarm flockFarm(String id, String farm, String name) =>
        ReportFlockFarm(
          flockId: FlockId(id),
          farmId: FarmId(farm),
          farmName: name,
          arrivalDate: DateTime.utc(2026, 1, 1),
          initialBirds: 1000,
        );

    ReportSale sale(String flock, int day) => ReportSale(
      flockId: FlockId(flock),
      date: DateTime.utc(2026, 1, day),
      birds: 10,
      amount: const MoneyRial(1000),
    );

    ReportController controllerFor(
      AllFarmsReportSource source, {
      Flock? flock,
      List<DailyLog> logs = const [],
    }) => ReportController(
      stockRepository: FakeStockRepository(),
      farmRepository: FakeFarmRepository([fakeFarm('farm-1')]),
      allFarmsSource: source,
      flockRepository: _FakeFlockRepository(flock),
      dailyLogRepository: _FakeDailyLogRepository(logs),
      financeRepository: _FakeFinanceRepository(),
      clock: () => DateTime(2026, 2, 10),
    );

    Future<ReportState> report(
      ReportController controller, {
      ReportScope scope = _scope,
    }) => controller
        .watchReport(
          scope: scope,
          period: ReportPeriod.custom,
          customStart: customStart,
          customEnd: customEnd,
        )
        .first;

    test('a farm report keeps only its own flock\'s events', () async {
      final state = await report(
        controllerFor(
          FakeAllFarmsReportSource(
            sales: [sale('flock-1', 5), sale('flock-2', 6)],
          ),
          flock: _flock(),
        ),
      );

      expect(state.karnameh!.summary.sales, 1);
      final sales = state.karnameh!.events.where(
        (event) => event.kind == ReportEventKind.sale,
      );
      expect(sales.map((event) => event.flockId), [const FlockId('flock-1')]);
    });

    test('an all-farms report counts every farm and names them', () async {
      final state = await report(
        controllerFor(
          FakeAllFarmsReportSource(
            sales: [sale('f1', 5), sale('f2', 6)],
            flockFarms: [
              flockFarm('f1', 'farm-1', 'الف'),
              flockFarm('f2', 'farm-2', 'ب'),
            ],
          ),
        ),
        scope: const AllFarmsReportScope(),
      );

      expect(state.karnameh!.summary.sales, 2);
      final sales = state.karnameh!.events.where(
        (event) => event.kind == ReportEventKind.sale,
      );
      expect(sales.map((event) => event.farmName).toSet(), {'الف', 'ب'});
    });

    for (final which in ['sales', 'medications', 'closeouts']) {
      test('late $which delay the first state', () async {
        final late = _LateSource(
          lateAllocations: false,
          lateSales: which == 'sales',
          lateMedications: which == 'medications',
          lateCloseouts: which == 'closeouts',
        );
        final states = <ReportState>[];
        final subscription = controllerFor(late, flock: _flock())
            .watchReport(scope: _scope, now: DateTime.utc(2026, 1, 15))
            .listen(states.add);
        addTearDown(subscription.cancel);

        await Future<void>.delayed(const Duration(milliseconds: 100));
        expect(states, isEmpty);

        switch (which) {
          case 'sales':
            late.sales.add(const []);
          case 'medications':
            late.medicationsDone.add(const []);
          default:
            late.closeouts.add(const []);
        }
        await _waitFor(() => states.isNotEmpty);
        expect(states.first.karnameh, isNotNull);
        await late.close();
      });
    }

    test('a closed-cycle report includes its arrival and closeout', () async {
      final state = await report(
        controllerFor(
          FakeAllFarmsReportSource(
            closeouts: [
              ReportCloseout(
                flockId: const FlockId('flock-1'),
                closedAt: DateTime.utc(2026, 1, 20),
              ),
            ],
          ),
          flock: _flock(),
        ),
        scope: const FarmReportScope(
          FarmId('farm-1'),
          flockId: FlockId('flock-1'),
        ),
      );

      final kinds = state.karnameh!.events.map((event) => event.kind).toList();
      expect(kinds, contains(ReportEventKind.arrival));
      expect(kinds, contains(ReportEventKind.closeout));
    });

    test('recordedDays equals dailyRecordCount in every scope', () async {
      final flock = _flock();
      final logs = [
        _log(flock.id, mortalityCount: 3, feedKg: 1, waterLiters: 1),
        _log(flock.id, mortalityCount: 2, feedKg: 1, waterLiters: 1),
      ];
      final source = FakeAllFarmsReportSource(
        logs: logs,
        flockFarms: [flockFarm('flock-1', 'farm-1', 'الف')],
      );
      final all = await report(
        controllerFor(source, flock: flock, logs: logs),
        scope: const AllFarmsReportScope(),
      );
      final farm = await report(
        controllerFor(source, flock: flock, logs: logs),
      );
      final cycle = await report(
        controllerFor(source, flock: flock, logs: logs),
        scope: const FarmReportScope(
          FarmId('farm-1'),
          flockId: FlockId('flock-1'),
        ),
      );

      for (final state in [all, farm, cycle]) {
        expect(state.dailyRecordCount, 2);
        expect(state.karnameh!.summary.recordedDays, state.dailyRecordCount);
      }
    });

    test('ReportState equality includes the karnameh', () {
      const empty = ReportKarnameh(
        summary: KarnamehSummary(
          recordedDays: 0,
          activeDays: 0,
          sales: 0,
          medications: 0,
          expenses: 0,
        ),
        events: [],
      );
      const other = ReportKarnameh(
        summary: KarnamehSummary(
          recordedDays: 0,
          activeDays: 0,
          sales: 1,
          medications: 0,
          expenses: 0,
        ),
        events: [],
      );

      expect(
        const ReportState(karnameh: empty),
        const ReportState(karnameh: empty),
      );
      expect(
        const ReportState(karnameh: empty).hashCode,
        const ReportState(karnameh: empty).hashCode,
      );
      expect(
        const ReportState(karnameh: empty) ==
            const ReportState(karnameh: other),
        isFalse,
      );
    });
  });
}

/// A source whose chosen streams stay silent until the test pushes. By default
/// only the allocation stream is late.
final class _LateSource implements AllFarmsReportSource {
  _LateSource({
    this.lateAllocations = true,
    this.lateSales = false,
    this.lateMedications = false,
    this.lateCloseouts = false,
  });

  final bool lateAllocations;
  final bool lateSales;
  final bool lateMedications;
  final bool lateCloseouts;

  final allocations = StreamController<List<ReportAllocation>>();
  final sales = StreamController<List<ReportSale>>();
  final medicationsDone = StreamController<List<ReportMedicationDone>>();
  final closeouts = StreamController<List<ReportCloseout>>();

  /// Closing a never-listened controller does not complete, so only the
  /// listened ones are awaited.
  Future<void> close() async {
    final pending = [
      if (lateAllocations) allocations.close(),
      if (lateSales) sales.close(),
      if (lateMedications) medicationsDone.close(),
      if (lateCloseouts) closeouts.close(),
    ];
    await Future.wait(pending);
  }

  @override
  Stream<List<ReportAllocation>> watchAllocations() =>
      lateAllocations ? allocations.stream : Stream.value(const []);
  @override
  Stream<List<ReportFlockFarm>> watchFlockFarms() => Stream.value(const []);

  @override
  Stream<List<ReportSale>> watchSales() =>
      lateSales ? sales.stream : Stream.value(const []);

  @override
  Stream<List<ReportMedicationDone>> watchMedicationsDone() =>
      lateMedications ? medicationsDone.stream : Stream.value(const []);

  @override
  Stream<List<ReportCloseout>> watchCloseouts() =>
      lateCloseouts ? closeouts.stream : Stream.value(const []);
  @override
  Stream<List<FinancialEntry>> watchEntries() => Stream.value(const []);
  @override
  Stream<List<DailyLog>> watchLogs() => Stream.value(const []);
}

/// Serves fixed [entries] to the flock-scoped entry stream and counts how
/// often it is subscribed.
final class _EntriesFinanceRepository implements FinanceRepository {
  _EntriesFinanceRepository(this.entries);

  final List<FinancialEntry> entries;
  var watchEntriesCalls = 0;

  @override
  Stream<List<FinancialEntry>> watchEntries(FlockId flockId) {
    watchEntriesCalls++;
    return Stream.value(entries);
  }

  @override
  Stream<FinanceSummary> watchSummary(
    FlockId flockId, {
    DateTime? start,
    DateTime? end,
  }) => Stream.value(
    const FinanceSummary(
      totalExpenses: MoneyRial(0),
      totalIncome: MoneyRial(0),
    ),
  );

  @override
  Future<void> save(FinancialEntryDraft draft) async {}
  @override
  Future<void> saveAll(List<FinancialEntryDraft> drafts) async {}
  @override
  Future<void> update(String id, FinancialEntryDraft draft) async {}
  @override
  Future<void> delete(String id) async {}
}

/// Polls [condition] until true, failing fast (rather than hanging the suite)
/// if a non-reactive stream never produces the expected emission.
Future<void> _waitFor(
  bool Function() condition, {
  Duration timeout = const Duration(seconds: 5),
}) async {
  final deadline = DateTime.now().add(timeout);
  while (!condition()) {
    if (DateTime.now().isAfter(deadline)) {
      fail('Timed out waiting for the report stream to emit');
    }
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}

Flock _flock() => Flock(
  farmId: const FarmId('farm-1'),
  id: const FlockId('flock-1'),
  name: 'گله نمونه',
  initialBirds: 100,
  arrivalDate: DateTime.utc(2026, 1, 1),
  status: FlockStatus.active,
);

DailyLog _log(
  FlockId flockId, {
  required int mortalityCount,
  required double feedKg,
  required double waterLiters,
}) => DailyLog(
  flockId: flockId,
  date: DateTime.utc(2026, 1, mortalityCount),
  mortalityCount: mortalityCount,
  feedKg: feedKg,
  waterLiters: waterLiters,
);

/// A [FlockRepository] whose "which flock is active" stream a test can drive:
/// it is seeded with [flock] and then replays whatever [setActive] pushes, so
/// the reactivity regression test can complete a flock (and start a new one)
/// mid-subscription. Tests that never change the active flock just get the
/// single seeded value.
final class _FakeFlockRepository implements FlockRepository {
  @override
  Future<Flock?> byId(FlockId id) async =>
      (await historyFor(const FarmId('farm-1')))
          .where((flock) => flock.id == id)
          .firstOrNull;
  @override
  Stream<Flock?> watchById(FlockId id) => Stream.fromFuture(byId(id));
  _FakeFlockRepository(this.flock) : _current = flock {
    _controller.add(flock);
  }

  final Flock? flock;
  final _controller = StreamController<Flock?>();
  Flock? _current;

  void setActive(Flock? next) {
    _current = next;
    _controller.add(next);
  }

  Future<void> dispose() => _controller.close();

  @override
  Stream<Flock?> watchActiveFor(FarmId farmId) => _controller.stream;
  @override
  Future<Flock?> activeFor(FarmId farmId) async => _current;
  @override
  Future<Flock> create(FlockDraft draft) async => flock!;
  @override
  Future<void> complete(FlockId flockId, DateTime closedAt) async {}
  @override
  Future<CloseoutPreview> closeoutPreview(FlockId flockId) async =>
      throw UnimplementedError();
  @override
  Future<void> updateArrivalDate(FlockId flockId, DateTime arrivalDate) async {}
  @override
  Future<void> updateInitialBirds(FlockId flockId, int initialBirds) async {}
  @override
  Future<List<Flock>> historyFor(FarmId farmId) async =>
      _current == null ? const [] : [_current!];
  @override
  Future<FlockCloseout?> closeoutFor(FlockId flockId) async => null;
}

final class _FakeDailyLogRepository implements DailyLogRepository {
  _FakeDailyLogRepository([this.logs = const []]);
  final List<DailyLog> logs;
  @override
  Future<DailyLog?> forDate(FlockId flockId, DateTime date) async => null;
  @override
  Future<void> upsert(DailyLogDraft draft) async {}
  @override
  Stream<List<DailyLog>> watch(
    FlockId flockId, {
    DateTime? start,
    DateTime? end,
  }) => Stream.value(logs);
}

_FinanceEntryFixture _financeEntry(
  DateTime entryDate, {
  required int amount,
  required FinanceDirection direction,
}) => _FinanceEntryFixture(
  entryDate: entryDate,
  amount: amount,
  direction: direction,
);

final class _FinanceEntryFixture {
  const _FinanceEntryFixture({
    required this.entryDate,
    required this.amount,
    required this.direction,
  });
  final DateTime entryDate;
  final int amount;
  final FinanceDirection direction;
}

final class _FakeFinanceRepository implements FinanceRepository {
  _FakeFinanceRepository([
    FinanceSummary summary = const FinanceSummary(
      totalExpenses: MoneyRial(0),
      totalIncome: MoneyRial(0),
    ),
  ]) : _fixedSummary = summary,
       _entries = null;

  _FakeFinanceRepository.dated(List<_FinanceEntryFixture> entries)
    : _fixedSummary = null,
      _entries = entries;

  final FinanceSummary? _fixedSummary;
  final List<_FinanceEntryFixture>? _entries;

  @override
  Future<void> save(FinancialEntryDraft draft) async {}

  @override
  Future<void> saveAll(List<FinancialEntryDraft> drafts) async {}

  @override
  Future<void> update(String id, FinancialEntryDraft draft) async {}

  @override
  Stream<FinanceSummary> watchSummary(
    FlockId flockId, {
    DateTime? start,
    DateTime? end,
  }) {
    if (_fixedSummary != null) {
      return Stream.value(_fixedSummary);
    }
    final matching = _entries!.where((entry) {
      if (start == null || end == null) return true;
      final date = entry.entryDate.toUtc();
      return !date.isBefore(start.toUtc()) && !date.isAfter(end.toUtc());
    });
    var expenses = 0;
    var income = 0;
    for (final entry in matching) {
      switch (entry.direction) {
        case FinanceDirection.expense:
          expenses += entry.amount;
        case FinanceDirection.income:
          income += entry.amount;
      }
    }
    return Stream.value(
      FinanceSummary(
        totalExpenses: MoneyRial(expenses),
        totalIncome: MoneyRial(income),
      ),
    );
  }

  @override
  Stream<List<FinancialEntry>> watchEntries(FlockId flockId) {
    final entries = _entries;
    if (entries == null) return Stream.value(const []);
    return Stream.value([
      for (var i = 0; i < entries.length; i++)
        FinancialEntry(
          id: 'fixture-$i',
          flockId: flockId,
          category: 'دسته',
          amount: MoneyRial(entries[i].amount),
          direction: entries[i].direction,
          entryDate: entries[i].entryDate,
          paymentMethod: PaymentMethod.cash,
        ),
    ]);
  }

  @override
  Future<void> delete(String id) async {}
}
