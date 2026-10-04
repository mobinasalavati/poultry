# Reports Chart Variety — Phase 4: PDF Export Chart Rendering Implementation Plan

> phased-delivery: stage=phase-plan phase=4 roadmap=docs/superpowers/plans/2026-09-23-reports-chart-variety-roadmap.md planning_baseline=c1298cf7b6c95a5f0818d6f577f8c71cab7d792d status=complete

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make `buildReportPdf` render all three report charts — income/expense trend (grouped bars), mortality trend (line), and expense-by-category (doughnut pie with a named legend) — as native `pdf`-package vector graphics, each with the same title and plain-language caption the screen shows via `ChartBlock`, using the same shared chart data as the screen.

**Architecture:** The data layer is already shared (`buildFinanceTrend`, `buildMortalityTrend`, `buildExpenseByCategory`, `capCategoriesForChart` in `report_chart_data.dart`; `ReportState.dailyLogs`). This phase adds (1) a Flutter-agnostic shared palette + bucket-label helper that both the screen and the PDF consume (so slice colours and axis labels cannot drift apart), (2) a new `report_pdf_charts.dart` in `application/` containing three `pw.Widget` builders on top of `pw.Chart`/`pw.BarDataSet`/`pw.LineDataSet`/`pw.PieDataSet`, and (3) wiring those builders into `buildReportPdf` where the screen shows them (mortality chart under the flock-performance lines, trend + category charts in the finance section). The service stays headless: no widget-tree capture, same font loading (`rootBundle` Vazirmatn Regular/Bold → `pw.Font.ttf`), same `pw.TextDirection.rtl` `MultiPage`.

**Tech Stack:** Flutter/Dart, `pdf: 3.12.0` (`package:pdf/widgets.dart` as `pw`, `package:pdf/pdf.dart` for `PdfColor`), plain `flutter_test` `test()` cases (the PDF tests never touch a widget tree or a Drift `.watch()` stream, so the `KNOWN_ISSUES.md` hang does not apply — keep it that way: do NOT convert these to `testWidgets`, and do NOT add a real Drift repository to any widget test).

**Project rules that bind this phase:**
- Colours come only from `lib/app/design/tokens.dart` (`AppColors.*`); the PDF converts them via one helper (`pdfColorOf`) — never a raw hex in the PDF code. Font sizes in the PDF are plain numbers, exactly as the existing service already does (`fontSize: 18` / `14`); this is the one place outside `tokens.dart` where that is accepted because `pw.TextStyle` is not a Flutter `TextStyle`.
- Every Persian string is a named `AppStrings` constant. This phase needs **no new strings**: it reuses `reportsTrendChartTitle/Description`, `reportsMortalityTrendChartTitle/Description`, `reportsCategoryChartTitle/Description`, `reportsIncomeLegendLabel`, `reportsExpenseLegendLabel`, `reportsOtherCategoryLabel`, `reportsChartsNoDataMessage`, `reportsMortalityChartNoDataMessage`, `reportsChartWeekLabelPrefix`. The `grep -rnP "'[^']*[\x{0600}-\x{06FF}][^']*'" lib/features/*/presentation/` rule must still return no matches (and the new `application/` files must contain no Persian literals either).
- Layering: `domain/` stays free of Flutter/Drift imports (this phase does not edit `domain/`). The new helper files are in `application/` and `app/design/`.
- Persian text/RTL in the PDF: shaping works because the document theme uses Vazirmatn and `pw.MultiPage(textDirection: pw.TextDirection.rtl)` makes `Directionality` RTL for every descendant — `pw.Row`/`pw.Column` honour it (first child of a `Row` sits on the right; `CrossAxisAlignment.start` is the right edge). `pw.Chart` axes are absolute-positioned, so time still runs left→right, matching `fl_chart` on the screen (which does not mirror either).

**What earlier phases/Phase 3 left in place (verified against `git log a39ece35..HEAD --stat` plus the current files):**
- `lib/app/design/tokens.dart` — `AppColors.chartSeries1..6`, `pine`, `rust`, `ink`, `inkMuted`.
- `lib/features/reports/domain/report_chart_data.dart` — `bucketUnitFor`, `ChartBucketUnit`, `buildFinanceTrend`, `buildMortalityTrend`, `buildExpenseByCategory`, `CategoryAmount`, `capCategoriesForChart({categories, otherLabel, maxSlices = 6})`.
- `lib/features/reports/domain/report_models.dart` — `ReportState.dailyLogs`, `ReportState.financeEntries`, `ReportState.range` (non-null whenever `flock` is non-null).
- `lib/features/reports/presentation/reports_screen.dart` — the three `ChartBlock`-wrapped charts. It currently owns the file-private `_chartSeriesPalette`, `_sliceColor(int)` and `_bucketLabel(unit, start, index)` that the PDF needs too (Task 1 moves them to shared files). The mortality chart has its own empty-state string `AppStrings.reportsMortalityChartNoDataMessage`; the finance trend and category charts use `AppStrings.reportsChartsNoDataMessage`.
- `lib/features/reports/application/report_pdf_service.dart` — `buildReportPdf` still text + one category table only; it prints `reportsCategoryChartTitle` as a plain section heading and uses `reportsChartsNoDataMessage` when there are no categories.

