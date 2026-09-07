import '../../finance/domain/finance_models.dart';
import '../../flocks/domain/flock_models.dart';

enum ReportPeriod { daily, weekly, monthly, yearly, custom }

final class ReportRange {
  const ReportRange({required this.start, required this.end});

  final DateTime start;
  final DateTime end;

  bool contains(DateTime value) {
    final date = value.toLocal();
    return !date.isBefore(start) && date.isBefore(end);
  }

  static ReportRange forPeriod(
    ReportPeriod period, {
    DateTime? now,
    DateTime? customStart,
    DateTime? customEnd,
  }) {
    final current = (now ?? DateTime.now()).toLocal();
    final day = DateTime(current.year, current.month, current.day);
    return switch (period) {
      ReportPeriod.daily => ReportRange(start: day, end: day.add(const Duration(days: 1))),
      ReportPeriod.weekly => ReportRange(
          start: day.subtract(Duration(days: day.weekday - 1)),
          end: day.subtract(Duration(days: day.weekday - 1)).add(const Duration(days: 7)),
        ),
      ReportPeriod.monthly => ReportRange(
          start: DateTime(day.year, day.month),
          end: DateTime(day.year, day.month + 1),
        ),
      ReportPeriod.yearly => ReportRange(
          start: DateTime(day.year),
          end: DateTime(day.year + 1),
        ),
      ReportPeriod.custom => ReportRange(
          start: customStart ?? day,
          end: (customEnd ?? day).add(const Duration(days: 1)),
        ),
    };
  }
}

final class ReportState {
  const ReportState({
    this.period = ReportPeriod.monthly,
    this.range,
    this.flock,
    this.metrics,
    this.dailyRecordCount = 0,
    this.totalMortality = 0,
    this.totalFeedKg = 0,
    this.totalWaterLiters = 0,
    this.financeSummary,
  });

  final ReportPeriod period;
  final ReportRange? range;
  final Flock? flock;

  /// **Period-scoped**, not cycle-wide: it is folded from the daily logs
  /// inside [range] only. `fcr` and `feedPerLiveBirdKg` are meaningful that
  /// way (numerator and denominator both come from the same in-period logs),
  /// but `liveBirds` and `cumulativeMortality` are not — they subtract only
  /// the in-period mortality from `flock.initialBirds`, so they overstate the
  /// true live-bird count whenever the period excludes earlier days.
  final FlockMetrics? metrics;
  final int dailyRecordCount;
  final int totalMortality;
  final double totalFeedKg;
  final double totalWaterLiters;
  final FinanceSummary? financeSummary;

  @override
  bool operator ==(Object other) =>
      other is ReportState &&
      other.period == period &&
      other.flock == flock &&
      other.dailyRecordCount == dailyRecordCount &&
      other.totalMortality == totalMortality &&
      other.totalFeedKg == totalFeedKg &&
      other.totalWaterLiters == totalWaterLiters &&
      other.financeSummary == financeSummary;

  @override
  int get hashCode => Object.hash(
        period,
        flock,
        dailyRecordCount,
        totalMortality,
        totalFeedKg,
        totalWaterLiters,
        financeSummary,
      );
}
