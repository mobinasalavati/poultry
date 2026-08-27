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

  Stream<ReportState> watchReport({
    ReportPeriod period = ReportPeriod.monthly,
    DateTime? now,
    DateTime? customStart,
    DateTime? customEnd,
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

    final allLogs = await dailyLogRepository.watch(flock.id).first;
    final logs = (now == null && customStart == null && customEnd == null)
        ? allLogs
        : allLogs.where((log) => range.contains(log.date)).toList(growable: false);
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

    yield ReportState(
      period: period,
      range: range,
      flock: flock,
      dailyRecordCount: logs.length,
      totalMortality: totalMortality,
      totalFeedKg: totalFeedKg,
      totalWaterLiters: totalWaterLiters,
      financeSummary: financeSummary,
    );
  }
}
