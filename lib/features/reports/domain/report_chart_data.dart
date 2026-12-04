import '../../daily_logs/domain/daily_log_models.dart';
import '../../finance/domain/finance_models.dart';
import 'report_models.dart';

/// The calendar unit each bar/point on the finance trend chart represents,
/// chosen so a period never renders an unreadable number of bars: a few for
/// daily/weekly (one per day), a handful for monthly (one per week), and up
/// to twelve for yearly/custom (one per month).
enum ChartBucketUnit { day, week, month }

ChartBucketUnit bucketUnitFor(ReportPeriod period) => switch (period) {
  ReportPeriod.daily || ReportPeriod.weekly => ChartBucketUnit.day,
  ReportPeriod.monthly => ChartBucketUnit.week,
  ReportPeriod.yearly || ReportPeriod.custom => ChartBucketUnit.month,
};

/// One point on the income/expense trend chart: a calendar bucket's totals,
/// in canonical rial. [start] is the bucket's first instant (local), for the
/// presentation layer to turn into a display label.
final class FinanceTrendBucket {
  const FinanceTrendBucket({
    required this.start,
    required this.incomeRial,
    required this.expenseRial,
  });

  final DateTime start;
  final int incomeRial;
  final int expenseRial;
}

/// Buckets [entries] (already period-scoped — see [ReportState.financeEntries])
/// into calendar-aligned totals across [range], one bucket per [unit].
///
/// [range]'s "yearly" period is itself defined in Gregorian calendar terms
/// (see [ReportRange.forPeriod]), so month buckets here follow Gregorian
/// month boundaries too — a bucket's Jalali month name (via
/// `jalaliMonthName`) is only an approximate label as a result, matching the
/// existing simplification rather than introducing new Jalali-year math.
List<FinanceTrendBucket> buildFinanceTrend({
  required List<FinancialEntry> entries,
  required ReportRange range,
  required ChartBucketUnit unit,
}) {
  final starts = chartBucketStarts(range, unit);
  final income = List<int>.filled(starts.length, 0);
  final expense = List<int>.filled(starts.length, 0);
  for (final entry in entries) {
    final localDate = entry.entryDate.toLocal();
    final index = chartBucketIndex(localDate, range, unit);
    if (index < 0 || index >= starts.length) continue;
    if (entry.direction == FinanceDirection.income) {
      income[index] += entry.amount.value;
    } else {
      expense[index] += entry.amount.value;
    }
  }
  return [
    for (var i = 0; i < starts.length; i++)
      FinanceTrendBucket(
        start: starts[i],
        incomeRial: income[i],
        expenseRial: expense[i],
      ),
  ];
}

/// One point on the mortality trend chart: a calendar bucket's mortality
/// count. Mirrors [FinanceTrendBucket] — [mortalityCount] is the total
/// *within that bucket*, not a cumulative running total, so the chart reads
/// consistently with the finance trend chart next to it.
final class MortalityTrendBucket {
  const MortalityTrendBucket({
    required this.start,
    required this.mortalityCount,
  });

  final DateTime start;
  final int mortalityCount;
}

/// Buckets [logs] (already period-scoped — see [ReportState.dailyLogs]) into
/// calendar-aligned mortality totals across [range], one bucket per [unit].
/// Mirrors [buildFinanceTrend]'s bucketing exactly, reusing the same
/// [chartBucketStarts]/[chartBucketIndex] helpers below, so the mortality trend chart
/// stays aligned with the finance trend chart for the same period.
List<MortalityTrendBucket> buildMortalityTrend({
  required List<DailyLog> logs,
  required ReportRange range,
  required ChartBucketUnit unit,
}) {
  final starts = chartBucketStarts(range, unit);
  final mortality = List<int>.filled(starts.length, 0);
  for (final log in logs) {
    final localDate = log.date.toLocal();
    final index = chartBucketIndex(localDate, range, unit);
    if (index < 0 || index >= starts.length) continue;
    mortality[index] += log.mortalityCount;
  }
  return [
    for (var i = 0; i < starts.length; i++)
      MortalityTrendBucket(start: starts[i], mortalityCount: mortality[i]),
  ];
}

