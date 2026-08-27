import '../../daily_logs/data/daily_log_repository.dart';
import '../../finance/data/finance_repository.dart';
import '../../flocks/data/flock_repository.dart';
import '../domain/report_models.dart';

final class ReportController {
  const ReportController({
    required this.flockRepository,
    required this.dailyLogRepository,
    required this.financeRepository,
  });

  final FlockRepository flockRepository;
  final DailyLogRepository dailyLogRepository;
  final FinanceRepository financeRepository;

  /// Emits a [ReportState] snapshot and then re-emits whenever the flock's
  /// daily logs change, re-reading the period-scoped finance summary for each
  /// emission so the reports screen stays live while it is open.
  ///
  /// Consecutive identical states are collapsed with [Stream.distinct] (see
  /// [ReportState.==]) so an unrelated daily-log write does not force a
  /// visible rebuild.
  Stream<ReportState> watchReport({
    ReportPeriod period = ReportPeriod.monthly,
    DateTime? now,
    DateTime? customStart,
    DateTime? customEnd,
  }) {
    return _watchReport(
      period: period,
      now: now,
      customStart: customStart,
      customEnd: customEnd,
    ).distinct();
  }

  Stream<ReportState> _watchReport({
    required ReportPeriod period,
    required DateTime? now,
    required DateTime? customStart,
    required DateTime? customEnd,
  }) async* {
    final range = ReportRange.forPeriod(
      period,
      now: now,
      customStart: customStart,
      customEnd: customEnd,
    );
    final flock = await flockRepository.active();
    if (flock == null) {
      yield ReportState(period: period, range: range);
      return;
    }

    // Drive off the flock's daily-log stream so the report re-emits on every
    // write, re-reading the period-scoped finance summary for each emission.
    // `asyncMap` (rather than `await for`) is used deliberately: it tears down
    // its source subscription synchronously when the listener cancels, whereas
    // an `async*`/`await for` generator parked on an idle Drift stream never
    // observes the cancel and hangs `StreamSubscription.cancel()`.
    yield* dailyLogRepository.watch(flock.id).asyncMap((allLogs) async {
      final logs = allLogs
          .where((log) => range.contains(log.date))
          .toList(growable: false);
      final financeSummary = await financeRepository
          .watchSummary(
            flock.id,
            start: range.start,
            // ReportRange.end is exclusive; watchSummary's isBetweenValues is
            // inclusive, so step back one millisecond to keep the boundary
            // semantics identical to ReportRange.contains.
            end: range.end.subtract(const Duration(milliseconds: 1)),
          )
          .first;
      final totalMortality = logs.fold<int>(0, (total, log) => total + log.mortalityCount);
      final totalFeedKg = logs.fold<double>(0, (total, log) => total + log.feedKg);
      final totalWaterLiters = logs.fold<double>(0, (total, log) => total + log.waterLiters);

      return ReportState(
        period: period,
        range: range,
        flock: flock,
        dailyRecordCount: logs.length,
        totalMortality: totalMortality,
        totalFeedKg: totalFeedKg,
        totalWaterLiters: totalWaterLiters,
        financeSummary: financeSummary,
      );
    });
  }
}
