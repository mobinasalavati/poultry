# Reports Chart Variety Design

**Status:** Approved

## Goal
Give the Reports screen more chart variety — a mortality trend and an expense-by-category pie/doughnut chart, alongside the existing income/expense trend chart — and give every chart on the screen a short, plain-language caption explaining what it shows. Extend the PDF export (`report_pdf_service.dart`) to include all three charts as native vector graphics, not just text/tables.

## Scope
Reports screen and its PDF export only. No change to how finance entries or daily logs are recorded elsewhere in the app; this only reads existing data through new query/bucketing paths. This spec **amends** `2026-09-13-reports-pdf-export-design.md`'s explicit decision to keep charts out of the PDF ("it does not attempt to reproduce the two `fl_chart` bar charts as images") — see PDF Export below for why that's now revisited without contradicting the rest of that spec.

## Chart types & placement

| Chart | Type | Section | Status |
|---|---|---|---|
| Income/expense trend | Grouped bar (`fl_chart` `BarChart`) | Finance | Existing, gets a caption |
| Expense by category | Pie/doughnut (`fl_chart` `PieChart`) + existing proportional bar list | Finance | New pie chart, alongside (not replacing) the bar list |
| Mortality trend | Line (`fl_chart` `LineChart`) | Flock performance | New |

The mortality trend chart is placed in the `reportsFlockPerformanceSectionTitle` section (initial/live birds, mortality-in-period), next to the numbers it visualizes. It buckets the same way the finance trend chart does — one point per day/week/month depending on `ReportPeriod`, via the existing `bucketUnitFor`/`_bucketStarts`/`_bucketIndex` machinery in `report_chart_data.dart` — showing mortality *per bucket*, not a cumulative running total, so it reads consistently with the finance trend chart next to it.

The pie chart is added directly above the existing category bar list, both under the current single `reportsCategoryChartTitle` heading — the pie gives an at-a-glance share of spend, the list below it keeps the exact per-category amounts. They are not two separately-titled charts.

## New shared component: `ChartBlock`

New file `lib/app/design/chart_block.dart`:

```dart
final class ChartBlock extends StatelessWidget {
  const ChartBlock({
    required this.title,
    required this.description,
    required this.chart,
    super.key,
  });

  final String title;
  final String description;
  final Widget chart;
}
```

Renders `Text(title, style: AppTypography.label)`, the `chart`, then `Text(description, style: AppTypography.body.copyWith(color: AppColors.inkMuted))` — no `Card`, no elevation, no border, matching `Section`'s existing "flat, no ad hoc card containers" rule (`section.dart`'s doc comment). All three chart spots in `reports_screen.dart` switch to this component instead of each hand-rolling its own `Text` title above the chart, so captions are structurally guaranteed to be present and consistently styled rather than optional per call site.

## Color tokens

`AppColors` gains a small, fixed categorical palette for chart series that aren't semantically positive/negative (the pie chart's per-category slices) — `amber`/`pine`/`rust` stay reserved for their existing meanings (primary action, profit/healthy, loss/mortality-alert/error) and are not reused as arbitrary series colors. Six new tokens named `chartSeries1`..`chartSeries6`, each a distinct muted hue from the same warm/paper-family as the existing palette (not saturated primaries — the app's one saturated element stays `day_band.dart`'s amber surface per the existing design-system rule), each checked for the same ≥4.5:1 contrast against `AppColors.paper` that `contrast_test.dart` already requires of `pine`/`rust` (also decorative-fill colors, not just text). Picking the six specific hex values is implementation work, not a design decision this spec needs to pin down.

`buildExpenseByCategory`'s result (already sorted descending by amount) is capped for the pie chart specifically — a slice per category stops being readable past a handful — by a new pure function in `report_chart_data.dart`:

```dart
/// Caps [categories] at [maxSlices] individually-colored slices, folding
/// any remainder into one bucket labeled [otherLabel] — a pie chart with
/// more slices than distinct series colors becomes unreadable regardless
/// of palette size. [otherLabel] is passed in rather than read from
/// AppStrings to keep this file free of a presentation-layer dependency.
List<CategoryAmount> capCategoriesForChart({
  required List<CategoryAmount> categories,
  required String otherLabel,
  int maxSlices = 6,
});
```

The existing category *bar list* is unaffected — it keeps showing every category, uncapped, exactly as today (it doesn't need per-category color, so this constraint doesn't apply there).

## Data flow: mortality data on `ReportState`

`ReportController.watchReport` already computes a period-scoped `List<DailyLog>` internally (`scoped`, used today only to fold into `totalMortality`/`totalFeedKg`/`totalWaterLiters`/`metrics`) but never exposes the list itself. Mirroring how `financeEntries` was added alongside `financeSummary`, `ReportState` gains:

```dart
final List<DailyLog> dailyLogs; // period-scoped, same as financeEntries
```

