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

final class _FakeFinanceRepository implements FinanceRepository {
  _FakeFinanceRepository([this.summary = const FinanceSummary(totalExpenses: MoneyRial(0), totalIncome: MoneyRial(0))]);
  final FinanceSummary summary;
  @override
  Future<void> save(FinancialEntryDraft draft) async {}
  @override
  Stream<FinanceSummary> watchSummary(FlockId flockId, {DateTime? start, DateTime? end}) => Stream.value(summary);
}
