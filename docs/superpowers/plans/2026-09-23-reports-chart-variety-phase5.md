# Reports Chart Variety — Phase 5: Verification and Polish Implementation Plan

> phased-delivery: stage=phase-plan phase=5 roadmap=docs/superpowers/plans/2026-09-23-reports-chart-variety-roadmap.md planning_baseline=5ed4e41fe3372eebf0acddec123ec601db761869 status=complete

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Close the polish and coverage gaps found in the phase 1-4 reviews of the three report charts (income/expense bars, mortality line, expense pie) on both the Reports screen and the PDF export, then prove the whole feature with a stress test, a real rendered PDF, a clean `flutter analyze` and a green `flutter test`.

**Architecture:** Everything already ships; this phase adds only small, cheap, high-value changes. Logic that the screen and the PDF used to duplicate or get wrong separately moves into pure functions (`lib/features/reports/domain/report_chart_layout.dart` for Y-axis ticks and bar widths, `chartBucketAxisLabel` in `report_chart_labels.dart` for X-label thinning) that both renderers call and that are unit-tested directly. The screen and the PDF builders are then switched over to them, the pie legend/label bugs are fixed once, and tests fill the documented coverage holes.

**Tech Stack:** Flutter/Dart, `fl_chart` (screen), `pdf` 3.12.0 (`package:pdf/widgets.dart as pw`), `flutter_test`. PDF tests stay plain `test()`; screen tests use the existing fake-repository `testWidgets` harness in `reports_screen_test.dart`. Do NOT add a real Drift repository to any widget test (see `KNOWN_ISSUES.md`).

**Project constraints that apply to every task (from CLAUDE.md):** domain files are pure Dart (no Flutter/Drift imports); every Persian string in `lib/features/*/presentation/` is a constant in `lib/app/app_strings.dart` (never an inline literal — the check at the end of Tasks 2, 3 and 6 enforces it); colours, spacing and font sizes come only from `lib/app/design/tokens.dart` (PDF font sizes stay literals, the existing convention in `report_pdf_charts.dart`); money is integer canonical rial, تومان is display-only.

## What has landed (grounded in `git log c1298cf..HEAD --stat`)

Phase 4 is complete (HEAD `5ed4e41`). It added: `lib/app/design/chart_palette.dart` (+test), `chartBucketLabel` in `report_chart_labels.dart` (+test), `report_pdf_charts.dart` (360 lines: three `pw.Widget` builders, `pdfColorOf`, `_bucketAxis`) with `report_pdf_charts_test.dart` (317 lines), the wiring into `report_pdf_service.dart` (`_unbreakable` Inseparable blocks plus a full uncapped category table), and `report_pdf_service_test.dart` (331 lines, including a 9-category + literal «سایر» smoke case). The screen (`reports_screen.dart`, 919 lines) already consumes `chartSeriesColor`/`chartBucketLabel`. What is still open is exactly the carry-over list below.

## Triage of carry-over items

| Item | Decision | Task |
| --- | --- | --- |
| Mortality Y-tick math duplicated screen/PDF; tests for max 1, 2, 3, 7, 9 | Do (pure function `mortalityYAxis`) | 1, 2, 4 |
| Mortality extra top Y tick crowds on screen | Do (screen `maxY` becomes the top tick) | 2 |
| Duplicate Y labels in PDF finance chart with tiny maxima | Do (`financeYTicks` drops equal-label ticks) | 1, 4 |
| X labels crowd with many buckets (screen and PDF) | Do (`chartBucketAxisLabel` thins by stride; bar width shrinks via `chartBarRodWidth`) | 1, 2, 4 |
| Single-bucket daily chart is a lone dot | Do the cheap part: centre the point/bars (a single value cannot be a line) | 2, 4 |
| Category named «سایر» collides with the synthetic "other" slice | Do (rename the synthetic label) | 3 |
| PDF pie legend spans full width | Do (fixed-width centred legend, wrapped names) | 4 |
| Untested: list-dot colours, exactly-6-category boundary | Do | 3 |
| `report_chart_labels_test` gaps | Do | 1 |
| Charts have no Semantics | Do (label on the chart painter, screen only) | 2 |
| `report_pdf_charts_test` on LTR `pw.Page` | Do (render through RTL `pw.MultiPage`) | 4 |
| PDF stress: ~60 month buckets + 150-char category | Do | 4, 5 |
| Visual inspection of a real PDF with `pdftoppm` | Do | 5 |
| Comment pointing screen code at the PDF builders | Do | 2 |
| `chartSeries1` close to `AppColors.rust` | Measured, deferred (see end) | — |
| Final analyze/test/Persian-literal gate | Do | 6 |

## File structure

| File | Responsibility | Tasks |
| --- | --- | --- |
| `lib/features/reports/domain/report_chart_layout.dart` (create) | Pure `mortalityYAxis`, `financeYTicks`, `chartBarRodWidth` | 1 |
| `test/features/reports/domain/report_chart_layout_test.dart` (create) | Tests for the above | 1 |
| `lib/features/reports/application/report_chart_labels.dart` (modify) | Adds `chartLabelStride`, `defaultMaxChartLabels`, `chartBucketAxisLabel` | 1 |
| `test/features/reports/application/report_chart_labels_test.dart` (modify) | Closes the label test gaps, tests the new functions | 1 |
| `lib/features/reports/presentation/reports_screen.dart` (modify) | Uses the shared helpers, centres single bucket, Semantics, mirror comments | 2 |
| `lib/app/app_strings.dart` (modify) | Three chart semantics labels; `reportsOtherCategoryLabel` renamed | 2, 3 |
| `test/features/reports/presentation/reports_screen_test.dart` (modify) | Screen tests for all of the above | 2, 3 |
| `test/features/reports/domain/report_chart_data_test.dart` (modify) | Distinct-label regression test | 3 |
| `lib/features/reports/application/report_pdf_charts.dart` (modify) | Shared helpers, single-bucket axis, compact legend | 4 |
| `lib/features/reports/application/report_pdf_service.dart` (modify) | Category table column widths | 4 |
| `test/features/reports/application/report_pdf_charts_test.dart` (modify) | RTL render, tiny maxima, 60 buckets, long names | 4 |
| `test/features/reports/application/report_pdf_service_test.dart` (modify) | Full-document stress test | 5 |
| `test/features/reports/application/report_pdf_visual_dump_test.dart` (temporary, never committed) | Writes sample PDFs for `pdftoppm` | 5 |

---

### Task 1: pure chart layout helpers + axis label thinning + label test gaps

Everything here is Flutter-free and unit-testable; the screen (Task 2) and PDF (Task 4) then consume it.

**Files:**
- Create: `lib/features/reports/domain/report_chart_layout.dart`
- Create: `test/features/reports/domain/report_chart_layout_test.dart`
- Modify: `lib/features/reports/application/report_chart_labels.dart`
- Modify: `test/features/reports/application/report_chart_labels_test.dart`

- [ ] **Step 1: Write the failing layout tests**