populated from the same `scoped` value already computed in `emit()`. `report_chart_data.dart` gets a new bucketing function parallel to `buildFinanceTrend`:

```dart
final class MortalityTrendBucket {
  const MortalityTrendBucket({required this.start, required this.mortalityCount});
  final DateTime start;
  final int mortalityCount;
}

List<MortalityTrendBucket> buildMortalityTrend({
  required List<DailyLog> logs,
  required ReportRange range,
  required ChartBucketUnit unit,
});
```

reusing the file's existing private `_bucketStarts`/`_bucketIndex` helpers rather than duplicating the bucketing algorithm.

**Equality note:** `DailyLog` currently has no `operator==`/`hashCode` override (identity equality only), unlike `FinancialEntry`. Adding `dailyLogs` to `ReportState.==`/`hashCode` (via the existing `_listEquals` helper) without fixing this would make `ReportState`'s `Stream.distinct()` treat every re-emission as "changed" even when nothing did — not incorrect, but it defeats the dedup `financeEntries` already gets. `DailyLog` gets a value-equality `operator==`/`hashCode` (over its fields) as part of this work, matching `FinancialEntry`'s existing pattern.

## PDF export

`report_pdf_service.dart` stays headless (no widget-tree screenshot, no `RepaintBoundary`) — it already builds the whole document from `ReportState` data alone, which is what keeps it testable without a device (see `report_pdf_service_test.dart`'s plain `test()` cases). Charts are added the same way: the `pdf` package ships its own chart widgets (`pw.Chart`, `pw.BarDataSet`, `pw.LineDataSet`, `pw.PieDataSet`, confirmed present in the installed `pdf: 3.12.0`), independent of `fl_chart`. `report_pdf_service.dart` calls the *same* `buildFinanceTrend`/`buildMortalityTrend`/`buildExpenseByCategory`/`capCategoriesForChart` functions from `report_chart_data.dart` that the screen uses, then renders that data through `pw.Chart` instead of `fl_chart` — one data layer, two independent renderers (Flutter widgets for screen, `pdf` widgets for export), rather than capturing screen pixels. This supersedes the "no chart images" line in the prior PDF-export spec; nothing else there changes (font handling, RTL wrapping, share-sheet flow, entry point).

## Empty/error states

Each new chart reuses the screen's existing `_noChartData()` treatment (`AppStrings.reportsChartsNoDataMessage`) when its bucketed data is all-zero, same as the current finance trend chart. No new empty-state copy needed beyond the chart-specific captions described below.

## New `AppStrings` entries

All under the existing `reports*` grouping, plain-language and specific to what each chart shows. Draft wording (refined during implementation if it reads awkwardly in context, but this is the intent):

- `reportsTrendChartDescription` = `'مقایسه‌ی درآمد و هزینه در طول بازه، برای دیدن روند سودآوری'`
- `reportsMortalityTrendChartTitle` = `'روند تلفات'`
- `reportsMortalityTrendChartDescription` = `'تعداد تلفات ثبت‌شده در هر بازه، برای تشخیص سریع روزها یا هفته‌های غیرعادی'`
- `reportsCategoryChartDescription` = `'سهم هر دسته از کل هزینه‌ها؛ فهرست زیر نمودار مبلغ دقیق هر دسته را نشان می‌دهد'`
- `reportsOtherCategoryLabel` = `'سایر'`

## Testing

- `report_chart_data_test.dart`: bucketing correctness for `buildMortalityTrend` (mirroring existing `buildFinanceTrend` tests — day/week/month units, out-of-range logs excluded); `capCategoriesForChart` (under/over/exactly-at `maxSlices`, empty input, "سایر" total correctness).
- `report_controller_test.dart`: `ReportState.dailyLogs` is scoped to `range` the same way `financeEntries` already is tested.
- New `test/features/daily_logs/domain/daily_log_models_test.dart` (or extend an existing one): `DailyLog`'s new value equality.
- New `test/app/design/chart_block_test.dart`: renders title, chart, and description — mirrors `section_test.dart`'s style.
- `contrast_test.dart`: extend with the same ≥4.5:1-against-`paper` check for each of the six new `chartSeries*` tokens, mirroring the existing `pine`/`rust` cases.
- `reports_screen_test.dart`: mortality chart renders with data and shows the no-data message when empty; category section shows both the pie chart and the full (uncapped) list; each chart's caption text is present via `ChartBlock`.
- `report_pdf_service_test.dart`: extend the existing "full data" / "no data" cases so they also exercise the three chart-drawing paths (mortality entries and multiple expense categories present in the "full data" case) — still asserting only non-empty `%PDF-`-prefixed bytes and no thrown exception, consistent with this file's existing style (no attempt to assert rendered pixel content).
- Existing full test suite and `flutter analyze` must continue to pass.
