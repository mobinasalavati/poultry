import 'package:shamsi_date/shamsi_date.dart';

import '../../daily_logs/domain/daily_log_models.dart';
import '../../farms/domain/farm_models.dart';
import '../../finance/domain/finance_models.dart';
import '../../flocks/domain/flock_models.dart';
import 'report_event_models.dart';
import 'report_financial_models.dart';

enum ReportPeriod { daily, weekly, monthly, yearly, custom }

/// What a report is about.
sealed class ReportScope {
  const ReportScope();
}

/// One farm. A null [flockId] means the farm's active flock; a set one means
/// that cycle (typically a closed one) — it must belong to [farmId].
final class FarmReportScope extends ReportScope {
  const FarmReportScope(this.farmId, {this.flockId});

  final FarmId farmId;
  final FlockId? flockId;
}

/// Every flock of every farm (archived farms included), summed.
final class AllFarmsReportScope extends ReportScope {
  const AllFarmsReportScope();
}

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
    final jalaliDay = Jalali.fromDateTime(day);
    return switch (period) {
      ReportPeriod.daily => ReportRange(
        start: day,
        end: day.add(const Duration(days: 1)),
      ),
      ReportPeriod.weekly => _jalaliWeekRange(jalaliDay),
      ReportPeriod.monthly => _jalaliMonthRange(jalaliDay),
      ReportPeriod.yearly => _jalaliYearRange(jalaliDay),
      ReportPeriod.custom => ReportRange(
        start: customStart ?? day,
        end: (customEnd ?? day).add(const Duration(days: 1)),
      ),
    };
  }
}

/// شنبه (Saturday) through جمعه (Friday) — Jalali `weekDay`: 1 = شنبه .. 7 =
/// جمعه, so the week's start is [day] stepped back to the most recent شنبه.
ReportRange _jalaliWeekRange(Jalali day) {
  final start = day.addDays(-(day.weekDay - 1));
  return ReportRange(
    start: start.toDateTime(),
    end: start.addDays(7).toDateTime(),
  );
}

ReportRange _jalaliMonthRange(Jalali day) {
  final start = day.withDay(1);
  return ReportRange(
    start: start.toDateTime(),
    end: start.addMonths(1).toDateTime(),
  );
}

ReportRange _jalaliYearRange(Jalali day) {
  final start = Jalali(day.year, 1, 1);
  return ReportRange(
    start: start.toDateTime(),
    end: Jalali(day.year + 1, 1, 1).toDateTime(),
  );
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
    this.financeEntries = const [],
    this.dailyLogs = const [],
    this.farmName,
    this.isAllFarms = false,
    this.liveBirds,
    this.financials,
    this.karnameh,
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

  /// **Cycle-wide** live birds of [flock]: initial birds minus every dead bird
  /// of the cycle (not just the in-period ones) minus every bird sold. Null
  /// when there is no flock (empty state, all-farms report).
  final int? liveBirds;
  final int dailyRecordCount;
  final int totalMortality;
  final double totalFeedKg;
  final double totalWaterLiters;
  final FinanceSummary? financeSummary;

  /// The finance entries backing [financeSummary], scoped to [range] the
  /// same way the daily-log totals above are — used for the trend/category
  /// charts, which need entry-level detail a scalar summary can't provide.
  final List<FinancialEntry> financeEntries;

  /// The daily logs backing [totalMortality]/[totalFeedKg]/[totalWaterLiters]
  /// above, scoped to [range] the same way [financeEntries] is — used for the
  /// mortality trend chart, which needs per-day detail a scalar total can't
  /// provide.
  final List<DailyLog> dailyLogs;

  /// The reported farm's name; null for the all-farms report (and for the
  /// transitional single-farm path that has no farm scope).
  final String? farmName;

  /// True for the all-farms report: [flock] and [metrics] are null and every
  /// total sums every flock of every farm.
  final bool isAllFarms;

  /// Cash flow, balances, unreviewed deals and the extra charts' data. Null
  /// only for the empty "no flock" state.
  final ReportFinancials? financials;

  /// The karnameh summary and timeline events. Null only for the empty "no
  /// flock" state.
  final ReportKarnameh? karnameh;

  @override
  bool operator ==(Object other) =>
      other is ReportState &&
      other.period == period &&
      other.flock == flock &&
      other.dailyRecordCount == dailyRecordCount &&
      other.totalMortality == totalMortality &&
      other.totalFeedKg == totalFeedKg &&
      other.totalWaterLiters == totalWaterLiters &&
      other.financeSummary == financeSummary &&
      _listEquals(other.financeEntries, financeEntries) &&
      _listEquals(other.dailyLogs, dailyLogs) &&
      other.farmName == farmName &&
      other.isAllFarms == isAllFarms &&
      other.liveBirds == liveBirds &&
      other.financials == financials &&
      other.karnameh == karnameh;

  @override
  int get hashCode => Object.hash(
    period,
    flock,
    dailyRecordCount,
    totalMortality,
    totalFeedKg,
    totalWaterLiters,
    financeSummary,
    Object.hashAll(financeEntries),
    Object.hashAll(dailyLogs),
    farmName,
    isAllFarms,
    liveBirds,
    financials,
    karnameh,
  );
}

bool _listEquals<T>(List<T> a, List<T> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