List<DateTime> chartBucketStarts(ReportRange range, ChartBucketUnit unit) {
  switch (unit) {
    case ChartBucketUnit.day:
      final days = range.end.difference(range.start).inDays;
      return [
        for (var i = 0; i < days; i++) range.start.add(Duration(days: i)),
      ];
    case ChartBucketUnit.week:
      final days = range.end.difference(range.start).inDays;
      final weeks = (days / 7).ceil();
      return [
        for (var i = 0; i < weeks; i++) range.start.add(Duration(days: i * 7)),
      ];
    case ChartBucketUnit.month:
      final starts = <DateTime>[];
      var cursor = DateTime(range.start.year, range.start.month);
      while (cursor.isBefore(range.end)) {
        starts.add(cursor);
        cursor = DateTime(cursor.year, cursor.month + 1);
      }
      return starts;
  }
}

int chartBucketIndex(
  DateTime localDate,
  ReportRange range,
  ChartBucketUnit unit,
) {
  switch (unit) {
    case ChartBucketUnit.day:
      final start = DateTime(
        range.start.year,
        range.start.month,
        range.start.day,
      );
      final date = DateTime(localDate.year, localDate.month, localDate.day);
      return date.difference(start).inDays;
    case ChartBucketUnit.week:
      return localDate.difference(range.start).inDays ~/ 7;
    case ChartBucketUnit.month:
      final startMonths = range.start.year * 12 + range.start.month;
      final dateMonths = localDate.year * 12 + localDate.month;
      return dateMonths - startMonths;
  }
}

/// One category's total expense, in canonical rial.
final class CategoryAmount {
  const CategoryAmount({required this.category, required this.amountRial});

  final String category;
  final int amountRial;
}

/// Sums [entries]' expense amounts by [FinancialEntry.category], descending
/// by amount. Income entries are excluded — this chart is specifically the
/// farmer's expense breakdown.
List<CategoryAmount> buildExpenseByCategory(List<FinancialEntry> entries) {
  final totals = <String, int>{};
  for (final entry in entries) {
    if (entry.direction != FinanceDirection.expense) continue;
    totals.update(
      entry.category,
      (value) => value + entry.amount.value,
      ifAbsent: () => entry.amount.value,
    );
  }
  final result = [
    for (final entry in totals.entries)
      CategoryAmount(category: entry.key, amountRial: entry.value),
  ];
  result.sort((a, b) => b.amountRial.compareTo(a.amountRial));
  return result;
}

/// The expense entries whose [FinancialEntry.category] equals [category]
/// exactly — the same key [buildExpenseByCategory] groups by — in input order.
/// Income entries never match, even when they share the category name.
List<FinancialEntry> expenseEntriesForCategory(
  List<FinancialEntry> entries,
  String category,
) => [
  for (final entry in entries)
    if (entry.direction == FinanceDirection.expense &&
        entry.category == category)
      entry,
];

/// Caps [categories] at [maxSlices] individually-colored slices, folding
/// any remainder into one bucket labeled [otherLabel] — a pie chart with
/// more slices than distinct series colors becomes unreadable regardless
/// of palette size. [otherLabel] is passed in rather than read from
/// AppStrings to keep this file free of a presentation-layer dependency.
///
/// [categories] is expected already sorted descending by amount (as
/// [buildExpenseByCategory]'s result already is) — the top `maxSlices - 1`
/// entries are kept as-is and everything past that is summed into one final
/// [CategoryAmount] labeled [otherLabel].
///
/// Categories are free-form, so a user category literally equal to
/// [otherLabel] is not disambiguated (a known, accepted limitation; the
/// default label is chosen to be an unlikely thing to type).
List<CategoryAmount> capCategoriesForChart({
  required List<CategoryAmount> categories,
  required String otherLabel,
  int maxSlices = 6,
}) {
  if (categories.length <= maxSlices) return categories;
  final kept = categories.take(maxSlices - 1).toList(growable: false);
  final remainder = categories
      .skip(maxSlices - 1)
      .fold<int>(0, (total, category) => total + category.amountRial);
  return [...kept, CategoryAmount(category: otherLabel, amountRial: remainder)];
}