Create `test/features/reports/domain/report_chart_layout_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/features/reports/domain/report_chart_layout.dart';

void main() {
  group('mortalityYAxis', () {
    // headroom = ceil(max * 1.2); interval = ceil(headroom / 4);
    // ticks = 0, interval, 2*interval ... up to the first multiple >= headroom.
    final cases = <int, ({int interval, List<int> ticks})>{
      1: (interval: 1, ticks: [0, 1, 2]),
      2: (interval: 1, ticks: [0, 1, 2, 3]),
      3: (interval: 1, ticks: [0, 1, 2, 3, 4]),
      7: (interval: 3, ticks: [0, 3, 6, 9]),
      9: (interval: 3, ticks: [0, 3, 6, 9, 12]),
    };
    for (final entry in cases.entries) {
      test('max ${entry.key}', () {
        final axis = mortalityYAxis(entry.key);
        expect(axis.interval, entry.value.interval);
        expect(axis.ticks, entry.value.ticks);
        expect(axis.maxY, entry.value.ticks.last);
      });
    }

    test('a non-positive max falls back to a harmless 0..1 axis', () {
      expect(mortalityYAxis(0).ticks, [0, 1]);
      expect(mortalityYAxis(-5).ticks, [0, 1]);
    });

    test('invariants hold for every max up to 2000', () {
      for (var max = 1; max <= 2000; max++) {
        final axis = mortalityYAxis(max);
        expect(axis.ticks.first, 0, reason: 'max $max');
        expect(axis.ticks.last, greaterThanOrEqualTo(max), reason: 'max $max');
        expect(axis.ticks.length, lessThanOrEqualTo(5), reason: 'max $max');
        for (var i = 1; i < axis.ticks.length; i++) {
          expect(axis.ticks[i] - axis.ticks[i - 1], axis.interval);
        }
      }
    });
  });

  group('financeYTicks', () {
    String rial(int v) => '$v';
    String tomanLike(int v) => '${v ~/ 10}';

    test('keeps 0, the midpoint and the max when labels differ', () {
      expect(financeYTicks(maxRial: 100, format: tomanLike), [0, 50, 100]);
    });

    test('tiny maxima never repeat a label', () {
      // 1 rial: midpoint 0 would repeat the "0" label.
      expect(financeYTicks(maxRial: 1, format: rial), [0, 1]);
      // 2 rial: midpoint 1 is a distinct label.
      expect(financeYTicks(maxRial: 2, format: rial), [0, 1, 2]);
      // 15 rial displayed in toman: midpoint 7 -> "0", same as the zero tick.
      expect(financeYTicks(maxRial: 15, format: tomanLike), [0, 15]);
    });

    test('0 and the max are always kept, even if their labels coincide', () {
      // 4 rial in toman is "0" -> "0": nothing sensible to drop but the middle.
      expect(financeYTicks(maxRial: 4, format: tomanLike), [0, 4]);
    });
  });

  group('chartBarRodWidth', () {
    test('uses the maximum width while the budget allows', () {
      expect(chartBarRodWidth(1, maxWidth: 10, budget: 120), 10);
      expect(chartBarRodWidth(12, maxWidth: 10, budget: 120), 10);
    });

    test('shrinks proportionally past that', () {
      expect(chartBarRodWidth(24, maxWidth: 10, budget: 120), 5);
      expect(chartBarRodWidth(30, maxWidth: 6, budget: 180), 6);
      expect(chartBarRodWidth(60, maxWidth: 6, budget: 180), 3);
    });

    test('never goes below the minimum width', () {
      expect(chartBarRodWidth(500, maxWidth: 10, budget: 120), 1.5);
    });

    test('zero buckets returns the maximum width', () {
      expect(chartBarRodWidth(0, maxWidth: 10, budget: 120), 10);
    });
  });
}
```

- [ ] **Step 2: Run to verify it fails**

Run: `flutter test test/features/reports/domain/report_chart_layout_test.dart`
Expected: FAIL to compile (`report_chart_layout.dart` does not exist).

- [ ] **Step 3: Implement the layout helpers**

Create `lib/features/reports/domain/report_chart_layout.dart`:

```dart
import 'dart:math' as math;

/// Y-axis layout for the mortality trend chart, shared by the Reports screen
/// and its PDF export so both draw identical ticks.
///
/// Mortality is a bird count, so every tick is a whole number. [ticks] runs
/// from 0 in steps of [interval] up to the first multiple that clears the
/// headroom-padded maximum, so the axis ends exactly on a labelled tick (no
/// extra, non-multiple label squeezed in at the top).
final class MortalityYAxis {
  const MortalityYAxis({required this.interval, required this.ticks});

  final int interval;
  final List<int> ticks;

  /// The top of the axis: always equal to the last tick.
  int get maxY => ticks.last;
}

/// Builds the [MortalityYAxis] for a series whose largest bucket is
/// [maxCount]. Headroom is `ceil(maxCount * 1.2)` and the interval is
/// `ceil(headroom / 4)` (so at most five ticks), computed in integer
/// arithmetic to avoid floating-point surprises such as `3 * 1.2`.
///
/// A non-positive [maxCount] (callers show an empty state instead of a chart
/// then) returns a harmless `0..1` axis rather than throwing.
MortalityYAxis mortalityYAxis(int maxCount) {
  if (maxCount <= 0) return const MortalityYAxis(interval: 1, ticks: [0, 1]);
  final headroom = (maxCount * 6 + 4) ~/ 5; // ceil(maxCount * 1.2)
  final interval = (headroom + 3) ~/ 4; // ceil(headroom / 4), >= 1
  final tickCount = (headroom + interval - 1) ~/ interval; // ceil
  return MortalityYAxis(
    interval: interval,
    ticks: [for (var i = 0; i <= tickCount; i++) i * interval],
  );
}

/// Y ticks (canonical rial) for the PDF finance chart: 0, the midpoint and
/// [maxRial], without ever repeating a printed label. [format] renders a
/// rial amount exactly as the axis will print it, so a midpoint that rounds to
/// the same text as 0 or the max (tiny maxima, or toman display of single
/// rials) is dropped. 0 and [maxRial] are always kept.
///
/// [maxRial] must be positive (callers show an empty state otherwise).
List<int> financeYTicks({
  required int maxRial,
  required String Function(int rial) format,
}) {
  assert(maxRial > 0, 'financeYTicks needs a positive maximum');
  final mid = maxRial ~/ 2;
  final midLabel = format(mid);
  final keepMid =
      mid > 0 &&
      mid < maxRial &&
      midLabel != format(0) &&
      midLabel != format(maxRial);
  return [0, if (keepMid) mid, maxRial];
}

/// Width of one bar in a grouped bar chart with [bucketCount] buckets:
/// [budget] (the total width the bars of one series may share) divided by the
/// bucket count, clamped to [minWidth]..[maxWidth]. Few buckets keep the
/// design width; many buckets (a long custom range) shrink the bars instead of
/// overlapping them.
double chartBarRodWidth(
  int bucketCount, {
  required double maxWidth,
  required double budget,
  double minWidth = 1.5,
}) {
  if (bucketCount <= 0) return maxWidth;
  return math.max(minWidth, math.min(maxWidth, budget / bucketCount));
}
```

- [ ] **Step 4: Run to verify it passes**

Run: `flutter test test/features/reports/domain/report_chart_layout_test.dart`
Expected: PASS (all cases).

- [ ] **Step 5: Write the failing label tests**

Replace `test/features/reports/application/report_chart_labels_test.dart` with:

```dart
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

    test('60 month buckets show at most the PDF cap', () {
      final many = [for (var i = 0; i < 60; i++) DateTime(2021, 1 + i, 1)];
      final shown = [
        for (var i = 0; i < many.length; i++)
          chartBucketAxisLabel(ChartBucketUnit.month, many, i, maxLabels: 12),
      ].where((l) => l.isNotEmpty);
      expect(shown.length, lessThanOrEqualTo(12));
      expect(shown, isNotEmpty);
    });
  });
}
```

- [ ] **Step 6: Run to verify it fails**

Run: `flutter test test/features/reports/application/report_chart_labels_test.dart`
Expected: FAIL to compile (`chartLabelStride`, `chartBucketAxisLabel` undefined). The previously-existing `chartBucketLabel` cases are unchanged logic.

- [ ] **Step 7: Implement label thinning**

Append to `lib/features/reports/application/report_chart_labels.dart` (keep the existing imports and `chartBucketLabel`):

```dart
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
```

- [ ] **Step 8: Run to verify it passes**

Run: `flutter test test/features/reports/application/report_chart_labels_test.dart test/features/reports/domain/report_chart_layout_test.dart`
Expected: PASS. If the Jalali expectations ('۱۱', 'اسفند', '۲۹') fail, the Gregorian-to-Jalali conversion in `lib/core/date/jalali_date_service.dart` disagrees with the dates in the comments; fix the test dates against `toJalaliDate`, never the implementation.

- [ ] **Step 9: Analyze and commit**

Run: `flutter analyze lib/features/reports test/features/reports`
Expected: `No issues found!`

```bash
git add lib/features/reports/domain/report_chart_layout.dart lib/features/reports/application/report_chart_labels.dart test/features/reports/domain/report_chart_layout_test.dart test/features/reports/application/report_chart_labels_test.dart
git commit -m "feat(reports): add pure chart layout helpers and thinned axis labels with full label coverage

Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>"
```

---

### Task 2: Reports screen chart polish — shared helpers, single bucket, thinning, Semantics, mirror notes

**Files:**
- Modify: `lib/app/app_strings.dart` (three semantics labels)
- Modify: `lib/features/reports/presentation/reports_screen.dart` (`_financeTrendChart` ~l.514-610, `_mortalityTrendChart` ~l.612-709, pie block inside `_expenseCategoryChart` ~l.762-785, new `_chartSemantics` helper, one import)
- Test: `test/features/reports/presentation/reports_screen_test.dart`

- [ ] **Step 1: Add the Semantics labels to `AppStrings`**

In `lib/app/app_strings.dart`, directly after `reportsMortalityChartNoDataMessage` (the multi-line constant ending `'اطلاعات تلفات برای نمودار در این دوره ثبت نشده است.';`), add:

```dart
  static const reportsTrendChartSemanticsLabel =
      'نمودار ستونی مقایسه‌ی درآمد و هزینه در هر بازه';
  static const reportsMortalityTrendChartSemanticsLabel =
      'نمودار خطی تلفات در هر بازه';
  static const reportsCategoryChartSemanticsLabel =
      'نمودار حلقه‌ای سهم هر دسته از هزینه‌ها';
```

