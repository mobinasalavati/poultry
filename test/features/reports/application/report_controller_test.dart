import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/features/daily_logs/data/daily_log_repository.dart';
import 'package:poultryfarm/features/daily_logs/domain/daily_log_models.dart';
import 'package:poultryfarm/features/finance/data/finance_repository.dart';
import 'package:poultryfarm/features/finance/domain/finance_models.dart';
import 'package:poultryfarm/features/flocks/data/flock_repository.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';
import 'package:poultryfarm/features/reports/application/report_controller.dart';
import 'package:poultryfarm/features/reports/domain/report_models.dart';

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

    final report = await controller.watchReport().first;

    expect(report.flock?.initialBirds, 100);
    expect(report.dailyRecordCount, 2);
    expect(report.totalMortality, 5);
    expect(report.totalFeedKg, 22.5);
    expect(report.totalWaterLiters, 38);
    expect(report.financeSummary, summary);
  });

  test('builds Iranian report periods from Gregorian instants', () {
    final now = DateTime(2026, 3, 21);
    expect(ReportRange.forPeriod(ReportPeriod.daily, now: now).start, DateTime(2026, 3, 21));
    expect(ReportRange.forPeriod(ReportPeriod.weekly, now: now).start.weekday, DateTime.monday);
    expect(ReportRange.forPeriod(ReportPeriod.monthly, now: now).start, DateTime(2026, 3));
    expect(ReportRange.forPeriod(ReportPeriod.yearly, now: now).start, DateTime(2026));
  });

  test('financial totals exclude entries outside the selected period', () async {
    final flock = _flock();
    final now = DateTime(2026, 3, 15);
    final range = ReportRange.forPeriod(ReportPeriod.monthly, now: now);
    final controller = ReportController(
      flockRepository: _FakeFlockRepository(flock),
      dailyLogRepository: _FakeDailyLogRepository(),
      financeRepository: _FakeFinanceRepository.dated([
        _financeEntry(range.start.add(const Duration(days: 5)), amount: 500, direction: FinanceDirection.income),
        // Three months earlier - well outside the selected monthly period.
        _financeEntry(DateTime.utc(2025, 12, 10), amount: 1000000, direction: FinanceDirection.expense),
      ]),
    );

    final report = await controller.watchReport(period: ReportPeriod.monthly, now: now).first;

    expect(report.financeSummary?.totalIncome.value, 500);
    expect(report.financeSummary?.totalExpenses.value, 0);
  });

  test('financial totals include the inclusive range start and exclude the exclusive range end', () async {
    final flock = _flock();
    final now = DateTime(2026, 3, 15);
    final range = ReportRange.forPeriod(ReportPeriod.monthly, now: now);
    final controller = ReportController(
      flockRepository: _FakeFlockRepository(flock),
      dailyLogRepository: _FakeDailyLogRepository(),
      financeRepository: _FakeFinanceRepository.dated([
        _financeEntry(range.start, amount: 700, direction: FinanceDirection.income),
        // Exactly midnight on the first day of the next month - must be excluded.
        _financeEntry(range.end, amount: 999999, direction: FinanceDirection.income),
      ]),
    );

    final report = await controller.watchReport(period: ReportPeriod.monthly, now: now).first;

    expect(report.financeSummary?.totalIncome.value, 700);
  });
}

Flock _flock() => Flock(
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

final class _FakeFlockRepository implements FlockRepository {
  _FakeFlockRepository(this.flock);
  final Flock? flock;
  @override
  Future<Flock?> active() async => flock;
  @override
  Future<Flock> create(FlockDraft draft) async => flock!;
  @override
  Future<void> complete(FlockCloseout closeout) async {}
  @override
  Future<List<Flock>> history() async => flock == null ? const [] : [flock!];
}

final class _FakeDailyLogRepository implements DailyLogRepository {
  _FakeDailyLogRepository([this.logs = const []]);
  final List<DailyLog> logs;
  @override
  Future<DailyLog?> forDate(FlockId flockId, DateTime date) async => null;
  @override
  Future<void> upsert(DailyLogDraft draft) async {}
  @override
  Stream<List<DailyLog>> watch(FlockId flockId, {DateTime? start, DateTime? end}) => Stream.value(logs);
}

_FinanceEntryFixture _financeEntry(
  DateTime entryDate, {
  required int amount,
  required FinanceDirection direction,
}) => _FinanceEntryFixture(entryDate: entryDate, amount: amount, direction: direction);

final class _FinanceEntryFixture {
  const _FinanceEntryFixture({required this.entryDate, required this.amount, required this.direction});
  final DateTime entryDate;
  final int amount;
  final FinanceDirection direction;
}

final class _FakeFinanceRepository implements FinanceRepository {
  _FakeFinanceRepository([FinanceSummary summary = const FinanceSummary(totalExpenses: MoneyRial(0), totalIncome: MoneyRial(0))])
      : _fixedSummary = summary,
        _entries = null;

  _FakeFinanceRepository.dated(List<_FinanceEntryFixture> entries)
      : _fixedSummary = null,
        _entries = entries;

  final FinanceSummary? _fixedSummary;
  final List<_FinanceEntryFixture>? _entries;

  @override
  Future<void> save(FinancialEntryDraft draft) async {}

  @override
  Stream<FinanceSummary> watchSummary(FlockId flockId, {DateTime? start, DateTime? end}) {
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
    return Stream.value(FinanceSummary(totalExpenses: MoneyRial(expenses), totalIncome: MoneyRial(income)));
  }
}
