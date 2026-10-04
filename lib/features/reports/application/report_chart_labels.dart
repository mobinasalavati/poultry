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