- [ ] **Step 2: Write the failing screen tests**

Append these tests inside `main()` of `test/features/reports/presentation/reports_screen_test.dart`, immediately after the test named `'mortality trend chart sits in the flock performance section, above the performance section'`. They reuse the file's existing helpers (`_activeFlock`, `_controller`, `_pumpReports`, `_financeEntry`, `_widenViewportForFinanceSection`).

```dart
  testWidgets('mortality Y axis ends exactly on a labelled tick', (
    tester,
  ) async {
    final state = ReportState(
      flock: _activeFlock(),
      dailyRecordCount: 1,
      totalMortality: 9,
      financeSummary: const FinanceSummary(
        totalExpenses: MoneyRial(0),
        totalIncome: MoneyRial(0),
      ),
    );

    _widenViewportForFinanceSection(tester);
    // The fake daily-log repository serves one log dated today with
    // mortalityCount == 9, so the busiest bucket holds 9.
    await _pumpReports(tester, _controller(state));

    final data = tester.widget<LineChart>(find.byType(LineChart)).data;
    final interval = data.titlesData.leftTitles.sideTitles.interval!;
    // mortalityYAxis(9): interval 3, ticks 0,3,6,9,12 -> axis tops out at 12,
    // not at an unlabelled 11 that would crowd the 9 tick.
    expect(interval, 3);
    expect(data.maxY, 12);
    expect(data.maxY % interval, 0);
  });

  testWidgets('a single-bucket (daily) mortality chart centres its point', (
    tester,
  ) async {
    final state = ReportState(
      flock: _activeFlock(),
      dailyRecordCount: 1,
      totalMortality: 3,
      financeSummary: const FinanceSummary(
        totalExpenses: MoneyRial(0),
        totalIncome: MoneyRial(0),
      ),
    );

    _widenViewportForFinanceSection(tester);
    await _pumpReports(tester, _controller(state));
    await tester.ensureVisible(find.text(AppStrings.reportsPeriodDaily));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.reportsPeriodDaily));
    await tester.pumpAndSettle();

    final data = tester.widget<LineChart>(find.byType(LineChart)).data;
    expect(data.lineBarsData.single.spots.single.x, 0);
    // Padded equally on both sides so the lone point sits mid-chart.
    expect(data.minX, -1);
    expect(data.maxX, 1);
  });

  testWidgets('the yearly bar chart thins its X labels instead of crowding '
      'twelve month names', (tester) async {
    final state = ReportState(
      flock: _activeFlock(),
      totalMortality: 1,
      financeSummary: const FinanceSummary(
        totalExpenses: MoneyRial(300),
        totalIncome: MoneyRial(0),
      ),
    );

    _widenViewportForFinanceSection(tester);
    await _pumpReports(
      tester,
      _controller(
        state,
        financeEntries: [_financeEntry(id: 'e1', category: 'دان', amount: 300)],
      ),
    );
    await tester.ensureVisible(find.text(AppStrings.reportsPeriodYearly));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.reportsPeriodYearly));
    await tester.pumpAndSettle();

    final labels = find.descendant(
      of: find.byType(BarChart),
      matching: find.byType(Text),
    );
    expect(labels, findsWidgets);
    // 12 month buckets, screen cap of 6 labels.
    expect(tester.widgetList(labels).length, lessThanOrEqualTo(6));
  });

  testWidgets('each chart carries a Semantics label, and an empty chart '
      'does not hide its no-data message', (tester) async {
    final handle = tester.ensureSemantics();
    final state = ReportState(
      flock: _activeFlock(),
      dailyRecordCount: 1,
      totalMortality: 4,
      financeSummary: const FinanceSummary(
        totalExpenses: MoneyRial(300),
        totalIncome: MoneyRial(0),
      ),
    );

    _widenViewportForFinanceSection(tester);
    await _pumpReports(
      tester,
      _controller(
        state,
        financeEntries: [_financeEntry(id: 'e1', category: 'دان', amount: 300)],
      ),
    );

    expect(
      find.bySemanticsLabel(AppStrings.reportsTrendChartSemanticsLabel),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(AppStrings.reportsMortalityTrendChartSemanticsLabel),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(AppStrings.reportsCategoryChartSemanticsLabel),
      findsOneWidget,
    );
    handle.dispose();
  });

  testWidgets('no chart Semantics label and a visible message when a chart '
      'has no data', (tester) async {
    final handle = tester.ensureSemantics();
    final state = ReportState(
      flock: _activeFlock(),
      totalMortality: 0,
      financeSummary: const FinanceSummary(
        totalExpenses: MoneyRial(0),
        totalIncome: MoneyRial(0),
      ),
    );

    _widenViewportForFinanceSection(tester);
    await _pumpReports(tester, _controller(state));

    expect(
      find.bySemanticsLabel(AppStrings.reportsTrendChartSemanticsLabel),
      findsNothing,
    );
    expect(
      find.bySemanticsLabel(AppStrings.reportsMortalityTrendChartSemanticsLabel),
      findsNothing,
    );
    expect(find.text(AppStrings.reportsMortalityChartNoDataMessage), findsOneWidget);
    handle.dispose();
  });
```

- [ ] **Step 3: Run to verify they fail**

Run: `flutter test test/features/reports/presentation/reports_screen_test.dart --plain-name "mortality Y axis"` and then the file's other new test names (or the whole file).
Expected: the five new tests FAIL (Y axis tops at 11, `minX` is 0, 12 labels, no semantics labels); all pre-existing tests pass.

- [ ] **Step 4: Switch the screen to the shared helpers**

In `lib/features/reports/presentation/reports_screen.dart`:

(a) Add next to the other `../domain/` imports (keep the list ordered as the file does):

```dart
import '../domain/report_chart_layout.dart';
```

(b) Add this helper method to `_ReportsScreenState`, directly above `_noChartData`:

```dart
  /// Gives a drawn chart one plain-language Semantics label. `fl_chart`
  /// paints on a canvas and exposes nothing to a screen reader, so the label
  /// names the chart; the exact figures stay available as text (the category
  /// list, the totals above). Only wrap real charts — the no-data message is
  /// ordinary text and must stay readable.
  Widget _chartSemantics(String label, Widget chart) => Semantics(
    label: label,
    image: true,
    child: ExcludeSemantics(child: chart),
  );
```

(c) Replace the whole `_financeTrendChart` method (doc comment included, from `/// A grouped bar chart of income vs. expense` through its closing brace) with:

```dart
  /// A grouped bar chart of income vs. expense per calendar bucket (see
  /// [bucketUnitFor]) across the report's range. `report.range` is non-null
  /// here for the same reason `report.flock!` is used unguarded throughout
  /// this method: both are only ever set together by [ReportController].
  ///
  /// Mirrored by `buildFinanceTrendPdfBlock` in
  /// `application/report_pdf_charts.dart`: same buckets, same empty state, same
  /// thinned X labels. Change the two together.
  Widget _financeTrendChart(ReportState report) {
    final unit = bucketUnitFor(report.period);
    final buckets = buildFinanceTrend(
      entries: report.financeEntries,
      range: report.range!,
      unit: unit,
    );
    final hasData = buckets.any(
      (bucket) => bucket.incomeRial != 0 || bucket.expenseRial != 0,
    );
    if (!hasData) return _noChartData();

    final maxValue = buckets.fold<double>(
      0,
      (max, bucket) => [
        max,
        bucket.incomeRial.toDouble(),
        bucket.expenseRial.toDouble(),
      ].reduce((a, b) => a > b ? a : b),
    );
    final starts = [for (final bucket in buckets) bucket.start];
    // Twelve buckets keep the design width; a long custom range shrinks the
    // bars instead of overlapping them.
    final rodWidth = chartBarRodWidth(
      buckets.length,
      maxWidth: 10,
      budget: 120,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _chartSemantics(
          AppStrings.reportsTrendChartSemanticsLabel,
          SizedBox(
            height: 180,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: maxValue * 1.2,
                barTouchData: const BarTouchData(enabled: false),
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 24,
                      getTitlesWidget: (value, meta) {
                        final label = chartBucketAxisLabel(
                          unit,
                          starts,
                          value.toInt(),
                        );
                        if (label.isEmpty) return const SizedBox.shrink();
                        return Padding(
                          padding: const EdgeInsets.only(top: AppSpacing.xs),
                          child: Text(
                            label,
                            style: AppTypography.label.copyWith(
                              color: AppColors.inkMuted,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                barGroups: [
                  for (var i = 0; i < buckets.length; i++)
                    BarChartGroupData(
                      x: i,
                      barRods: [
                        BarChartRodData(
                          toY: buckets[i].incomeRial.toDouble(),
                          color: AppColors.pine,
                          width: rodWidth,
                          borderRadius: BorderRadius.zero,
                        ),
                        BarChartRodData(
                          toY: buckets[i].expenseRial.toDouble(),
                          color: AppColors.rust,
                          width: rodWidth,
                          borderRadius: BorderRadius.zero,
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        _chartLegend(),
      ],
    );
  }
```

