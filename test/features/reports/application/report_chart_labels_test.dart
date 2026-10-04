import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app_strings.dart';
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

    test('day: a two-digit Jalali day (above 9)', () {
      // 2026-03-31 is 1405/01/11.
      expect(
        chartBucketLabel(ChartBucketUnit.day, DateTime(2026, 3, 31), 0),
        '۱۱',
      );
    });

    test('week: the week prefix plus the 1-based ordinal', () {
      expect(
        chartBucketLabel(ChartBucketUnit.week, DateTime(2026, 3, 21), 2),
        '${AppStrings.reportsChartWeekLabelPrefix}۳',
      );
    });

    test('week: index 0 is week 1', () {
      expect(
        chartBucketLabel(ChartBucketUnit.week, DateTime(2026, 3, 21), 0),
        '${AppStrings.reportsChartWeekLabelPrefix}۱',
      );
    });

    test('week: a double-digit ordinal', () {
      expect(
        chartBucketLabel(ChartBucketUnit.week, DateTime(2026, 3, 21), 11),
        '${AppStrings.reportsChartWeekLabelPrefix}۱۲',
      );
    });

    test('month: the Jalali month name of the bucket start', () {
      // Literal on purpose: the test must not just re-use the code under test.
      expect(
        chartBucketLabel(ChartBucketUnit.month, DateTime(2026, 3, 21), 0),
        'فروردین',
      );
    });

    test('year boundary: the day before Nowruz is still Esfand', () {
      // 2026-03-20 is 1404/12/29, the last day of the previous Jalali year.
      expect(
        chartBucketLabel(ChartBucketUnit.month, DateTime(2026, 3, 20), 0),
        'اسفند',
      );
      expect(
        chartBucketLabel(ChartBucketUnit.day, DateTime(2026, 3, 20), 0),
        '۲۹',
      );
    });
  });

  group('chartLabelStride', () {
    test('is 1 while the buckets fit', () {
      expect(chartLabelStride(1, 6), 1);
      expect(chartLabelStride(6, 6), 1);
    });

    test('is the ceiling of buckets / maxLabels past that', () {
      expect(chartLabelStride(7, 6), 2);
      expect(chartLabelStride(12, 6), 2);
      expect(chartLabelStride(13, 6), 3);
      expect(chartLabelStride(60, 12), 5);
    });

    test('a non-positive maxLabels never divides by zero', () {
      expect(chartLabelStride(10, 0), 1);
    });
  });

  group('chartBucketAxisLabel', () {
    // Twelve month buckets starting January 2026.
    final months = [for (var i = 0; i < 12; i++) DateTime(2026, 1 + i, 1)];

    test('out-of-range indices have no label', () {
      expect(chartBucketAxisLabel(ChartBucketUnit.month, months, -1), '');
      expect(chartBucketAxisLabel(ChartBucketUnit.month, months, 12), '');
    });

    test('month buckets are thinned to every second label by default', () {
      final shown = [
        for (var i = 0; i < months.length; i++)
          chartBucketAxisLabel(ChartBucketUnit.month, months, i),
      ];
      expect(shown.where((l) => l.isNotEmpty).length, 6);
      for (var i = 0; i < shown.length; i++) {
        expect(shown[i].isNotEmpty, i.isEven, reason: 'index $i');
      }
      // The first label is the real label of the first bucket.
      expect(shown.first, chartBucketLabel(ChartBucketUnit.month, months[0], 0));
    });

    test('a wider maxLabels (the PDF) shows all twelve', () {
      for (var i = 0; i < months.length; i++) {
        expect(
          chartBucketAxisLabel(
            ChartBucketUnit.month,
            months,
            i,
            maxLabels: 12,
          ),
          isNotEmpty,
        );
      }
    });

    test('seven day/week buckets are all labelled by default', () {
      final days = [for (var i = 0; i < 7; i++) DateTime(2026, 3, 21 + i)];
      for (var i = 0; i < days.length; i++) {
        expect(
          chartBucketAxisLabel(ChartBucketUnit.day, days, i),
          isNotEmpty,
        );
      }
    });

    test('60 month buckets show exactly 12 labels at the PDF cap', () {
      // maxLabels 12 over 60 buckets gives a stride of 5: indices 0, 5, ..., 55.
      final many = [for (var i = 0; i < 60; i++) DateTime(2021, 1 + i, 1)];
      final shownIndices = [
        for (var i = 0; i < many.length; i++)
          if (chartBucketAxisLabel(ChartBucketUnit.month, many, i, maxLabels: 12)
              .isNotEmpty)
            i,
      ];
      expect(shownIndices, [for (var i = 0; i < 12; i++) i * 5]);
    });
  });
}
