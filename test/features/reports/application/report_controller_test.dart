import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/database/app_database.dart' show AppDatabase;
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/features/daily_logs/data/daily_log_repository.dart';
import 'package:poultryfarm/features/daily_logs/domain/daily_log_models.dart';
import 'package:poultryfarm/features/finance/data/finance_repository.dart';
import 'package:poultryfarm/features/finance/domain/finance_models.dart';
import 'package:poultryfarm/features/flocks/data/flock_repository.dart';
import 'package:poultryfarm/features/farms/domain/farm_models.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';
import 'package:poultryfarm/features/reports/application/report_controller.dart';
import 'package:poultryfarm/features/reports/domain/report_models.dart';
import 'package:shamsi_date/shamsi_date.dart';
import '../../../support/database.dart' show seedFarm;

void main() {
  test('returns an empty state when there is no active flock', () async {
    final controller = ReportController(
      flockRepository: _FakeFlockRepository(null),
      dailyLogRepository: _FakeDailyLogRepository(),
      financeRepository: _FakeFinanceRepository(),
    );

    final state = await controller.watchReport().first;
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
        .watchReport(now: DateTime.utc(2026, 1, 15))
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
      Jalali.fromDateTime(
        month.end.subtract(const Duration(days: 1)),
      ).month,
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
          .watchReport(period: ReportPeriod.monthly, now: now)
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
        .watchReport(period: ReportPeriod.monthly, now: now)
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
        .watchReport(period: ReportPeriod.monthly, now: now)
        .first;

    expect(report.dailyLogs, hasLength(1));
    expect(report.dailyLogs.single.mortalityCount, 3);
  });

  test('financial totals include the inclusive range start and exclude the exclusive range end', () async {
    final flock = _flock();
    final now = DateTime(2026, 3, 15);
    final range = ReportRange.forPeriod(ReportPeriod.monthly, now: now);
    final controller = ReportController(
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
        .watchReport(period: ReportPeriod.monthly, now: now)
        .first;

    expect(report.financeSummary?.totalIncome.value, 700);
  });

  test(
    'falls back to the empty state when the reported flock is completed, and '
    'picks up the next flock on the same subscription',
    () async {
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
            period: ReportPeriod.monthly,
            now: DateTime.utc(2026, 1, 15),
          )
          .listen(emissions.add, onDone: () => closed = true);
      addTearDown(subscription.cancel);

      await _waitFor(
        () => emissions.isNotEmpty && emissions.last.flock?.id == first.id,
      );
      expect(emissions.last.dailyRecordCount, 1);

      // The flock is completed, so watchActive() reports no active flock. The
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
    },
    timeout: const Timeout(Duration(seconds: 20)),
  );

  test('re-emits after a daily log write, and .distinct() drops identical states', () async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    await seedFarm(database);
    final flockRepository = DriftFlockRepository(database);
    final dailyLogRepository = DriftDailyLogRepository(database);
    final flock = await flockRepository.create(
      FlockDraft(
        name: 'گله',
        initialBirds: 100,
        arrivalDate: DateTime.utc(2026, 1, 1),
      ),
    );
    final controller = ReportController(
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
          period: ReportPeriod.monthly,
          now: DateTime.utc(2026, 1, 15),
        )
        .listen(emissions.add);
    addTearDown(subscription.cancel);

    await _waitFor(() => emissions.isNotEmpty);
    expect(emissions.first.dailyRecordCount, 0);
    expect(emissions.first.totalMortality, 0);

    // (a) A write pushes a fresh state without re-calling watchReport().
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
          name: 'گله',
          initialBirds: 100,
          arrivalDate: DateTime.utc(2026, 1, 1),
        ),
      );
      final controller = ReportController(
        flockRepository: flockRepository,
        dailyLogRepository: DriftDailyLogRepository(database),
        financeRepository: financeRepository,
      );

      final emissions = <ReportState>[];
      final subscription = controller
          .watchReport(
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
  // TRANSITIONAL(multi-farm): removed in Task 6 with the single-farm shims;
  // the fake ignores the farm and answers from its single-farm members.
  @override
  Future<Flock?> activeFor(FarmId farmId) => active();
  @override
  Stream<Flock?> watchActiveFor(FarmId farmId) => watchActive();
  @override
  Future<List<Flock>> historyFor(FarmId farmId) => history();
  @override
  Future<Flock?> byId(FlockId id) async =>
      (await history()).where((flock) => flock.id == id).firstOrNull;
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
  Stream<Flock?> watchActive() => _controller.stream;
  @override
  Future<Flock?> active() async => _current;
  @override
  Future<Flock> create(FlockDraft draft) async => flock!;
  @override
  Future<void> complete(FlockCloseout closeout) async {}
  @override
  Future<void> updateArrivalDate(FlockId flockId, DateTime arrivalDate) async {}
  @override
  Future<void> updateInitialBirds(FlockId flockId, int initialBirds) async {}
  @override
  Future<List<Flock>> history() async =>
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