(d) Replace the whole `_mortalityTrendChart` method (doc comment included) with:

```dart
  /// A line chart of mortality per calendar bucket (see [bucketUnitFor]) across
  /// the report's range — the same buckets, in the same order, as
  /// [_financeTrendChart], so the two read consistently. Plots each bucket's
  /// own total (not a running total). Drawn in [AppColors.rust], the design
  /// system's mortality-alert colour. Returns [_noChartData] when no bucket
  /// recorded any mortality.
  ///
  /// Mirrored by `buildMortalityTrendPdfBlock` in
  /// `application/report_pdf_charts.dart`; both draw their Y ticks from
  /// [mortalityYAxis] and their X labels from [chartBucketAxisLabel]. Change
  /// the two together.
  Widget _mortalityTrendChart(ReportState report) {
    final unit = bucketUnitFor(report.period);
    final buckets = buildMortalityTrend(
      logs: report.dailyLogs,
      range: report.range!,
      unit: unit,
    );
    final maxCount = buckets.fold<int>(
      0,
      (max, bucket) =>
          bucket.mortalityCount > max ? bucket.mortalityCount : max,
    );
    if (maxCount == 0) {
      return _noChartData(AppStrings.reportsMortalityChartNoDataMessage);
    }

    // Whole-number Y axis shared with the PDF. The axis tops out on its last
    // tick, so no extra non-multiple label is squeezed in under the top one.
    final yAxis = mortalityYAxis(maxCount);
    final starts = [for (final bucket in buckets) bucket.start];
    final labelStyle = AppTypography.label.copyWith(color: AppColors.inkMuted);
    // A single bucket (daily period) is padded by one on each side: it would
    // otherwise be a zero-width X axis, and the lone point would hug the left
    // edge. A single value cannot be a line, but it can at least sit mid-chart.
    final singleBucket = buckets.length <= 1;

    return _chartSemantics(
      AppStrings.reportsMortalityTrendChartSemanticsLabel,
      SizedBox(
        height: 180,
        width: double.infinity,
        child: LineChart(
          LineChartData(
            minX: singleBucket ? -1 : 0,
            maxX: singleBucket ? 1 : (buckets.length - 1).toDouble(),
            minY: 0,
            maxY: yAxis.maxY.toDouble(),
            lineTouchData: const LineTouchData(enabled: false),
            gridData: const FlGridData(show: false),
            borderData: FlBorderData(show: false),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              rightTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 32,
                  interval: yAxis.interval.toDouble(),
                  getTitlesWidget: (value, meta) => Text(
                    toPersianDigits('${value.toInt()}'),
                    style: labelStyle,
                  ),
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 24,
                  getTitlesWidget: (value, meta) {
                    final index = value.toInt();
                    if (value != index.toDouble()) {
                      return const SizedBox.shrink();
                    }
                    final label = chartBucketAxisLabel(unit, starts, index);
                    if (label.isEmpty) return const SizedBox.shrink();
                    return Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.xs),
                      child: Text(label, style: labelStyle),
                    );
                  },
                ),
              ),
            ),
            lineBarsData: [
              LineChartBarData(
                spots: [
                  for (var i = 0; i < buckets.length; i++)
                    FlSpot(i.toDouble(), buckets[i].mortalityCount.toDouble()),
                ],
                color: AppColors.rust,
                barWidth: 2,
                isCurved: false,
                dotData: const FlDotData(show: true),
              ),
            ],
          ),
        ),
      ),
    );
  }
```

(e) In `_expenseCategoryChart`, add a doc line `///\n  /// Mirrored by buildExpenseCategoryPdfBlock in application/report_pdf_charts.dart (same capping and slice colours); change the two together.` at the end of the existing doc comment, and replace the pie `SizedBox` (the first element inside `if (totalAmount > 0) ...[`) so it is wrapped:

old:
```dart
          SizedBox(
            height: 180,
            width: double.infinity,
            child: PieChart(
              PieChartData(
                sectionsSpace: 2,
                centerSpaceRadius: 40,
                borderData: FlBorderData(show: false),
                pieTouchData: PieTouchData(enabled: false),
                sections: [
                  for (var i = 0; i < slices.length; i++)
                    PieChartSectionData(
                      value: slices[i].amountRial.toDouble(),
                      color: chartSeriesColor(i),
                      radius: 36,
                      showTitle: false,
                    ),
                ],
              ),
            ),
          ),
```
new:
```dart
          _chartSemantics(
            AppStrings.reportsCategoryChartSemanticsLabel,
            SizedBox(
              height: 180,
              width: double.infinity,
              child: PieChart(
                PieChartData(
                  sectionsSpace: 2,
                  centerSpaceRadius: 40,
                  borderData: FlBorderData(show: false),
                  pieTouchData: PieTouchData(enabled: false),
                  sections: [
                    for (var i = 0; i < slices.length; i++)
                      PieChartSectionData(
                        value: slices[i].amountRial.toDouble(),
                        color: chartSeriesColor(i),
                        radius: 36,
                        showTitle: false,
                      ),
                  ],
                ),
              ),
            ),
          ),
```

- [ ] **Step 5: Run to verify they pass**

Run: `flutter test test/features/reports/presentation/reports_screen_test.dart`
Expected: PASS, including every pre-existing test. If a pre-existing test now fails because it expected all month/day labels on a >6/7-bucket chart, update only that assertion to the thinned labels (the product decision is the cap); do not loosen anything else.

- [ ] **Step 6: Analyze, Persian-literal check, commit**

Run: `flutter analyze lib/features/reports lib/app test/features/reports`
Expected: `No issues found!`

Run the Grep tool with pattern `'[^']*[\x{0600}-\x{06FF}][^']*'` over `lib/features/*/presentation/` (glob `lib/features/*/presentation/**`).
Expected: no matches.

```bash
git add lib/app/app_strings.dart lib/features/reports/presentation/reports_screen.dart test/features/reports/presentation/reports_screen_test.dart
git commit -m "fix(reports): shared mortality axis, thinned X labels, centred single bucket and chart semantics on screen

Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>"
```

---

### Task 3: «سایر» label collision fix + pie boundary and list-dot colour coverage

The synthetic fold-everything slice and a farmer's own category named «سایر» currently render identically in the screen legend and the PDF pie legend. Both use `AppStrings.reportsOtherCategoryLabel`, so renaming that one constant fixes both surfaces.

**Files:**
- Modify: `lib/app/app_strings.dart:176`
- Test: `test/features/reports/presentation/reports_screen_test.dart`
- Test: `test/features/reports/domain/report_chart_data_test.dart`

- [ ] **Step 1: Write the failing tests**

(a) In `test/features/reports/domain/report_chart_data_test.dart`, inside the existing `group` that covers `capCategoriesForChart` (find it via the tests whose `otherLabel: 'سایر'`), add a new test; add the imports `import 'package:poultryfarm/app/app_strings.dart';` and `import 'package:poultryfarm/features/finance/domain/finance_category_suggestions.dart';` at the top if absent:

```dart
    test('the synthetic "other" label never equals a real category name', () {
      // A farmer category literally called «سایر» must stay distinguishable
      // from the folded slice, on screen and in the PDF legend alike.
      final categories = [
        for (var i = 0; i < 6; i++)
          CategoryAmount(category: 'دسته $i', amountRial: 1000 - i),
        const CategoryAmount(category: 'سایر', amountRial: 10),
        const CategoryAmount(category: 'کارگر', amountRial: 5),
      ];
      final result = capCategoriesForChart(
        categories: categories,
        otherLabel: AppStrings.reportsOtherCategoryLabel,
      );
      final names = result.map((c) => c.category).toList();
      expect(names.toSet().length, names.length);

      // Nor may it equal anything the app suggests as a category.
      final suggested = {
        ...expenseCategoryGroups.values.expand((group) => group),
        ...incomeCategorySuggestions,
        'سایر',
      };
      expect(suggested, isNot(contains(AppStrings.reportsOtherCategoryLabel)));
    });
```
(`expenseCategoryGroups` is a `Map<String, List<String>>` in `finance_category_suggestions.dart`; its keys are group titles, so `.values.expand` collects the suggested names.)

(b) In `test/features/reports/presentation/reports_screen_test.dart`, add this helper above `_expectCaptionedChart` (top-level, near the other helpers) — it needs `import 'package:flutter/material.dart'` which is already imported:

