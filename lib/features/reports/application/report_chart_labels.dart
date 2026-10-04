import '../../../app/app_strings.dart';
import '../../../core/date/jalali_date_service.dart';
import '../../../core/format/persian_numerals.dart';
import '../domain/report_chart_data.dart';

/// The axis label for the [index]th chart bucket (0-based), starting at
/// [start]: a Jalali day number, a week ordinal, or a Jalali month name,
/// depending on [unit]. Shared by the Reports screen and its PDF export so
/// both label the same buckets identically.
///
/// See `buildFinanceTrend`'s doc comment on why month buckets (and therefore
/// this label) follow Gregorian month boundaries.
String chartBucketLabel(ChartBucketUnit unit, DateTime start, int index) {
  return switch (unit) {
    ChartBucketUnit.day => toPersianDigits('${toJalaliDate(start).day}'),
    ChartBucketUnit.week =>
      '${AppStrings.reportsChartWeekLabelPrefix}${toPersianDigits('${index + 1}')}',
    ChartBucketUnit.month => jalaliMonthName(toJalaliDate(start).month),
  };
}

/// How many buckets apart labelled ticks should sit so that at most
/// [maxLabels] labels are printed: 1 while everything fits, otherwise
/// `ceil(bucketCount / maxLabels)`. A non-positive [maxLabels] returns 1.
int chartLabelStride(int bucketCount, int maxLabels) {
  if (maxLabels <= 0 || bucketCount <= maxLabels) return 1;
  return (bucketCount + maxLabels - 1) ~/ maxLabels;
}

/// The most X labels the on-screen charts print for [unit] before thinning:
/// up to seven short day/week labels fit a phone width, but month names are
/// wider, so only six.
int defaultMaxChartLabels(ChartBucketUnit unit) => switch (unit) {
  ChartBucketUnit.day || ChartBucketUnit.week => 7,
  ChartBucketUnit.month => 6,
};

/// The axis label to print under the [index]th of [starts] (the buckets'
/// start instants, in order), or '' when the bucket is out of range or is
/// skipped by thinning. At most [maxLabels] (default: [defaultMaxChartLabels])
/// labels are printed, evenly spaced from the first bucket, so a yearly chart
/// or a long custom range does not pile up overlapping labels. Shared by the
/// Reports screen and its PDF export (which passes a larger [maxLabels]
/// because a page is wider than a phone).
String chartBucketAxisLabel(
  ChartBucketUnit unit,
  List<DateTime> starts,
  int index, {
  int? maxLabels,
}) {
  if (index < 0 || index >= starts.length) return '';
  final stride = chartLabelStride(
    starts.length,
    maxLabels ?? defaultMaxChartLabels(unit),
  );
  if (index % stride != 0) return '';
  return chartBucketLabel(unit, starts[index], index);
}