**Decisions made in this plan (and why):**
1. **Shared palette lives in `lib/app/design/chart_palette.dart`** (new file next to `tokens.dart`; `tokens.dart` stays a pure token list). It exposes `chartSeriesPalette` and `chartSeriesColor(int index)` (indices past the palette clamp to the last colour — exactly the folded "other" slice). The screen is updated to use it (so there is one mapping, not two). The PDF converts with `pdfColorOf(Color)` in `report_pdf_charts.dart`.
2. **Shared bucket label** `chartBucketLabel` moves to `lib/features/reports/application/report_chart_labels.dart` (pure Dart, imports `AppStrings` + Jalali helpers; not in `domain/` because of the `AppStrings` dependency, which `report_chart_data.dart` deliberately avoids).
3. **PDF pie has a legend with name and exact amount per slice** (colour dot, category name, `formatMoney` amount), built as a `pw.Row` list — NOT via `PieDataSet.legend`/`PieLegendPosition`, whose labels would be drawn by the chart with no control over RTL. The existing full category table is kept below it unchanged in content (it is the PDF equivalent of the screen's uncapped bar list), only its separate heading text is dropped because the chart block now carries the title.
4. **Collision with a farmer category literally named «سایر»**: not fixed in this phase. The legend would then show two «سایر» rows (one with its own palette colour, one folded with the last colour); the colours disambiguate and no data is wrong. This is noted here and left to Phase 5 (verification and polish) if wanted; it affects the screen's colour-dot list identically.
5. **Zero-total / zero-value guards:** `PieGrid.layout` divides by the total (NaN when 0) and `FixedAxis` divides by `last - first` (so needs ≥ 2 distinct values), so the builders skip the pie when the total is 0, drop zero-amount slices, and pad single-bucket x axes to two ticks.

---

### Task 1: shared chart palette + bucket-label helper, screen switched to them

**Files:**
- Create: `lib/app/design/chart_palette.dart`
- Create: `lib/features/reports/application/report_chart_labels.dart`
- Create: `test/app/design/chart_palette_test.dart`
- Create: `test/features/reports/application/report_chart_labels_test.dart`
- Modify: `lib/features/reports/presentation/reports_screen.dart` (imports; delete `_chartSeriesPalette`, `_sliceColor`, `_bucketLabel`; update call sites)
- Test (regression): `test/features/reports/presentation/reports_screen_test.dart` (unchanged, must still pass)

- [ ] **Step 1: Write the failing palette test**

Create `test/app/design/chart_palette_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/design/chart_palette.dart';
import 'package:poultryfarm/app/design/tokens.dart';

void main() {
  group('chartSeriesPalette', () {
    test('is the six chartSeries tokens in order', () {
      expect(chartSeriesPalette, const [
        AppColors.chartSeries1,
        AppColors.chartSeries2,
        AppColors.chartSeries3,
        AppColors.chartSeries4,
        AppColors.chartSeries5,
        AppColors.chartSeries6,
      ]);
    });
  });

  group('chartSeriesColor', () {
    test('maps each in-range index to its palette entry', () {
      for (var i = 0; i < chartSeriesPalette.length; i++) {
        expect(chartSeriesColor(i), chartSeriesPalette[i]);
      }
    });

    test('clamps indices past the palette to the last colour', () {
      final last = chartSeriesPalette.last;
      expect(chartSeriesColor(chartSeriesPalette.length), last);
      expect(chartSeriesColor(99), last);
    });

    test('clamps negative indices to the first colour', () {
      expect(chartSeriesColor(-1), chartSeriesPalette.first);
    });
  });
}
```

- [ ] **Step 2: Write the failing bucket-label test**

Create `test/features/reports/application/report_chart_labels_test.dart`:

```dart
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
```

- [ ] **Step 3: Run both tests to verify they fail**

Run: `flutter test test/app/design/chart_palette_test.dart test/features/reports/application/report_chart_labels_test.dart`
Expected: FAIL to compile — `chart_palette.dart` / `report_chart_labels.dart` do not exist.

- [ ] **Step 4: Implement the palette**

Create `lib/app/design/chart_palette.dart`:

```dart
import 'package:flutter/material.dart' show Color;

import 'tokens.dart';

/// The categorical palette for chart series that carry no good/bad meaning
/// (the expense pie's per-category slices) — see the reports chart-variety
/// design spec's "Color tokens" section. Its length is also the pie's slice
/// cap (`capCategoriesForChart`'s `maxSlices`), so a slice never lacks a
/// colour.
///
/// Shared by the on-screen pie (`ReportsScreen`) and the PDF export
/// (`report_pdf_charts.dart`) so an index maps to the same colour in both.
const chartSeriesPalette = <Color>[
  AppColors.chartSeries1,
  AppColors.chartSeries2,
  AppColors.chartSeries3,
  AppColors.chartSeries4,
  AppColors.chartSeries5,
  AppColors.chartSeries6,
];

/// Colour for the [index]th category (descending by amount). Indices past the
/// palette share the last colour — exactly the categories that
/// `capCategoriesForChart` folds into its final "other" slice, which is
/// assigned that same last colour. A negative index clamps to the first.
Color chartSeriesColor(int index) {
  if (index < 0) return chartSeriesPalette.first;
  if (index >= chartSeriesPalette.length) return chartSeriesPalette.last;
  return chartSeriesPalette[index];
}
```

- [ ] **Step 5: Implement the bucket label helper**

Create `lib/features/reports/application/report_chart_labels.dart`:

```dart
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
```

- [ ] **Step 6: Run the new tests to verify they pass**

Run: `flutter test test/app/design/chart_palette_test.dart test/features/reports/application/report_chart_labels_test.dart`
Expected: PASS (7 tests).

- [ ] **Step 7: Switch `reports_screen.dart` to the shared helpers**

In `lib/features/reports/presentation/reports_screen.dart`:

1. Add imports (keep alphabetical-ish with the neighbours):
   - after `import '../../../app/design/chart_block.dart';` add `import '../../../app/design/chart_palette.dart';`
   - after `import '../application/report_controller.dart';` add `import '../application/report_chart_labels.dart';`
2. Replace the three `_bucketLabel(unit, buckets[index].start, index)` call sites (in `_financeTrendChart` ×1 and `_mortalityTrendChart` ×1 — search the file for `_bucketLabel(`) with `chartBucketLabel(unit, buckets[index].start, index)`.
3. Delete the whole `_bucketLabel` method (the doc-commented method that begins `/// A day/week ordinal or Jalali month name, depending on [unit]`).
4. In `_expenseCategoryChart` replace `_chartSeriesPalette.length` (appears 2×: the `maxSlices:` argument and the `_sliceColor(_chartSeriesPalette.length - 1)` legend dot) with `chartSeriesPalette.length`, and every `_sliceColor(` (3×: pie section colour, list-row dot, last-colour legend dot) with `chartSeriesColor(`.
5. Delete the file-level `const _chartSeriesPalette = <Color>[...]` and `Color _sliceColor(int index) => ...` declarations and their doc comments (at the bottom of the file, just above `_formatFcr`).

- [ ] **Step 8: Run analysis and the reports + design tests**

Run: `flutter analyze lib/app/design lib/features/reports test/app/design test/features/reports`
Expected: `No issues found!` (in particular no unused-import warnings for `persian_numerals.dart`/`jalali_date_service.dart` in the screen — both are still used by other code there; if the analyzer does flag one, remove that import).

Run: `flutter test test/features/reports test/app/design`
Expected: PASS (screen behaviour is unchanged; this is the regression check for the refactor).

- [ ] **Step 9: Commit**

```bash
git add lib/app/design/chart_palette.dart lib/features/reports/application/report_chart_labels.dart lib/features/reports/presentation/reports_screen.dart test/app/design/chart_palette_test.dart test/features/reports/application/report_chart_labels_test.dart
git commit -m "refactor(reports): share chart palette and bucket labels between screen and PDF"
```

---

### Task 2: PDF chart builders (finance trend bars, mortality line, expense pie + legend)

**Files:**
- Create: `lib/features/reports/application/report_pdf_charts.dart`
- Create: `test/features/reports/application/report_pdf_charts_test.dart`

Three public builders, all returning a `pw.Widget` laid out as a flat "chart block" (title, chart or empty message, caption — the PDF analogue of `ChartBlock`, no border/card). They take the same `ReportState` the screen takes and call the same domain functions.

- [ ] **Step 1: Write the failing test file**

Create `test/features/reports/application/report_pdf_charts_test.dart`:

```dart
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:poultryfarm/app/design/tokens.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/features/daily_logs/domain/daily_log_models.dart';
import 'package:poultryfarm/features/finance/domain/finance_models.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';
import 'package:poultryfarm/features/reports/application/report_pdf_charts.dart';
import 'package:poultryfarm/features/reports/domain/report_models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const flockId = FlockId('flock-1');
  final flock = Flock(
    id: flockId,
    name: 'گله نمونه',
    initialBirds: 1000,
    arrivalDate: DateTime.utc(2026, 1, 1),
    status: FlockStatus.active,
  );
  final monthRange = ReportRange(
    start: DateTime.utc(2026, 1, 1),
    end: DateTime.utc(2026, 2, 1),
  );

  FinancialEntry entry(
    String id,
    String category,
    int rial,
    FinanceDirection direction,
    DateTime date,
  ) => FinancialEntry(
    id: id,
    flockId: flockId,
    category: category,
    amount: MoneyRial(rial),
    direction: direction,
    entryDate: date,
    paymentMethod: PaymentMethod.cash,
  );

  DailyLog log(DateTime date, int mortality) => DailyLog(
    flockId: flockId,
    date: date,
    mortalityCount: mortality,
    feedKg: 10,
    waterLiters: 20,
  );

  ReportState state({
    ReportPeriod period = ReportPeriod.monthly,
    ReportRange? range,
    List<FinancialEntry> entries = const [],
    List<DailyLog> logs = const [],
  }) => ReportState(
    period: period,
    range: range ?? monthRange,
    flock: flock,
    financeEntries: entries,
    dailyLogs: logs,
  );

  /// Lays [block] out on a real PDF page and serialises it — building the
  /// document is what actually runs the chart layout/paint code.
  Future<Uint8List> render(pw.Widget block) async {
    final doc = pw.Document();
    doc.addPage(pw.Page(build: (context) => block));
    return doc.save();
  }

  Future<({pw.Font regular, pw.Font bold})> fonts() async => (
    regular: pw.Font.ttf(
      await rootBundle.load('assets/fonts/Vazirmatn-Regular.ttf'),
    ),
    bold: pw.Font.ttf(
      await rootBundle.load('assets/fonts/Vazirmatn-Bold.ttf'),
    ),
  );

  void expectValidPdf(Uint8List bytes) {
    expect(bytes, isNotEmpty);
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
  }

  test('pdfColorOf converts a Flutter Color to the same 8-bit channels', () {
    final pdfColor = pdfColorOf(AppColors.chartSeries1); // 0xFFB2532D
    expect(pdfColor.red, closeTo(0xB2 / 255, 1e-9));
    expect(pdfColor.green, closeTo(0x53 / 255, 1e-9));
    expect(pdfColor.blue, closeTo(0x2D / 255, 1e-9));
    expect(pdfColor.alpha, 1.0);
  });

  group('buildFinanceTrendPdfBlock', () {
    test('renders a grouped bar chart for income and expense data', () async {
      final f = await fonts();
      final report = state(
        entries: [
          entry('a', 'خوراک', 500000, FinanceDirection.expense,
              DateTime.utc(2026, 1, 3)),
          entry('b', 'فروش', 900000, FinanceDirection.income,
              DateTime.utc(2026, 1, 20)),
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

    test('renders a single-bucket (daily) chart without throwing', () async {
      final f = await fonts();
      final report = state(
        period: ReportPeriod.daily,
        range: ReportRange(
          start: DateTime.utc(2026, 1, 3),
          end: DateTime.utc(2026, 1, 4),
        ),
        entries: [
          entry('a', 'خوراک', 500000, FinanceDirection.expense,
              DateTime.utc(2026, 1, 3, 8)),
        ],
      );
      expectValidPdf(
        await render(
          buildFinanceTrendPdfBlock(
            report: report,
            currencyUnit: CurrencyUnit.rial,
            regularFont: f.regular,
            boldFont: f.bold,
          ),
        ),
      );
    });

    test('renders the empty-state block when no bucket has money', () async {
      final f = await fonts();
      expectValidPdf(
        await render(
          buildFinanceTrendPdfBlock(
            report: state(),
            currencyUnit: CurrencyUnit.toman,
            regularFont: f.regular,
            boldFont: f.bold,
          ),
        ),
      );
    });
  });

  group('buildMortalityTrendPdfBlock', () {
    test('renders a line chart for mortality data', () async {
      final f = await fonts();
      final report = state(
        logs: [log(DateTime.utc(2026, 1, 3), 4), log(DateTime.utc(2026, 1, 15), 9)],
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

    test('renders a single-bucket (daily) chart without throwing', () async {
      final f = await fonts();
      final report = state(
        period: ReportPeriod.daily,
        range: ReportRange(
          start: DateTime.utc(2026, 1, 3),
          end: DateTime.utc(2026, 1, 4),
        ),
        logs: [log(DateTime.utc(2026, 1, 3, 8), 2)],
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

    test('renders the mortality empty-state block when all counts are zero', () async {
      final f = await fonts();
      final report = state(logs: [log(DateTime.utc(2026, 1, 3), 0)]);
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
  });

  group('buildExpenseCategoryPdfBlock', () {
    test('renders a pie and legend for a few categories', () async {
      final f = await fonts();
      final report = state(
        entries: [
          entry('a', 'خوراک', 500000, FinanceDirection.expense,
              DateTime.utc(2026, 1, 3)),
          entry('b', 'دارو', 200000, FinanceDirection.expense,
              DateTime.utc(2026, 1, 4)),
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

    test('folds categories past the palette size into the other slice', () async {
      final f = await fonts();
      final report = state(
        entries: [
          for (var i = 0; i < 9; i++)
            entry('e$i', 'دسته $i', (9 - i) * 100000, FinanceDirection.expense,
                DateTime.utc(2026, 1, 3)),
        ],
      );
      expectValidPdf(
        await render(
          buildExpenseCategoryPdfBlock(
            report: report,
            currencyUnit: CurrencyUnit.rial,
            regularFont: f.regular,
            boldFont: f.bold,
          ),
        ),
      );
    });

    test('a single category fills the whole pie', () async {
      final f = await fonts();
      final report = state(
        entries: [
          entry('a', 'خوراک', 500000, FinanceDirection.expense,
              DateTime.utc(2026, 1, 3)),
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

    test('skips the pie (no NaN layout) when every category amount is zero', () async {
      final f = await fonts();
      final report = state(
        entries: [
          entry('a', 'خوراک', 0, FinanceDirection.expense,
              DateTime.utc(2026, 1, 3)),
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

    test('renders the empty-state block when there are no expenses', () async {
      final f = await fonts();
      final report = state(
        entries: [
          entry('a', 'فروش', 900000, FinanceDirection.income,
              DateTime.utc(2026, 1, 3)),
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
  });
}
```

- [ ] **Step 2: Run the tests to verify they fail**

Run: `flutter test test/features/reports/application/report_pdf_charts_test.dart`
Expected: FAIL to compile — `report_pdf_charts.dart` does not exist.

- [ ] **Step 3: Implement the builders**

Create `lib/features/reports/application/report_pdf_charts.dart`:

```dart
import 'dart:math' as math;

import 'package:flutter/material.dart' show Color;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../app/app_strings.dart';
import '../../../app/design/chart_palette.dart';
import '../../../app/design/tokens.dart';
import '../../../core/format/persian_numerals.dart';
import '../../../core/money/money.dart';
import '../../../core/money/money_format.dart';
import '../domain/report_chart_data.dart';
import '../domain/report_models.dart';
import 'report_chart_labels.dart';

/// A Flutter [Color] as the `pdf` package's [PdfColor]. The only bridge
/// between the design-system tokens and the PDF, so no PDF code needs a raw
/// hex value.
PdfColor pdfColorOf(Color color) => PdfColor.fromInt(color.toARGB32());

/// Text styles shared by the three chart blocks. Font sizes are literals
/// because `pw.TextStyle` is not a Flutter `TextStyle` — the same convention
/// the PDF service already uses for its title/section styles.
final class _PdfChartStyles {
  _PdfChartStyles(pw.Font regularFont, pw.Font boldFont)
    : title = pw.TextStyle(
        font: boldFont,
        fontSize: 11,
        color: pdfColorOf(AppColors.ink),
      ),
      description = pw.TextStyle(
        font: regularFont,
        fontSize: 9,
        color: pdfColorOf(AppColors.inkMuted),
      ),
      axis = pw.TextStyle(
        font: regularFont,
        fontSize: 7,
        color: pdfColorOf(AppColors.inkMuted),
      ),
      legend = pw.TextStyle(
        font: regularFont,
        fontSize: 9,
        color: pdfColorOf(AppColors.ink),
      );

  final pw.TextStyle title;
  final pw.TextStyle description;
  final pw.TextStyle axis;
  final pw.TextStyle legend;
}

/// The PDF analogue of the app's `ChartBlock`: a title, the chart (or an
/// empty-state message in its place), then a muted caption — flat, no card.
pw.Widget _chartBlock({
  required _PdfChartStyles styles,
  required String title,
  required String description,
  required pw.Widget chart,
}) => pw.Column(
  crossAxisAlignment: pw.CrossAxisAlignment.start,
  children: [
    pw.Text(title, style: styles.title),
    pw.SizedBox(height: 6),
    chart,
    pw.SizedBox(height: 6),
    pw.Text(description, style: styles.description),
  ],
);

pw.Widget _noData(_PdfChartStyles styles, String message) =>
    pw.Text(message, style: styles.description);

pw.Widget _legendDot(PdfColor color) => pw.Container(
  width: 8,
  height: 8,
  decoration: pw.BoxDecoration(color: color, shape: pw.BoxShape.circle),
);

/// X axis shared by the two trend charts: one tick per bucket labelled with
/// [chartBucketLabel]. A single bucket (daily period) is padded to two ticks
/// because [pw.FixedAxis] divides by `last - first`; the padding tick has an
/// empty label.
pw.FixedAxis<int> _bucketAxis({
  required ChartBucketUnit unit,
  required List<DateTime> starts,
  required _PdfChartStyles styles,
}) => pw.FixedAxis<int>(
  List<int>.generate(math.max(starts.length, 2), (i) => i),
  format: (value) {
    final index = value.toInt();
    if (index >= starts.length) return '';
    return chartBucketLabel(unit, starts[index], index);
  },
  textStyle: styles.axis,
  marginStart: 14,
  marginEnd: 14,
);

/// Grouped bars (income vs. expense per bucket) — the PDF counterpart of
/// `ReportsScreen._financeTrendChart`, with the same buckets, empty state and
/// income/expense legend. The Y axis carries exact money labels (0, half,
/// max) because a static page has no tooltips.
pw.Widget buildFinanceTrendPdfBlock({
  required ReportState report,
  required CurrencyUnit currencyUnit,
  required pw.Font regularFont,
  required pw.Font boldFont,
}) {
  final styles = _PdfChartStyles(regularFont, boldFont);
  final unit = bucketUnitFor(report.period);
  final buckets = buildFinanceTrend(
    entries: report.financeEntries,
    range: report.range!,
    unit: unit,
  );
  final maxValue = buckets.fold<int>(
    0,
    (max, bucket) =>
        math.max(max, math.max(bucket.incomeRial, bucket.expenseRial)),
  );

  pw.Widget chart;
  if (maxValue == 0) {
    chart = _noData(styles, AppStrings.reportsChartsNoDataMessage);
  } else {
    const barWidth = 6.0;
    final top = maxValue.toDouble();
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
              yAxis: pw.FixedAxis<double>(
                [0, top / 2, top],
                format: (value) =>
                    formatMoney(MoneyRial(value.round()), currencyUnit),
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

  return _chartBlock(
    styles: styles,
    title: AppStrings.reportsTrendChartTitle,
    description: AppStrings.reportsTrendChartDescription,
    chart: chart,
  );
}

/// Mortality per bucket as a line (each bucket's own total, not a running
/// total) in `AppColors.rust` — the PDF counterpart of
/// `ReportsScreen._mortalityTrendChart`, including its mortality-specific
/// empty-state message. The Y axis is whole numbers (a bird count), ticks at
/// a ceil'd quarter of the headroom-padded maximum.
pw.Widget buildMortalityTrendPdfBlock({
  required ReportState report,
  required pw.Font regularFont,
  required pw.Font boldFont,
}) {
  final styles = _PdfChartStyles(regularFont, boldFont);
  final unit = bucketUnitFor(report.period);
  final buckets = buildMortalityTrend(
    logs: report.dailyLogs,
    range: report.range!,
    unit: unit,
  );
  final maxCount = buckets.fold<int>(
    0,
    (max, bucket) => math.max(max, bucket.mortalityCount),
  );

  pw.Widget chart;
  if (maxCount == 0) {
    chart = _noData(styles, AppStrings.reportsMortalityChartNoDataMessage);
  } else {
    final headroom = (maxCount * 1.2).ceil();
    final interval = math.max(1, (headroom / 4).ceil());
    final tickCount = (headroom / interval).ceil();
    final yTicks = [for (var i = 0; i <= tickCount; i++) i * interval];
    final rust = pdfColorOf(AppColors.rust);

    chart = pw.SizedBox(
      height: 140,
      child: pw.Chart(
        grid: pw.CartesianGrid(
          xAxis: _bucketAxis(
            unit: unit,
            starts: [for (final b in buckets) b.start],
            styles: styles,
          ),
          yAxis: pw.FixedAxis<int>(
            yTicks,
            format: (value) => toPersianDigits('${value.toInt()}'),
            textStyle: styles.axis,
            divisions: true,
            divisionsColor: pdfColorOf(AppColors.rule),
          ),
        ),
        datasets: [
          pw.LineDataSet(
            color: rust,
            lineColor: rust,
            lineWidth: 1.5,
            pointSize: 2.5,
            data: [
              for (var i = 0; i < buckets.length; i++)
                pw.PointChartValue(
                  i.toDouble(),
                  buckets[i].mortalityCount.toDouble(),
                ),
            ],
          ),
        ],
      ),
    );
  }

  return _chartBlock(
    styles: styles,
    title: AppStrings.reportsMortalityTrendChartTitle,
    description: AppStrings.reportsMortalityTrendChartDescription,
    chart: chart,
  );
}

/// A doughnut of expense share by category (capped to the palette size, the
/// tail folded into one "other" slice) with a legend of colour dot, category
/// name and exact amount per slice — a PDF pie has no tooltips or list of
/// amounts of its own, and slice colours come from the same [chartSeriesColor]
/// mapping as the screen's pie. The caller prints the full (uncapped)
/// category table below this block, the PDF equivalent of the screen's bar
/// list.
///
/// When every category amount is zero the pie and legend are omitted
/// (`PieGrid` divides by the total); zero-amount slices are dropped.
pw.Widget buildExpenseCategoryPdfBlock({
  required ReportState report,
  required CurrencyUnit currencyUnit,
  required pw.Font regularFont,
  required pw.Font boldFont,
}) {
  final styles = _PdfChartStyles(regularFont, boldFont);
  final categories = buildExpenseByCategory(report.financeEntries);

  pw.Widget chart;
  if (categories.isEmpty) {
    chart = _noData(styles, AppStrings.reportsChartsNoDataMessage);
  } else {
    final slices = capCategoriesForChart(
      categories: categories,
      otherLabel: AppStrings.reportsOtherCategoryLabel,
      maxSlices: chartSeriesPalette.length,
    );
    final total = slices.fold<int>(0, (sum, slice) => sum + slice.amountRial);
    if (total <= 0) {
      chart = pw.SizedBox();
    } else {
      // Keep each slice's original index so colours stay stable even when a
      // zero-amount slice is dropped.
      final visible = [
        for (var i = 0; i < slices.length; i++)
          if (slices[i].amountRial > 0) (index: i, slice: slices[i]),
      ];
      chart = pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Center(
            child: pw.SizedBox(
              width: 130,
              height: 130,
              child: pw.Chart(
                grid: pw.PieGrid(),
                datasets: [
                  for (final item in visible)
                    pw.PieDataSet(
                      value: item.slice.amountRial.toDouble(),
                      color: pdfColorOf(chartSeriesColor(item.index)),
                      legendPosition: pw.PieLegendPosition.none,
                      innerRadius: 28,
                    ),
                ],
              ),
            ),
          ),
          pw.SizedBox(height: 8),
          for (final item in visible)
            pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 3),
              child: pw.Row(
                children: [
                  _legendDot(pdfColorOf(chartSeriesColor(item.index))),
                  pw.SizedBox(width: 6),
                  pw.Expanded(
                    child: pw.Text(item.slice.category, style: styles.legend),
                  ),
                  pw.Text(
                    formatMoney(MoneyRial(item.slice.amountRial), currencyUnit),
                    style: styles.legend,
                  ),
                ],
              ),
            ),
        ],
      );
    }
  }

  return _chartBlock(
    styles: styles,
    title: AppStrings.reportsCategoryChartTitle,
    description: AppStrings.reportsCategoryChartDescription,
    chart: chart,
  );
}
```

- [ ] **Step 4: Run the builder tests**

Run: `flutter test test/features/reports/application/report_pdf_charts_test.dart`
Expected: PASS (12 tests).

If a case throws from inside `package:pdf` chart layout, fix the builder, not the test — the likely culprits and their fixes: (a) a `FixedAxis` assertion `_isSortedAscending` / empty list — the axes above always pass a non-empty ascending list; (b) `PieDataSet` assertion about `drawBorder`/`drawSurface` — leave the defaults (white 1.5 border, surface drawn); (c) a type error on `pw.BarDataSet series(...)` return type — give it the explicit generic `pw.BarDataSet<pw.PointChartValue>`; (d) `pw.PointChartValue` / `pw.PieLegendPosition` not exported by `package:pdf/widgets.dart` in 3.12.0 — they are declared in `lib/src/widgets/chart/*.dart`; if the analyzer cannot resolve a name through `pw.`, check `~/AppData/Local/Pub/Cache/hosted/pub.dev/pdf-3.12.0/lib/widgets.dart` for the exact export and import the missing library directly.

- [ ] **Step 5: Optional eyeball check of the rendered charts (not committed)**

Temporarily add to the end of any one of the new tests (or a scratch test) a line writing the bytes to the scratchpad, e.g. `await File('C:/Users/Mobina/AppData/Local/Temp/claude/chart_preview.pdf').writeAsBytes(bytes);` (import `dart:io`), run the test, open the PDF, and check: Persian labels are shaped and read right-to-left, the legend dot sits at the right of each row with the amount at the left, slice colours are distinct, nothing overlaps the Y axis labels. Remove the temporary line before committing. Skip if no PDF viewer is available; the automated checks above are the acceptance criteria.

- [ ] **Step 6: Analyze**

Run: `flutter analyze lib/features/reports test/features/reports`
Expected: `No issues found!`

- [ ] **Step 7: Commit**

```bash
git add lib/features/reports/application/report_pdf_charts.dart test/features/reports/application/report_pdf_charts_test.dart
git commit -m "feat(reports): add pdf chart builders for finance trend, mortality trend and expense pie"
```

---

### Task 3: wire the charts into `buildReportPdf`, extend service tests, full verification

**Files:**
- Modify: `lib/features/reports/application/report_pdf_service.dart`
- Modify: `test/features/reports/application/report_pdf_service_test.dart`

- [ ] **Step 1: Extend the service tests first (they will pass before and after the wiring, so also add a size check that only passes once charts are emitted)**

In `test/features/reports/application/report_pdf_service_test.dart`:

1. Add imports:

```dart
import 'package:poultryfarm/features/daily_logs/domain/daily_log_models.dart';
```

2. In the first test (`'builds a valid PDF for a flock with full data'`), replace the `financeEntries: [...]` argument and add `dailyLogs`, so all three charts have data and the pie has several categories:

```dart
      financeEntries: [
        FinancialEntry(
          id: 'e1',
          flockId: flock.id,
          category: 'خوراک دام',
          amount: const MoneyRial(500000),
          direction: FinanceDirection.expense,
          entryDate: DateTime.utc(2026, 1, 10),
          paymentMethod: PaymentMethod.cash,
        ),
        FinancialEntry(
          id: 'e2',
          flockId: flock.id,
          category: 'دارو و واکسن',
          amount: const MoneyRial(150000),
          direction: FinanceDirection.expense,
          entryDate: DateTime.utc(2026, 1, 12),
          paymentMethod: PaymentMethod.cash,
        ),
        FinancialEntry(
          id: 'e3',
          flockId: flock.id,
          category: 'فروش مرغ',
          amount: const MoneyRial(900000),
          direction: FinanceDirection.income,
          entryDate: DateTime.utc(2026, 1, 25),
          paymentMethod: PaymentMethod.cash,
        ),
      ],
      dailyLogs: [
        DailyLog(
          flockId: flock.id,
          date: DateTime.utc(2026, 1, 5),
          mortalityCount: 2,
          feedKg: 60,
          waterLiters: 100,
        ),
        DailyLog(
          flockId: flock.id,
          date: DateTime.utc(2026, 1, 20),
          mortalityCount: 3,
          feedKg: 60,
          waterLiters: 100,
        ),
      ],
```

3. Add these tests inside `main()` after the existing "no daily records" test:

```dart
  test('builds a valid PDF when expenses span more categories than the pie palette', () async {
    final report = ReportState(
      period: ReportPeriod.monthly,
      range: range,
      flock: flock,
      metrics: calculateFlockMetrics(
        initialBirds: flock.initialBirds,
        mortalityCounts: const [],
        totalFeedKg: 0,
        liveWeightGainKg: null,
      ),
      financeSummary: const FinanceSummary(
        totalExpenses: MoneyRial(4500000),
        totalIncome: MoneyRial(0),
      ),
      financeEntries: [
        for (var i = 0; i < 9; i++)
          FinancialEntry(
            id: 'e$i',
            flockId: flock.id,
            category: 'دسته $i',
            amount: MoneyRial((9 - i) * 100000),
            direction: FinanceDirection.expense,
            entryDate: DateTime.utc(2026, 1, 10),
            paymentMethod: PaymentMethod.cash,
          ),
        // A category literally named like the synthetic "other" slice.
        FinancialEntry(
          id: 'other',
          flockId: flock.id,
          category: 'سایر',
          amount: const MoneyRial(50000),
          direction: FinanceDirection.expense,
          entryDate: DateTime.utc(2026, 1, 11),
          paymentMethod: PaymentMethod.cash,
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

  test('builds a valid PDF for a single-day (one-bucket) report with data', () async {
    final report = ReportState(
      period: ReportPeriod.daily,
      range: ReportRange(
        start: DateTime.utc(2026, 1, 10),
        end: DateTime.utc(2026, 1, 11),
      ),
      flock: flock,
      metrics: calculateFlockMetrics(
        initialBirds: flock.initialBirds,
        mortalityCounts: const [4],
        totalFeedKg: 30,
        liveWeightGainKg: null,
      ),
      dailyRecordCount: 1,
      totalMortality: 4,
      totalFeedKg: 30,
      totalWaterLiters: 50,
      financeSummary: const FinanceSummary(
        totalExpenses: MoneyRial(300000),
        totalIncome: MoneyRial(100000),
      ),
      financeEntries: [
        FinancialEntry(
          id: 'e1',
          flockId: flock.id,
          category: 'خوراک دام',
          amount: const MoneyRial(300000),
          direction: FinanceDirection.expense,
          entryDate: DateTime.utc(2026, 1, 10, 8),
          paymentMethod: PaymentMethod.cash,
        ),
        FinancialEntry(
          id: 'e2',
          flockId: flock.id,
          category: 'فروش',
          amount: const MoneyRial(100000),
          direction: FinanceDirection.income,
          entryDate: DateTime.utc(2026, 1, 10, 9),
          paymentMethod: PaymentMethod.cash,
        ),
      ],
      dailyLogs: [
        DailyLog(
          flockId: flock.id,
          date: DateTime.utc(2026, 1, 10, 8),
          mortalityCount: 4,
          feedKg: 30,
          waterLiters: 50,
        ),
      ],
    );

    final bytes = await buildReportPdf(
      report: report,
      currencyUnit: CurrencyUnit.toman,
      cycleCostInputs: const CycleCostInputs(closeout: null, totalExpensesRial: 300000),
    );

    expectValidPdf(bytes);
  });

  test('a report with chart data produces a larger PDF than the same report with none', () async {
    ReportState build({required bool withData}) => ReportState(
      period: ReportPeriod.monthly,
      range: range,
      flock: flock,
      metrics: calculateFlockMetrics(
        initialBirds: flock.initialBirds,
        mortalityCounts: const [],
        totalFeedKg: 0,
        liveWeightGainKg: null,
      ),
      financeSummary: const FinanceSummary(
        totalExpenses: MoneyRial(0),
        totalIncome: MoneyRial(0),
      ),
      financeEntries: withData
          ? [
              FinancialEntry(
                id: 'e1',
                flockId: flock.id,
                category: 'خوراک دام',
                amount: const MoneyRial(500000),
                direction: FinanceDirection.expense,
                entryDate: DateTime.utc(2026, 1, 10),
                paymentMethod: PaymentMethod.cash,
              ),
            ]
          : const [],
      dailyLogs: withData
          ? [
              DailyLog(
                flockId: flock.id,
                date: DateTime.utc(2026, 1, 5),
                mortalityCount: 5,
                feedKg: 10,
                waterLiters: 10,
              ),
            ]
          : const [],
    );
    const inputs = CycleCostInputs(closeout: null, totalExpensesRial: 0);

    final empty = await buildReportPdf(
      report: build(withData: false),
      currencyUnit: CurrencyUnit.toman,
      cycleCostInputs: inputs,
    );
    final full = await buildReportPdf(
      report: build(withData: true),
      currencyUnit: CurrencyUnit.toman,
      cycleCostInputs: inputs,
    );

    // Smoke-level proof that the vector chart content (bars, line, pie,
    // legend) is actually emitted — not an assertion on rendered pixels.
    expect(full.length, greaterThan(empty.length));
  });
```

- [ ] **Step 2: Run the service tests to see the current state**

Run: `flutter test test/features/reports/application/report_pdf_service_test.dart`
Expected: the new "larger PDF" test FAILS (no chart content is emitted yet, so both PDFs differ only by a table row + text); the other new tests pass against the old text-only service. If the size test unexpectedly already passes because of the table/text difference, tighten it as in Step 6.

- [ ] **Step 3: Wire the charts into `buildReportPdf`**

In `lib/features/reports/application/report_pdf_service.dart`:

1. Add the import (with the other `../` imports): `import 'report_pdf_charts.dart';`
2. Update the function's doc comment first line from `as text and one table — no chart images.` to `as text, the three report charts (native vector graphics, see report_pdf_charts.dart) and one full category table.`
3. Inside `build: (context) => [ ... ]`:

   a. In the flock-performance section, directly after the `reportsMortalityInPeriodLabelPrefix` `pw.Text(...)` and before its trailing `pw.SizedBox(height: 16),`, insert:

```dart
        pw.SizedBox(height: 8),
        buildMortalityTrendPdfBlock(
          report: report,
          regularFont: regularFont,
          boldFont: boldFont,
        ),
```

   b. Replace the whole tail of the list — from `pw.Text(AppStrings.reportsCategoryChartTitle, style: sectionStyle),` through the closing of the `if (categories.isEmpty) ... else pw.TableHelper.fromTextArray(...)` — with:

```dart
        pw.SizedBox(height: 12),
        buildFinanceTrendPdfBlock(
          report: report,
          currencyUnit: currencyUnit,
          regularFont: regularFont,
          boldFont: boldFont,
        ),
        pw.SizedBox(height: 16),
        buildExpenseCategoryPdfBlock(
          report: report,
          currencyUnit: currencyUnit,
          regularFont: regularFont,
          boldFont: boldFont,
        ),
        // The pie's legend lists at most the palette size; the table is the
        // full, uncapped breakdown (the PDF counterpart of the screen's bar
        // list). With no categories the block above already shows the empty
        // message, so no table.
        if (categories.isNotEmpty) ...[
          pw.SizedBox(height: 8),
          pw.TableHelper.fromTextArray(
            context: context,
            headers: [
              AppStrings.reportsCategoryTableCategoryHeader,
              AppStrings.reportsCategoryTableAmountHeader,
            ],
            data: [
              for (final category in categories)
                [
                  category.category,
                  formatMoney(MoneyRial(category.amountRial), currencyUnit),
                ],
            ],
            headerDirection: pw.TextDirection.rtl,
            tableDirection: pw.TextDirection.rtl,
          ),
        ],
```

   The `final categories = buildExpenseByCategory(report.financeEntries);` line near the top of the function stays (the table still uses it); `report_chart_data.dart` stays imported for it.

- [ ] **Step 4: Run the service tests**

Run: `flutter test test/features/reports/application/report_pdf_service_test.dart`
Expected: PASS (all, including the size comparison).

- [ ] **Step 5: Full verification**

Run each and confirm:
- `flutter analyze` → `No issues found!`
- `flutter test test/features/reports test/app/design` → all PASS
- `flutter test test/integration_full_v1_flow_test.dart` → PASS (cross-feature acceptance test; the PDF is on that path indirectly via the reports controller — run it per CLAUDE.md after touching cross-feature flows)
- `flutter test` → full suite PASS
- `grep -rnP "'[^']*[\x{0600}-\x{06FF}][^']*'" lib/features/*/presentation/` → no matches
- `grep -nP "'[^']*[\x{0600}-\x{06FF}][^']*'" lib/features/reports/application/report_pdf_charts.dart lib/features/reports/application/report_chart_labels.dart lib/features/reports/application/report_pdf_service.dart` → no matches (all Persian text via `AppStrings`)
- `grep -n "0xFF" lib/features/reports/application/*.dart` → no matches (no raw hex colours outside `tokens.dart`)

- [ ] **Step 6: If the size-comparison test is flaky or trivially true**

Only if Step 2 showed it already passing before the wiring or it fails after: replace the comparison with the plain `expectValidPdf(full)` and delete the comparison test — the correctness bar for this phase is "valid PDF, no exception on every chart path", consistent with the existing style of this file and with the design spec's Testing section.

- [ ] **Step 7: Mark the roadmap-facing plan status and commit**

Edit the first line of the header in this plan (the `> phased-delivery:` line directly under the title): append ` status=complete` to it, then:

```bash
git add lib/features/reports/application/report_pdf_service.dart test/features/reports/application/report_pdf_service_test.dart docs/superpowers/plans/2026-09-23-reports-chart-variety-phase4.md
git commit -m "feat(reports): render trend, mortality and category charts in the PDF export"
```

---

## Self-review

- **Spec coverage:** PDF renders all three charts with titles and captions (Task 2 blocks, Task 3 wiring); uses the same `buildFinanceTrend`/`buildMortalityTrend`/`buildExpenseByCategory`/`capCategoriesForChart` (Task 2); vector via `pw.Chart` (Task 2); font handling/RTL/share flow/entry point unchanged (Task 3 only edits the build body); tests extend the "full data"/"no data" cases and stay `%PDF-` + no-throw (Task 3); carry-overs: shared palette and clamping (Task 1), legend with names and amounts (Task 2), mortality-specific empty state (Task 2), «سایر» collision noted and covered by a smoke test (Decision 4 + Task 3).
- **Placeholder scan:** none; every code step carries full code and exact commands.
- **Type consistency:** `chartSeriesPalette` / `chartSeriesColor` (Task 1) are used with those exact names in Task 2; `chartBucketLabel(ChartBucketUnit, DateTime, int)` (Task 1) is used in Task 2's `_bucketAxis`; `buildFinanceTrendPdfBlock`, `buildMortalityTrendPdfBlock`, `buildExpenseCategoryPdfBlock`, `pdfColorOf` (Task 2) are the names used in Task 3 and in the Task 2 tests; named parameters (`report`, `currencyUnit`, `regularFont`, `boldFont`) match across definition, tests and wiring (mortality takes no `currencyUnit`).