```dart
/// The colours of the circular legend dots inside the expense-category
/// [ChartBlock], in tree order (list rows first, then the shared "other" row).
List<Color> _categoryDotColors(WidgetTester tester) {
  final block = find.ancestor(
    of: find.text(AppStrings.reportsCategoryChartTitle),
    matching: find.byType(ChartBlock),
  );
  final dots = find.descendant(
    of: block,
    matching: find.byWidgetPredicate(
      (widget) =>
          widget is Container &&
          widget.decoration is BoxDecoration &&
          (widget.decoration as BoxDecoration).shape == BoxShape.circle,
    ),
  );
  return [
    for (final dot in tester.widgetList<Container>(dots))
      (dot.decoration as BoxDecoration).color!,
  ];
}
```

Then append these tests inside `main()` right after the existing `'with more than 6 categories the pie folds the tail ...'` test:

```dart
  testWidgets('exactly 6 categories fill six individual slices with nothing '
      'folded and no "other" legend row', (tester) async {
    final state = ReportState(
      flock: _activeFlock(),
      totalMortality: 1,
      financeSummary: const FinanceSummary(
        totalExpenses: MoneyRial(2100),
        totalIncome: MoneyRial(0),
      ),
    );
    const names = ['دان', 'دارو', 'واکسن', 'برق', 'آب', 'سوخت'];
    const amounts = [600, 500, 400, 300, 200, 100];

    _widenViewportForFinanceSection(tester);
    await _pumpReports(
      tester,
      _controller(
        state,
        financeEntries: [
          for (var i = 0; i < names.length; i++)
            _financeEntry(id: 'e$i', category: names[i], amount: amounts[i]),
        ],
      ),
    );

    final sections = tester
        .widget<PieChart>(find.byType(PieChart))
        .data
        .sections;
    expect(sections.map((s) => s.value).toList(), [600, 500, 400, 300, 200, 100]);
    expect(sections.last.color, AppColors.chartSeries6);
    expect(find.text(AppStrings.reportsOtherCategoryLabel), findsNothing);
    // One dot per list row, each its slice's colour; no extra "other" dot.
    expect(_categoryDotColors(tester), chartSeriesPalette);
  });

  testWidgets('7 categories fold only the 6th and 7th into the last slice', (
    tester,
  ) async {
    final state = ReportState(
      flock: _activeFlock(),
      totalMortality: 1,
      financeSummary: const FinanceSummary(
        totalExpenses: MoneyRial(2300),
        totalIncome: MoneyRial(0),
      ),
    );
    const names = ['دان', 'دارو', 'واکسن', 'برق', 'آب', 'سوخت', 'کارگر'];
    const amounts = [700, 500, 400, 300, 200, 150, 50];

    _widenViewportForFinanceSection(tester);
    await _pumpReports(
      tester,
      _controller(
        state,
        financeEntries: [
          for (var i = 0; i < names.length; i++)
            _financeEntry(id: 'e$i', category: names[i], amount: amounts[i]),
        ],
      ),
    );

    final sections = tester
        .widget<PieChart>(find.byType(PieChart))
        .data
        .sections;
    expect(sections.length, 6);
    expect(sections.last.value, 200);
    expect(sections.last.color, AppColors.chartSeries6);
    expect(find.text(AppStrings.reportsOtherCategoryLabel), findsOneWidget);
  });

  testWidgets('list dots follow the slice colours, sharing the last colour '
      'past the palette, plus one "other" dot', (tester) async {
    final state = ReportState(
      flock: _activeFlock(),
      totalMortality: 1,
      financeSummary: const FinanceSummary(
        totalExpenses: MoneyRial(3600),
        totalIncome: MoneyRial(0),
      ),
    );
    const names = ['دان', 'دارو', 'واکسن', 'برق', 'آب', 'سوخت', 'کارگر', 'حمل'];
    const amounts = [800, 700, 600, 500, 400, 300, 200, 100];

    _widenViewportForFinanceSection(tester);
    await _pumpReports(
      tester,
      _controller(
        state,
        financeEntries: [
          for (var i = 0; i < names.length; i++)
            _financeEntry(id: 'e$i', category: names[i], amount: amounts[i]),
        ],
      ),
    );

    expect(_categoryDotColors(tester), [
      AppColors.chartSeries1,
      AppColors.chartSeries2,
      AppColors.chartSeries3,
      AppColors.chartSeries4,
      AppColors.chartSeries5,
      AppColors.chartSeries6, // 6th category
      AppColors.chartSeries6, // 7th (folded)
      AppColors.chartSeries6, // 8th (folded)
      AppColors.chartSeries6, // the "other" legend row
    ]);
  });

  testWidgets('a farmer category named «سایر» stays distinct from the folded '
      '"other" legend row', (tester) async {
    final state = ReportState(
      flock: _activeFlock(),
      totalMortality: 1,
      financeSummary: const FinanceSummary(
        totalExpenses: MoneyRial(3600),
        totalIncome: MoneyRial(0),
      ),
    );
    const names = ['سایر', 'دارو', 'واکسن', 'برق', 'آب', 'سوخت', 'کارگر', 'حمل'];
    const amounts = [800, 700, 600, 500, 400, 300, 200, 100];

    _widenViewportForFinanceSection(tester);
    await _pumpReports(
      tester,
      _controller(
        state,
        financeEntries: [
          for (var i = 0; i < names.length; i++)
            _financeEntry(id: 'e$i', category: names[i], amount: amounts[i]),
        ],
      ),
    );

    // One row for the farmer's own category, one for the synthetic fold.
    expect(find.text('سایر'), findsOneWidget);
    expect(find.text(AppStrings.reportsOtherCategoryLabel), findsOneWidget);
    expect(AppStrings.reportsOtherCategoryLabel, isNot('سایر'));
  });
```

If `chartSeriesPalette` is not imported in the screen test file, add `import 'package:poultryfarm/app/design/chart_palette.dart';`.

- [ ] **Step 2: Run to verify the right tests fail**

Run: `flutter test test/features/reports/domain/report_chart_data_test.dart test/features/reports/presentation/reports_screen_test.dart`
Expected: the collision tests (data test and the «سایر» screen test) FAIL because the label is still 'سایر'; the 6-category boundary, 7-category and dot-colour tests PASS (they pin existing behaviour that was untested).

- [ ] **Step 3: Rename the synthetic label**

In `lib/app/app_strings.dart` change:

```dart
  static const reportsOtherCategoryLabel = 'سایر';
```
to (zero-width non-joiner written as an escape so it is visible in review):

```dart
  static const reportsOtherCategoryLabel = 'سایر دسته\u200cها';
```

- [ ] **Step 4: Run to verify everything passes**

Run: `flutter test test/features/reports`
Expected: PASS (all reports tests, domain + application + presentation).

- [ ] **Step 5: Analyze, Persian-literal check, commit**

Run: `flutter analyze lib/app lib/features/reports test/features/reports` → `No issues found!`
Grep tool, pattern `'[^']*[\x{0600}-\x{06FF}][^']*'` over `lib/features/*/presentation/` → no matches.

```bash
git add lib/app/app_strings.dart test/features/reports/presentation/reports_screen_test.dart test/features/reports/domain/report_chart_data_test.dart
git commit -m "fix(reports): keep the folded pie slice label distinct from a category named سایر; cover 6-category boundary and legend dot colours

Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>"
```

---

### Task 4: PDF chart polish — shared helpers, tiny-maximum ticks, thinned labels, single bucket, compact pie legend, table widths, RTL test page

**Files:**
- Modify: `lib/features/reports/application/report_pdf_charts.dart`
- Modify: `lib/features/reports/application/report_pdf_service.dart` (category table only)
- Test: `test/features/reports/application/report_pdf_charts_test.dart`

- [ ] **Step 1: Make the test harness render like the real document, and add the failing/edge tests**

In `test/features/reports/application/report_pdf_charts_test.dart`:

(a) Replace the `render` helper with an RTL `MultiPage` (the service builds `pw.MultiPage(textDirection: pw.TextDirection.rtl, ...)`, and a plain LTR `pw.Page` hid RTL layout problems):

```dart
  /// Lays [block] out the way `buildReportPdf` does — inside an RTL
  /// `MultiPage` — and serialises it; building the document is what actually
  /// runs the chart layout/paint code.
  Future<Uint8List> render(pw.Widget block) async {
    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        textDirection: pw.TextDirection.rtl,
        build: (context) => [block],
      ),
    );
    return doc.save();
  }
```

(b) Add a helper next to `state(...)` for 60 monthly buckets:

```dart
  // Five years of month buckets (2021-01 .. 2025-12) for a custom range.
  final sixtyMonthRange = ReportRange(
    start: DateTime.utc(2021, 1, 1),
    end: DateTime.utc(2026, 1, 1),
  );
```

(c) Inside `group('buildFinanceTrendPdfBlock', ...)` add:

