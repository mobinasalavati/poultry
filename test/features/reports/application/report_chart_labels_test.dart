import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app_strings.dart';
import 'package:poultryfarm/core/date/jalali_date_service.dart';
import 'package:poultryfarm/features/reports/application/report_chart_labels.dart';
import 'package:poultryfarm/features/reports/domain/report_chart_data.dart';

void main() {
  group('chartBucketLabel', () {
    test('day: the Jalali day-of-month in Persian digits', () {
      // 2026-03-21 is 1405/01/01 (same conversion as
      // report_pdf_service_test.dart's daily-range case).
      expect(
        chartBucketLabel(ChartBucketUnit.day, DateTime(2026, 3, 21), 0),
        '۱',
      );
    });

    test('week: the week prefix plus the 1-based ordinal', () {
      expect(
        chartBucketLabel(ChartBucketUnit.week, DateTime(2026, 3, 21), 2),
        '${AppStrings.reportsChartWeekLabelPrefix}۳',
      );
    });

    test('month: the Jalali month name of the bucket start', () {
      expect(
        chartBucketLabel(ChartBucketUnit.month, DateTime(2026, 3, 21), 0),
        jalaliMonthName(1),
      );
    });
  });
}