```dart
    test('renders with a tiny maximum (1 rial) in rial and toman units', () async {
      final f = await fonts();
      final report = state(
        entries: [
          entry('a', 'خوراک', 1, FinanceDirection.income,
              DateTime.utc(2026, 1, 3)),
        ],
      );
      for (final unit in CurrencyUnit.values) {
        expectValidPdf(
          await render(
            buildFinanceTrendPdfBlock(
              report: report,
              currencyUnit: unit,
              regularFont: f.regular,
              boldFont: f.bold,
            ),
          ),
        );
      }
    });

    test('renders 60 month buckets (custom range) without throwing', () async {
      final f = await fonts();
      final report = state(
        period: ReportPeriod.custom,
        range: sixtyMonthRange,
        entries: [
          for (var i = 0; i < 60; i++)
            entry('i$i', 'خوراک', 1000000 * (i + 1), FinanceDirection.income,
                DateTime.utc(2021 + i ~/ 12, 1 + i % 12, 5)),
          for (var i = 0; i < 60; i++)
            entry('x$i', 'دارو', 700000 * (i + 1), FinanceDirection.expense,
                DateTime.utc(2021 + i ~/ 12, 1 + i % 12, 9)),
        ],
      );
      expectValidPdf(
        await render(
          buildFinanceTrendPdfBlock(
            report: report,
            currencyUnit: CurrencyUnit.toman,
            regularFont: f.regular,
            boldFont: f.bold,
          ),
        ),
      );
    });

    test('renders billion-toman amounts without throwing', () async {
      final f = await fonts();
      final report = state(
        entries: [
          entry('a', 'فروش', 100000000000, FinanceDirection.income,
              DateTime.utc(2026, 1, 3)),
          entry('b', 'دان', 80000000000, FinanceDirection.expense,
              DateTime.utc(2026, 1, 4)),
        ],
      );
      expectValidPdf(
        await render(
          buildFinanceTrendPdfBlock(
            report: report,
            currencyUnit: CurrencyUnit.toman,
            regularFont: f.regular,
            boldFont: f.bold,
          ),
        ),
      );
    });
```

(d) Inside `group('buildMortalityTrendPdfBlock', ...)` add:

```dart
    test('renders max counts 1, 2, 3, 7, 9 (each Y-axis shape) without throwing',
        () async {
      final f = await fonts();
      for (final max in [1, 2, 3, 7, 9]) {
        final report = state(logs: [log(DateTime.utc(2026, 1, 3), max)]);
        expectValidPdf(
          await render(
            buildMortalityTrendPdfBlock(
              report: report,
              regularFont: f.regular,
              boldFont: f.bold,
            ),
          ),
        );
      }
    });

    test('renders 60 month buckets (custom range) without throwing', () async {
      final f = await fonts();
      final report = state(
        period: ReportPeriod.custom,
        range: sixtyMonthRange,
        logs: [
          for (var i = 0; i < 60; i++)
            log(DateTime.utc(2021 + i ~/ 12, 1 + i % 12, 5), (i % 13) + 1),
        ],
      );
      expectValidPdf(
        await render(
          buildMortalityTrendPdfBlock(
            report: report,
            regularFont: f.regular,
            boldFont: f.bold,
          ),
        ),
      );
    });
```

(e) Inside `group('buildExpenseCategoryPdfBlock', ...)` add:

```dart
    test('renders 7+ categories with a 150-character name and billion-toman '
        'amounts, including a category named سایر', () async {
      final f = await fonts();
      final longName = List.filled(30, 'خوراک').join(' ').substring(0, 150);
      expect(longName.length, 150);
      final report = state(
        entries: [
          entry('long', longName, 90000000000, FinanceDirection.expense,
              DateTime.utc(2026, 1, 3)),
          entry('other', 'سایر', 80000000000, FinanceDirection.expense,
              DateTime.utc(2026, 1, 4)),
          for (var i = 0; i < 6; i++)
            entry('e$i', 'دسته بلند شماره $i', (6 - i) * 10000000000,
                FinanceDirection.expense, DateTime.utc(2026, 1, 5)),
        ],
      );
      expectValidPdf(
        await render(
          buildExpenseCategoryPdfBlock(
            report: report,
            currencyUnit: CurrencyUnit.toman,
            regularFont: f.regular,
            boldFont: f.bold,
          ),
        ),
      );
    });
```

- [ ] **Step 2: Run to see the baseline**

Run: `flutter test test/features/reports/application/report_pdf_charts_test.dart`
Expected: the harness change is itself exercised; existing tests should still pass. Some new cases may already pass (they are no-throw guards); any that THROW (e.g. the 1-rial finance chart with duplicate-label ticks, a layout overflow for the 150-character legend row) are the genuine failures this task fixes. Note which ones fail; if every new test passes, proceed anyway — the code changes below are visual fixes verified in Task 5.

- [ ] **Step 3: Switch the builders to the shared helpers**

In `lib/features/reports/application/report_pdf_charts.dart`:

(a) Add imports (alphabetical with the other relative imports):

```dart
import '../domain/report_chart_layout.dart';
```

(b) Add two constants below `pdfColorOf`:

```dart
/// Most X labels the PDF charts print before thinning. A page is wider than a
/// phone and the axis font is 7pt, so twelve month names fit; a long custom
/// range is thinned beyond that.
const _pdfMaxAxisLabels = 12;

/// Width of the pie legend block. Without a bound the legend rows span the
/// whole page and the amount ends up far from its category name.
const _pieLegendWidth = 240.0;
```

(c) Replace `_bucketAxis` and its doc comment with:

```dart
/// X axis shared by the two trend charts: one tick per bucket, labelled with
/// [chartBucketAxisLabel] (thinned past [_pdfMaxAxisLabels] buckets).
///
/// [pw.FixedAxis] divides by `last - first`, so a single bucket (daily
/// period) needs more than one tick. It is padded by one on each side
/// (`-1, 0, 1`) rather than only on the right, which also puts the lone
/// bar pair or point in the middle of the plot instead of against the left
/// edge. Padding ticks have an empty label.
pw.FixedAxis<int> _bucketAxis({
  required ChartBucketUnit unit,
  required List<DateTime> starts,
  required _PdfChartStyles styles,
}) => pw.FixedAxis<int>(
  starts.length <= 1
      ? const [-1, 0, 1]
      : [for (var i = 0; i < starts.length; i++) i],
  format: (value) => chartBucketAxisLabel(
    unit,
    starts,
    value.toInt(),
    maxLabels: _pdfMaxAxisLabels,
  ),
  textStyle: styles.axis,
  marginStart: 14,
  marginEnd: 14,
);
```

(d) In `buildFinanceTrendPdfBlock`, replace the block from `pw.Widget chart;` through the end of the `else { ... }` branch (up to and including the line `}` before `return _chartBlock(`) with:

```dart
  pw.Widget chart;
  if (maxValue == 0) {
    chart = _noData(styles, AppStrings.reportsChartsNoDataMessage);
  } else {
    // Twelve buckets keep the design width; a long custom range shrinks the
    // bars instead of overlapping them.
    final barWidth = chartBarRodWidth(
      buckets.length,
      maxWidth: 6,
      budget: 180,
    );
    String moneyLabel(int rial) => formatMoney(MoneyRial(rial), currencyUnit);
    // 0, midpoint, max — minus any midpoint that would print the same label
    // as a neighbour (tiny maxima, or single rials shown in toman).
    final yTicks = financeYTicks(maxRial: maxValue, format: moneyLabel);
    pw.BarDataSet series(
      int Function(FinanceTrendBucket) pick,
      Color color,
      double offset,
    ) => pw.BarDataSet(
      color: pdfColorOf(color),
      width: barWidth,
      offset: offset,
      data: [
        for (var i = 0; i < buckets.length; i++)
          pw.PointChartValue(i.toDouble(), pick(buckets[i]).toDouble()),
      ],
    );

    chart = pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.SizedBox(
          height: 160,
          child: pw.Chart(
            grid: pw.CartesianGrid(
              xAxis: _bucketAxis(
                unit: unit,
                starts: [for (final b in buckets) b.start],
                styles: styles,
              ),
              yAxis: pw.FixedAxis<int>(
                yTicks,
                format: (value) => moneyLabel(value.toInt()),
                textStyle: styles.axis,
                divisions: true,
                divisionsColor: pdfColorOf(AppColors.rule),
              ),
            ),
            datasets: [
              series((b) => b.incomeRial, AppColors.pine, -barWidth / 2 - 0.5),
              series((b) => b.expenseRial, AppColors.rust, barWidth / 2 + 0.5),
            ],
          ),
        ),
        pw.SizedBox(height: 6),
        pw.Row(
          mainAxisSize: pw.MainAxisSize.min,
          children: [
            _legendDot(pdfColorOf(AppColors.pine)),
            pw.SizedBox(width: 4),
            pw.Text(AppStrings.reportsIncomeLegendLabel, style: styles.legend),
            pw.SizedBox(width: 12),
            _legendDot(pdfColorOf(AppColors.rust)),
            pw.SizedBox(width: 4),
            pw.Text(AppStrings.reportsExpenseLegendLabel, style: styles.legend),
          ],
        ),
      ],
    );
  }
```

(e) In `buildMortalityTrendPdfBlock`, replace

```dart
    final headroom = (maxCount * 1.2).ceil();
    final interval = math.max(1, (headroom / 4).ceil());
    final tickCount = (headroom / interval).ceil();
    final yTicks = [for (var i = 0; i <= tickCount; i++) i * interval];
    final rust = pdfColorOf(AppColors.rust);
```
with

```dart
    // The same ticks the screen draws (see `mortalityYAxis`).
    final yTicks = mortalityYAxis(maxCount).ticks;
    final rust = pdfColorOf(AppColors.rust);
```
and update that function's doc comment sentence "ticks at a ceil'd quarter of the headroom-padded maximum" to "ticks from `mortalityYAxis`, shared with the screen".

(f) In `buildExpenseCategoryPdfBlock`, replace the legend loop (`for (final item in visible) pw.Padding(...)`, the last child of the `pw.Column`) with a fixed-width, centred legend whose long names wrap and are capped at two lines:

```dart
          pw.Center(
            child: pw.SizedBox(
              width: _pieLegendWidth,
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  for (final item in visible)
                    pw.Padding(
                      padding: const pw.EdgeInsets.only(bottom: 3),
                      child: pw.Row(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          _legendDot(pdfColorOf(chartSeriesColor(item.index))),
                          pw.SizedBox(width: 6),
                          pw.Expanded(
                            child: pw.Text(
                              item.slice.category,
                              style: styles.legend,
                              maxLines: 2,
                              overflow: pw.TextOverflow.clip,
                            ),
                          ),
                          pw.SizedBox(width: 8),
                          pw.Text(
                            formatMoney(
                              MoneyRial(item.slice.amountRial),
                              currencyUnit,
                            ),
                            style: styles.legend,
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
```
(Keep the preceding `pw.Center(child: pw.SizedBox(width: 130, height: 130, child: pw.Chart(...)))` and `pw.SizedBox(height: 8)` as they are. The `dart:math` import is still used by the finance chart's `math.max` fold; remove it only if the analyzer reports it unused.) Also add a line to the function's doc comment: "The legend is a fixed-width block under the pie so the amount sits next to its name."

(g) In `lib/features/reports/application/report_pdf_service.dart`, give the category table a flexible name column so a very long category name wraps instead of widening the table past the page. In the `pw.TableHelper.fromTextArray(` call add (next to `tableDirection`):

```dart
            columnWidths: {
              0: const pw.FlexColumnWidth(),
              1: const pw.IntrinsicColumnWidth(),
            },
```

- [ ] **Step 4: Run to verify**

Run: `flutter test test/features/reports/application`
Expected: PASS (charts, service, labels, controller tests).
If `pw.TextOverflow`/`maxLines` are rejected by the analyzer for `pdf` 3.12.0, keep `maxLines: 2` only if it is accepted, otherwise drop both and rely on the `Expanded` wrap (the 240pt legend bound is what fixes the aesthetic issue; the 2-line cap is a safeguard).

- [ ] **Step 5: Analyze and commit**

Run: `flutter analyze lib/features/reports test/features/reports` → `No issues found!`

```bash
git add lib/features/reports/application/report_pdf_charts.dart lib/features/reports/application/report_pdf_service.dart test/features/reports/application/report_pdf_charts_test.dart
git commit -m "fix(reports): pdf charts share axis helpers, avoid duplicate Y labels, centre single bucket, compact pie legend

Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>"
```

---

### Task 5: full-document PDF stress test + real rendered PDF visual inspection

**Files:**
- Modify: `test/features/reports/application/report_pdf_service_test.dart`
- Create (temporary, NEVER committed, deleted in Step 6): `test/features/reports/application/report_pdf_visual_dump_test.dart`

- [ ] **Step 1: Add the full-document stress test**

In `test/features/reports/application/report_pdf_service_test.dart`, add inside `main()` after the `'builds a valid PDF when expenses span more categories than the pie palette'` test (reuses the file's `flock`, `expectValidPdf`, and imports; mirrors that test's `ReportState` construction):

```dart
  test('builds a valid PDF for ~60 month buckets and a 150-character category name', () async {
    final longName = List.filled(30, 'خوراک').join(' ').substring(0, 150);
    expect(longName.length, 150);
    final stressRange = ReportRange(
      start: DateTime.utc(2021, 1, 1),
      end: DateTime.utc(2026, 1, 1),
    );
    final report = ReportState(
      period: ReportPeriod.custom,
      range: stressRange,
      flock: flock,
      metrics: calculateFlockMetrics(
        initialBirds: flock.initialBirds,
        mortalityCounts: const [],
        totalFeedKg: 0,
        liveWeightGainKg: null,
      ),
      financeSummary: const FinanceSummary(
        totalExpenses: MoneyRial(100000000000),
        totalIncome: MoneyRial(100000000000),
      ),
      financeEntries: [
        for (var i = 0; i < 60; i++)
          FinancialEntry(
            id: 'inc$i',
            flockId: flock.id,
            category: 'فروش',
            amount: MoneyRial(1000000000 * (i + 1)),
            direction: FinanceDirection.income,
            entryDate: DateTime.utc(2021 + i ~/ 12, 1 + i % 12, 5),
            paymentMethod: PaymentMethod.cash,
          ),
        for (var i = 0; i < 60; i++)
          FinancialEntry(
            id: 'exp$i',
            flockId: flock.id,
            category: i % 9 == 0 ? longName : 'دسته ${i % 9}',
            amount: MoneyRial(700000000 * (i + 1)),
            direction: FinanceDirection.expense,
            entryDate: DateTime.utc(2021 + i ~/ 12, 1 + i % 12, 9),
            paymentMethod: PaymentMethod.cash,
          ),
      ],
      dailyLogs: [
        for (var i = 0; i < 60; i++)
          DailyLog(
            flockId: flock.id,
            date: DateTime.utc(2021 + i ~/ 12, 1 + i % 12, 5),
            mortalityCount: (i % 13) + 1,
            feedKg: 10,
            waterLiters: 20,
          ),
      ],
    );

    final bytes = await buildReportPdf(
      report: report,
      currencyUnit: CurrencyUnit.toman,
      cycleCostInputs: const CycleCostInputs(closeout: null, totalExpensesRial: 0),
    );

    expectValidPdf(bytes);
  });
```

Run: `flutter test test/features/reports/application/report_pdf_service_test.dart`
Expected: PASS. If it throws (a layout "widget won't fit on a page" or an overflow in the category table), fix the cause in `report_pdf_charts.dart`/`report_pdf_service.dart` (typically: bound the offending widget's width/height or lower `maxLines`), re-run, and note the fix in the commit message.

- [ ] **Step 2: Create the temporary PDF dump test**

Create `test/features/reports/application/report_pdf_visual_dump_test.dart` (this file is a scratch tool; do not stage or commit it):

```dart
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/features/daily_logs/domain/daily_log_models.dart';
import 'package:poultryfarm/features/finance/domain/finance_models.dart';
import 'package:poultryfarm/features/flocks/domain/flock_calculations.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';
import 'package:poultryfarm/features/reports/application/report_pdf_service.dart';
import 'package:poultryfarm/features/reports/domain/report_models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final flock = Flock(
    id: const FlockId('flock-1'),
    name: 'گله نمونه',
    initialBirds: 5000,
    arrivalDate: DateTime.utc(2025, 1, 1),
    status: FlockStatus.active,
  );
  final longName = List.filled(30, 'خوراک').join(' ').substring(0, 150);
  final persianNames = [
    'خرید خوراک و نهاده‌های دامی ویژه دوره پرورش گوشتی',
    'دارو و واکسن‌های دوره',
    'برق و سوخت جوجه‌ریزی',
    'دستمزد کارگران فصلی',
    'حمل و نقل',
    'تعمیرات سالن',
    'سایر',
    longName,
  ];

  ReportState build(ReportPeriod period, ReportRange range, List<DateTime> days) {
    return ReportState(
      period: period,
      range: range,
      flock: flock,
      metrics: calculateFlockMetrics(
        initialBirds: flock.initialBirds,
        mortalityCounts: const [],
        totalFeedKg: 0,
        liveWeightGainKg: null,
      ),
      financeSummary: const FinanceSummary(
        totalExpenses: MoneyRial(900000000000),
        totalIncome: MoneyRial(1200000000000),
      ),
      financeEntries: [
        for (var i = 0; i < days.length; i++)
          FinancialEntry(
            id: 'inc$i',
            flockId: flock.id,
            category: 'فروش مرغ',
            amount: MoneyRial(80000000000 * (1 + i % 5)),
            direction: FinanceDirection.income,
            entryDate: days[i],
            paymentMethod: PaymentMethod.cash,
          ),
        for (var i = 0; i < persianNames.length; i++)
          FinancialEntry(
            id: 'exp$i',
            flockId: flock.id,
            category: persianNames[i],
            // up to 100 billion toman = 1e12 rial
            amount: MoneyRial((persianNames.length - i) * 125000000000),
            direction: FinanceDirection.expense,
            entryDate: days[i % days.length],
            paymentMethod: PaymentMethod.cash,
          ),
      ],
      dailyLogs: [
        for (var i = 0; i < days.length; i++)
          DailyLog(
            flockId: flock.id,
            date: days[i],
            mortalityCount: 3 + (i * 7) % 29,
            feedKg: 10,
            waterLiters: 20,
          ),
      ],
    );
  }

  test('dump sample PDFs', () async {
    final out = Directory('build/pdf_visual_check')..createSync(recursive: true);
    final scenarios = <String, ReportState>{
      'monthly': build(
        ReportPeriod.monthly,
        ReportRange(start: DateTime.utc(2026, 1, 1), end: DateTime.utc(2026, 2, 1)),
        [for (var d = 0; d < 28; d += 5) DateTime.utc(2026, 1, 1 + d)],
      ),
      'yearly': build(
        ReportPeriod.yearly,
        ReportRange(start: DateTime.utc(2026, 1, 1), end: DateTime.utc(2027, 1, 1)),
        [for (var m = 0; m < 12; m++) DateTime.utc(2026, 1 + m, 7)],
      ),
      'custom60': build(
        ReportPeriod.custom,
        ReportRange(start: DateTime.utc(2021, 1, 1), end: DateTime.utc(2026, 1, 1)),
        [for (var m = 0; m < 60; m++) DateTime.utc(2021 + m ~/ 12, 1 + m % 12, 7)],
      ),
    };
    for (final entry in scenarios.entries) {
      final bytes = await buildReportPdf(
        report: entry.value,
        currencyUnit: CurrencyUnit.toman,
        cycleCostInputs: const CycleCostInputs(closeout: null, totalExpensesRial: 0),
      );
      File('${out.path}/${entry.key}.pdf').writeAsBytesSync(bytes);
    }
  });
}
```

If the analyzer complains about a missing import (for example `FinanceSummary` or `DailyLog` living in a file not listed), add the import the existing `report_pdf_service_test.dart` uses for the same symbol.

- [ ] **Step 3: Generate and rasterise the PDFs**

Run: `flutter test test/features/reports/application/report_pdf_visual_dump_test.dart`
Expected: PASS, and `build/pdf_visual_check/monthly.pdf`, `yearly.pdf`, `custom60.pdf` exist (`build/` is gitignored).

Run for each of the three files (from the repo root):

```bash
pdftoppm -r 80 -png build/pdf_visual_check/monthly.pdf build/pdf_visual_check/monthly
pdftoppm -r 80 -png build/pdf_visual_check/yearly.pdf build/pdf_visual_check/yearly
pdftoppm -r 80 -png build/pdf_visual_check/custom60.pdf build/pdf_visual_check/custom60
```
Expected: `monthly-1.png`, `monthly-2.png`, ... per page. If `pdftoppm` is not on PATH, it is installed with MiKTeX at `C:\Users\Mobina\AppData\Local\Programs\MiKTeX\miktex\bin\x64\pdftoppm`.

- [ ] **Step 4: Inspect every page**

Open each PNG with the Read tool (images render visually) and check against this list. For each defect, fix it in `report_pdf_charts.dart` (or `report_pdf_service.dart` for the table), re-run Steps 3-4 for the affected scenario, and keep the fix small.

1. Pie legend: colour dot, name and amount sit together in a compact centred block (not spread to opposite page edges); the 150-character name wraps to at most two lines and does not overlap the amount; the «سایر» farmer category and the «سایر دسته‌ها» fold row are distinguishable.
2. Finance chart Y axis: labels `0`, mid and max read as distinct, fully visible billion-toman amounts (not clipped at the left edge, not overlapping the bars); the bars end at the top gridline.
3. X axes (yearly: 12 month labels all fit; custom60: at most about 12 labels, none overlapping; monthly: week labels): no overlapping or clipped labels; bars in custom60 are thin but distinct.
4. Mortality chart: Y ticks are whole numbers ending on the top gridline; the line and dots are red-brown (rust) and the chart is not cropped.
5. Full category table: the 150-character name wraps inside the first column and the amount column stays on the page.
6. Persian text is shaped and right-to-left throughout; no `□` tofu boxes; each chart block sits whole on a page (no title stranded from its chart).

If an amount label such as `۱۰۰,۰۰۰,۰۰۰,۰۰۰ تومان` is wider than the space the chart reserves for the Y axis and overlaps the plot, fix by giving the Y axis text a smaller font via `_PdfChartStyles.axis` is NOT allowed to vary per chart; instead set `marginStart` on the Y `pw.FixedAxis` to a value that clears the longest label (start with 60), and re-render.

- [ ] **Step 5: Re-run the PDF tests after any fix**

Run: `flutter test test/features/reports/application`
Expected: PASS.

- [ ] **Step 6: Delete the scratch tool and commit**

```bash
rm test/features/reports/application/report_pdf_visual_dump_test.dart
git status --short
```
Expected: only `test/features/reports/application/report_pdf_service_test.dart` (and any `lib/` fix from Step 4) are modified; `build/` and the dump test are not listed.

```bash
git add test/features/reports/application/report_pdf_service_test.dart lib/features/reports
git commit -m "test(reports): stress the pdf export with 60 month buckets and a 150-character category

Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>"
```
(If Step 4 changed nothing in `lib/`, the `git add lib/features/reports` is a no-op. Mention in the commit body what Step 4 found and fixed, if anything.)

---

### Task 6: final gate — analyze, full suite, Persian-literal check

**Files:** none (verification only; fix and commit only if something fails).

- [ ] **Step 1: Static analysis**

Run: `flutter analyze`
Expected: `No issues found!` across the whole project. Fix anything reported (including unused-import fallout from Task 4's `dart:math`) and re-run.

- [ ] **Step 2: Full test suite**

Run: `flutter test`
Expected: all tests pass, including `test/integration_full_v1_flow_test.dart`, `test/app/design/*` and the whole `test/features/reports/` tree. The suite is long; do not interrupt it. If a run hangs for ~10 minutes, that is the `KNOWN_ISSUES.md` Drift/`testWidgets` toolchain hang, not this phase — confirm no new test combined a real Drift repository with `testWidgets`, then re-run.

- [ ] **Step 3: Persian-literal check**

Use the Grep tool with pattern `'[^']*[\x{0600}-\x{06FF}][^']*'` over path `lib/features/*/presentation/` (glob `lib/features/*/presentation/**/*.dart`).
Expected: no matches. Any match is a Persian literal that must move to `AppStrings`.

- [ ] **Step 4: Working-tree sanity**

Run: `git status --short` and `git log --oneline 5ed4e41..HEAD`
Expected: clean tree (no `report_pdf_visual_dump_test.dart`, nothing under `build/` tracked); one commit per Tasks 1-5. If Steps 1-3 required fixes, commit them:

```bash
git add -A lib test
git commit -m "chore(reports): final analyze and test fixes for chart polish

Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>"
```

---

## Out of scope / deferred

- **`AppColors.chartSeries1` (terracotta) vs `AppColors.rust`.** Measured (CIE76): ΔE 20 — the same as the palette's tightest existing pair (ochre/olive, 19). Every candidate replacement that also holds 4.5:1 contrast on `paper` lands closer to another series or to `pine`/`rust` itself, so a swap trades one near-collision for another. Slices are also identified by dot + name, so colour is never the only carrier. Revisit only as part of a deliberate palette redesign with the design spec's owner.
- A single bucket cannot be drawn as a line; the fix here is centring the point. Value labels on points, a bigger dot, or switching a one-bucket chart to a bar are new design, not polish.
- Everything needing a physical device: real TalkBack/VoiceOver reading of the new chart Semantics labels, opening/sharing the exported PDF in system viewers and print preview, notification and alarm behaviours (see `docs/release-checklist.md`).
- Semantics for the PDF (tagged PDF / accessibility metadata) — the `pdf` package does not support it.
- Pixel or golden tests of charts or PDFs (fragile across font and toolchain versions); the visual check in Task 5 is a one-time manual inspection.
- Per-point value labels, tooltips or touch interaction on the screen charts; Jalali-accurate (rather than Gregorian-boundary) month buckets — an existing documented simplification in `buildFinanceTrend`.
- Paging or truncating the full category table for thousands of categories (the table already flows across pages via `MultiPage`).
