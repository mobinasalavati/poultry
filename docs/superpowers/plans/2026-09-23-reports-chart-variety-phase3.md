# Reports Chart Variety — Phase 3: Reports Screen Chart Integration Implementation Plan

> phased-delivery: stage=phase-plan phase=3 roadmap=docs/superpowers/plans/2026-09-23-reports-chart-variety-roadmap.md planning_baseline=a39ece357133bf1d103f934264c57914bee3389b status=complete

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Wire the new mortality trend line chart and expense-by-category pie chart into `ReportsScreen` alongside the existing income/expense trend chart, with every chart presented through `ChartBlock` (title, chart, plain-language caption) and the screen's existing "no chart data" empty-state treatment.

**Architecture:** Phases 1 and 2 already landed everything this phase consumes: `ChartBlock` (`lib/app/design/chart_block.dart`), the `AppColors.chartSeries1..6` tokens, `buildMortalityTrend`, `capCategoriesForChart`, and `ReportState.dailyLogs` (period-scoped, populated by `ReportController`). This phase is therefore presentation-only: it edits `lib/features/reports/presentation/reports_screen.dart` (new private chart-builder methods following the existing `_financeTrendChart`/`_expenseCategoryChart` pattern, each wrapped in `ChartBlock`) and adds the new Persian strings to `lib/app/app_strings.dart`. No domain, controller, repository, database, or PDF changes (PDF rendering is Phase 4).

**Tech Stack:** Flutter/Dart, `fl_chart` (`LineChart`, `PieChart`, already a dependency and already used for `BarChart` on this screen), `flutter_test` `testWidgets` against the screen's existing hand-written fakes (`_FlockRepository`/`_DailyLogRepository`/`_FinanceRepository` in `reports_screen_test.dart`, all backed by `Stream.value`). Per `CLAUDE.md`/`KNOWN_ISSUES.md`, do NOT introduce a real Drift repository with an open `.watch()` stream into any `testWidgets` test here.

**Project rules that bind this phase:**
- Every user-facing Persian string is a named constant in `lib/app/app_strings.dart`; after this phase `grep -rnP "'[^']*[\x{0600}-\x{06FF}][^']*'" lib/features/*/presentation/` must still return no matches. (Test files may contain Persian literals — the rule covers `lib/features/*/presentation/` only.)
- Colours/spacing/text styles come only from `lib/app/design/tokens.dart`. Use `AppColors.rust` for the mortality line (rust = "mortality alert" per the design system) and `AppColors.chartSeries1..6` for pie slices; never a raw hex.
- Layering: the screen only calls the pure functions in `report_chart_data.dart` on data already in `ReportState`; it issues no new queries.

**What Phases 1-2 left in place (verified against `git log` for this phase's baseline):**
- `lib/app/design/chart_block.dart` — `ChartBlock({required title, required description, required chart})`; tests in `test/app/design/chart_block_test.dart`.
- `lib/app/design/tokens.dart` — `AppColors.chartSeries1` through `chartSeries6`; contrast tests in `test/app/design/contrast_test.dart`.
- `lib/features/reports/domain/report_chart_data.dart` — `bucketUnitFor`, `buildFinanceTrend`, `buildExpenseByCategory`, `MortalityTrendBucket`, `buildMortalityTrend({logs, range, unit})`, `capCategoriesForChart({categories, otherLabel, maxSlices = 6})`.
- `lib/features/reports/domain/report_models.dart` — `ReportState.dailyLogs` (in `==`/`hashCode`), populated in `ReportController.emit()` from the same `scoped` list used for `totalMortality`.
- Not yet present (this phase adds them): the five new `AppStrings` entries, and any use of `ChartBlock`, `LineChart`, or `PieChart` in `reports_screen.dart`. `reports_screen.dart` still hand-rolls `Text(..., style: AppTypography.label)` titles above the two existing charts.

---

### Task 1: AppStrings captions + ChartBlock wiring for the existing finance trend and category charts

**Why first:** establishes the `ChartBlock` call-site pattern and the shared test helpers that Tasks 2-3 reuse, and touches only existing charts (no new chart widgets), so it is a safe, small first step.

**Files:**
- Modify: `lib/app/app_strings.dart` (the `reports*` group, around lines 164-170)
- Modify: `lib/features/reports/presentation/reports_screen.dart` (imports at the top; `_reportCards` finance section around lines 489-496)
- Test: `test/features/reports/presentation/reports_screen_test.dart`

- [ ] **Step 1: Add the two caption strings to `AppStrings`**

In `lib/app/app_strings.dart`, directly below `reportsTrendChartTitle` add:

```dart
  static const reportsTrendChartDescription =
      'مقایسه‌ی درآمد و هزینه در طول بازه، برای دیدن روند سودآوری';
```

and directly below `reportsCategoryChartTitle` add:

```dart
  static const reportsCategoryChartDescription =
      'سهم هر دسته از کل هزینه‌ها؛ فهرست زیر نمودار مبلغ دقیق هر دسته را نشان می‌دهد';
```

(Wording is the approved draft from the design spec's "New `AppStrings` entries" section. Keep the ZWNJ characters in `مقایسه‌ی` and `هزینه‌ها` exactly as shown.)

- [ ] **Step 2: Write the failing test**

In `test/features/reports/presentation/reports_screen_test.dart`:

(a) Add the import (keep imports alphabetical with the existing `package:poultryfarm/...` block):

```dart
import 'package:poultryfarm/app/design/chart_block.dart';
```

(b) Add these shared helpers at the bottom of the file, directly below `_widenViewportForFinanceSection` (Tasks 2 and 3 reuse them):

```dart
Flock _activeFlock() => Flock(
  id: const FlockId('flock-1'),
  name: 'گله نمونه',
  initialBirds: 100,
  arrivalDate: DateTime.now(),
  status: FlockStatus.active,
);

FinancialEntry _financeEntry({
  required String id,
  required String category,
  required int amount,
  FinanceDirection direction = FinanceDirection.expense,
  DateTime? entryDate,
}) => FinancialEntry(
  id: id,
  flockId: const FlockId('flock-1'),
  category: category,
  amount: MoneyRial(amount),
  direction: direction,
  entryDate: entryDate ?? DateTime.now(),
  paymentMethod: PaymentMethod.cash,
);

/// Pumps [ReportsScreen] for [controller] and lets its (fake, `Stream.value`
/// backed) streams deliver. Two `pump()`s match the existing tests in this file.
Future<void> _pumpReports(WidgetTester tester, ReportController controller) async {
  await tester.pumpWidget(
    MaterialApp(
      home: ReportsScreen(
        controller: controller,
        currencyUnit: CurrencyUnit.toman,
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
}

/// Asserts [title] and [description] are both rendered inside the same
/// [ChartBlock] — i.e. the caption is structurally attached to its chart.
void _expectCaptionedChart(String title, String description) {
  expect(
    find.ancestor(of: find.text(title), matching: find.byType(ChartBlock)),
    findsOneWidget,
  );
  expect(
    find.ancestor(
      of: find.text(description),
      matching: find.byType(ChartBlock),
    ),
    findsOneWidget,
  );
  // Title and description share one ChartBlock: a single ChartBlock contains both.
  expect(
    find.descendant(
      of: find.ancestor(
        of: find.text(title),
        matching: find.byType(ChartBlock),
      ),
      matching: find.text(description),
    ),
    findsOneWidget,
  );
}
```


(c) Add these two tests inside `main()`, directly after the existing `'renders the income/expense trend chart and category breakdown once finance entries exist'` test:

```dart
  testWidgets('trend and category charts each carry a ChartBlock caption '
      'when finance entries exist', (tester) async {
    final flock = _activeFlock();
    final state = ReportState(
      flock: flock,
      financeSummary: const FinanceSummary(
        totalExpenses: MoneyRial(300),
        totalIncome: MoneyRial(1000),
      ),
    );

    _widenViewportForFinanceSection(tester);
    await _pumpReports(
      tester,
      _controller(
        state,
        financeEntries: [
          _financeEntry(
            id: 'e1',
            category: 'فروش',
            amount: 1000,
            direction: FinanceDirection.income,
          ),
          _financeEntry(id: 'e2', category: 'دان', amount: 300),
        ],
      ),
    );

    _expectCaptionedChart(
      AppStrings.reportsTrendChartTitle,
      AppStrings.reportsTrendChartDescription,
    );
    _expectCaptionedChart(
      AppStrings.reportsCategoryChartTitle,
      AppStrings.reportsCategoryChartDescription,
    );
  });

  testWidgets('trend and category captions still render when a chart has no '
      'data', (tester) async {
    final flock = _activeFlock();
    final state = ReportState(
      flock: flock,
      financeSummary: const FinanceSummary(
        totalExpenses: MoneyRial(0),
        totalIncome: MoneyRial(0),
      ),
    );

    _widenViewportForFinanceSection(tester);
    await _pumpReports(tester, _controller(state));

    _expectCaptionedChart(
      AppStrings.reportsTrendChartTitle,
      AppStrings.reportsTrendChartDescription,
    );
    _expectCaptionedChart(
      AppStrings.reportsCategoryChartTitle,
      AppStrings.reportsCategoryChartDescription,
    );
  });
```

- [ ] **Step 3: Run the tests to verify they fail**

Run: `flutter test test/features/reports/presentation/reports_screen_test.dart --plain-name "ChartBlock caption"`
Expected: the two new tests FAIL (the screen renders the titles as bare `Text` widgets, so no `ChartBlock` ancestor exists and the description strings are not found). All pre-existing tests in the file are unaffected.

- [ ] **Step 4: Wire `ChartBlock` into the finance section**

In `lib/features/reports/presentation/reports_screen.dart`, add to the imports (alongside the other `app/design` imports, alphabetical):

```dart
import '../../../app/design/chart_block.dart';
```

In `_reportCards`, in the finance `Section`, replace this block:

```dart
        const SizedBox(height: AppSpacing.lg),
        Text(AppStrings.reportsTrendChartTitle, style: AppTypography.label),
        const SizedBox(height: AppSpacing.sm),
        _financeTrendChart(report),
        const SizedBox(height: AppSpacing.xl),
        Text(AppStrings.reportsCategoryChartTitle, style: AppTypography.label),
        const SizedBox(height: AppSpacing.sm),
        _expenseCategoryChart(report),
```

with:

```dart
        const SizedBox(height: AppSpacing.lg),
        ChartBlock(
          title: AppStrings.reportsTrendChartTitle,
          description: AppStrings.reportsTrendChartDescription,
          chart: _financeTrendChart(report),
        ),
        const SizedBox(height: AppSpacing.xl),
        ChartBlock(
          title: AppStrings.reportsCategoryChartTitle,
          description: AppStrings.reportsCategoryChartDescription,
          chart: _expenseCategoryChart(report),
        ),
```

(`ChartBlock` already inserts `AppSpacing.sm` between title and chart, so the rendered spacing is unchanged. `_financeTrendChart`/`_expenseCategoryChart` keep returning `_noChartData()` when empty — the caption then sits under the empty-state message, which is intended.)

- [ ] **Step 5: Run the tests to verify they pass**

Run: `flutter test test/features/reports/presentation/reports_screen_test.dart`
Expected: the whole file PASSES (new tests plus every existing test; the existing `findsNWidgets(2)` no-data assertion is unchanged until Task 2).

- [ ] **Step 6: Commit**

```bash
git add lib/app/app_strings.dart lib/features/reports/presentation/reports_screen.dart test/features/reports/presentation/reports_screen_test.dart
git commit -m "feat(reports): present finance trend and category charts via ChartBlock captions

Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>"
```

---

### Task 2: Mortality trend line chart in the flock performance section

**Files:**
- Modify: `lib/app/app_strings.dart`
- Modify: `lib/features/reports/presentation/reports_screen.dart` (`_reportCards` flock-performance `Section`; new `_mortalityTrendChart` method next to `_financeTrendChart`)
- Test: `test/features/reports/presentation/reports_screen_test.dart`

**Behavior being built:** a `fl_chart` `LineChart` of mortality *per bucket* (not cumulative), using `buildMortalityTrend(logs: report.dailyLogs, range: report.range!, unit: bucketUnitFor(report.period))`, placed at the end of the `reportsFlockPerformanceSectionTitle` section (below the initial/live/mortality-in-period lines), wrapped in a `ChartBlock`. When every bucket's `mortalityCount` is 0 it renders `_noChartData()` (the existing `reportsChartsNoDataMessage`, per the design spec — no new empty-state copy). `report.range!` is non-null whenever `report.flock` is (both are set together by `ReportController`), the same assumption the existing finance chart makes.

- [ ] **Step 1: Add the mortality strings to `AppStrings`**

Directly below `reportsMortalityInPeriodLabelPrefix` in `lib/app/app_strings.dart` add:

```dart
  static const reportsMortalityTrendChartTitle = 'روند تلفات';
  static const reportsMortalityTrendChartDescription =
      'تعداد تلفات ثبت‌شده در هر بازه، برای تشخیص سریع روزها یا هفته‌های غیرعادی';
```

- [ ] **Step 2: Write the failing tests and update the two assertions that this chart changes**

In `test/features/reports/presentation/reports_screen_test.dart`:

(a) The existing test `'shows the "no chart data" message when there are no finance entries'` builds a flock with `totalMortality` defaulting to 0, so the new mortality chart will also show the no-data message. Change its two assertions to:

```dart
      expect(find.byType(BarChart), findsNothing);
      expect(find.byType(LineChart), findsNothing);
      expect(
        find.text(AppStrings.reportsChartsNoDataMessage),
        findsNWidgets(3),
      );
```

(b) The existing test `'renders the income/expense trend chart and category breakdown once finance entries exist'` asserts `reportsChartsNoDataMessage` is absent, which would now be false because its state has `totalMortality` 0. Add `totalMortality: 2,` to that test's `ReportState(...)` (right after `flock: flock,`) so the mortality chart has data, and add `expect(find.byType(LineChart), findsOneWidget);` next to its existing `expect(find.byType(BarChart), findsOneWidget);`.

(c) Add these tests inside `main()` after the Task 1 caption tests:

```dart
  testWidgets('renders the mortality trend line chart with the period\'s '
      'mortality when daily logs exist', (tester) async {
    final flock = _activeFlock();
    final state = ReportState(
      flock: flock,
      dailyRecordCount: 1,
      totalMortality: 5,
      financeSummary: const FinanceSummary(
        totalExpenses: MoneyRial(0),
        totalIncome: MoneyRial(0),
      ),
    );

    _widenViewportForFinanceSection(tester);
    // The fake daily-log repository (see _controller) serves one log dated
    // today with mortalityCount == state.totalMortality, which falls inside the
    // default monthly range.
    await _pumpReports(tester, _controller(state));

    expect(find.byType(LineChart), findsOneWidget);
    final spots = tester
        .widget<LineChart>(find.byType(LineChart))
        .data
        .lineBarsData
        .single
        .spots;
    // Per-bucket values, summing back to the period's total mortality.
    expect(spots.fold<double>(0, (sum, spot) => sum + spot.y), 5);
    _expectCaptionedChart(
      AppStrings.reportsMortalityTrendChartTitle,
      AppStrings.reportsMortalityTrendChartDescription,
    );
  });

  testWidgets('mortality trend shows the no-data message and keeps its caption '
      'when no mortality was recorded', (tester) async {
    final flock = _activeFlock();
    final state = ReportState(
      flock: flock,
      totalMortality: 0,
      financeSummary: const FinanceSummary(
        totalExpenses: MoneyRial(0),
        totalIncome: MoneyRial(0),
      ),
    );

    _widenViewportForFinanceSection(tester);
    await _pumpReports(tester, _controller(state));

    expect(find.byType(LineChart), findsNothing);
    _expectCaptionedChart(
      AppStrings.reportsMortalityTrendChartTitle,
      AppStrings.reportsMortalityTrendChartDescription,
    );
    // The mortality block's own no-data message sits inside its ChartBlock.
    expect(
      find.descendant(
        of: find.ancestor(
          of: find.text(AppStrings.reportsMortalityTrendChartTitle),
          matching: find.byType(ChartBlock),
        ),
        matching: find.text(AppStrings.reportsChartsNoDataMessage),
      ),
      findsOneWidget,
    );
  });

  testWidgets('mortality trend chart sits in the flock performance section, '
      'above the performance section', (tester) async {
    final flock = _activeFlock();
    final state = ReportState(
      flock: flock,
      dailyRecordCount: 1,
      totalMortality: 3,
      financeSummary: const FinanceSummary(
        totalExpenses: MoneyRial(0),
        totalIncome: MoneyRial(0),
      ),
    );

    _widenViewportForFinanceSection(tester);
    await _pumpReports(tester, _controller(state));

    final mortalityTitleY = tester
        .getTopLeft(find.text(AppStrings.reportsMortalityTrendChartTitle))
        .dy;
    final mortalityLabelY = tester
        .getTopLeft(
          find.textContaining(AppStrings.reportsMortalityInPeriodLabelPrefix),
        )
        .dy;
    final performanceTitleY = tester
        .getTopLeft(find.text(AppStrings.reportsPerformanceSectionTitle))
        .dy;
    expect(mortalityTitleY, greaterThan(mortalityLabelY));
    expect(mortalityTitleY, lessThan(performanceTitleY));
  });
```

- [ ] **Step 3: Run the tests to verify they fail**

Run: `flutter test test/features/reports/presentation/reports_screen_test.dart`
Expected: the three new tests FAIL (no `LineChart`, no mortality title), and the two edited existing tests FAIL (`findsNWidgets(3)` currently finds 2; `LineChart` not found). Everything else passes.

- [ ] **Step 4: Place the chart in the flock performance section**

In `_reportCards`, in the first `Section` (`reportsFlockPerformanceSectionTitle`), after the third `Text` (the `reportsMortalityInPeriodLabelPrefix` line) append:

```dart
        const SizedBox(height: AppSpacing.lg),
        ChartBlock(
          title: AppStrings.reportsMortalityTrendChartTitle,
          description: AppStrings.reportsMortalityTrendChartDescription,
          chart: _mortalityTrendChart(report),
        ),
```

- [ ] **Step 5: Implement `_mortalityTrendChart`**

In `reports_screen.dart`, add this method directly above `_chartLegend()` (i.e. right after `_financeTrendChart`):

```dart
  /// A line chart of mortality per calendar bucket (see [bucketUnitFor]) across
  /// the report's range — the same buckets, in the same order, as
  /// [_financeTrendChart], so the two read consistently. Plots each bucket's
  /// own total (not a running total). Drawn in [AppColors.rust], the design
  /// system's mortality-alert colour. Returns [_noChartData] when no bucket
  /// recorded any mortality.
  Widget _mortalityTrendChart(ReportState report) {
    final unit = bucketUnitFor(report.period);
    final buckets = buildMortalityTrend(
      logs: report.dailyLogs,
      range: report.range!,
      unit: unit,
    );
    final maxCount = buckets.fold<int>(
      0,
      (max, bucket) => bucket.mortalityCount > max ? bucket.mortalityCount : max,
    );
    if (maxCount == 0) return _noChartData();

    // Whole-number Y axis: mortality is a bird count, so headroom and tick
    // spacing are rounded up to integers (maxY >= 2 here, interval >= 1).
    final maxY = (maxCount * 1.2).ceilToDouble();
    final interval = (maxY / 4).ceilToDouble();
    final labelStyle = AppTypography.label.copyWith(color: AppColors.inkMuted);

    return SizedBox(
      height: 180,
      width: double.infinity,
      child: LineChart(
        LineChartData(
          minX: 0,
          // A single bucket (daily period) would otherwise give a zero-width
          // X axis.
          maxX: buckets.length <= 1 ? 1 : (buckets.length - 1).toDouble(),
          minY: 0,
          maxY: maxY,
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
                interval: interval,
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
                  if (value != index.toDouble() ||
                      index < 0 ||
                      index >= buckets.length) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xs),
                    child: Text(
                      _bucketLabel(unit, buckets[index].start, index),
                      style: labelStyle,
                    ),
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
    );
  }
```

- [ ] **Step 6: Run the tests to verify they pass**

Run: `flutter test test/features/reports/presentation/reports_screen_test.dart`
Expected: the whole file PASSES, including the three new tests and the two edited ones. If `flutter analyze` (Step 7) or the test run reports an overflow in the chart's axis labels at the 800px-wide test viewport, reduce `reservedSize` rather than changing token values.

- [ ] **Step 7: Static checks and commit**

Run: `flutter analyze lib/features/reports lib/app/app_strings.dart test/features/reports`
Expected: no issues.

Run (Persian-literal guard): `grep -rnP "'[^']*[\x{0600}-\x{06FF}][^']*'" lib/features/*/presentation/`
Expected: no matches.

```bash
git add lib/app/app_strings.dart lib/features/reports/presentation/reports_screen.dart test/features/reports/presentation/reports_screen_test.dart
git commit -m "feat(reports): add mortality trend line chart to flock performance section

Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>"
```

---

### Task 3: Expense-by-category pie chart above the (uncapped) category list

**Files:**
- Modify: `lib/app/app_strings.dart`
- Modify: `lib/features/reports/presentation/reports_screen.dart` (`_expenseCategoryChart`; two file-level private helpers near the bottom, beside `_formatFcr`/`_todayDate`)
- Test: `test/features/reports/presentation/reports_screen_test.dart`

**Behavior being built:** inside the existing `reportsCategoryChartTitle` `ChartBlock` (one heading, not two), a `fl_chart` `PieChart` doughnut sits directly above the existing proportional bar list. Slices come from `capCategoriesForChart(categories: buildExpenseByCategory(...), otherLabel: AppStrings.reportsOtherCategoryLabel, maxSlices: <palette length>)`, coloured by index from `AppColors.chartSeries1..6`. The bar list below is unchanged in content — still every category, uncapped, exactly the amounts as today — but each row gains a small colour dot matching its slice, which doubles as the pie's legend without repeating any category name (so `find.text('دان')`-style assertions in existing tests keep finding one widget). Categories folded into the pie's "other" slice (index >= palette length - 1) share the last palette colour, and when folding happens a single extra legend row (`dot + 'سایر'`) is shown below the list to explain that shared colour. Empty categories still show `_noChartData()`. If every category amount is 0 the pie is skipped (it would have nothing to draw) and the list shows as it does today.

- [ ] **Step 1: Add the "other" label to `AppStrings`**

Directly below `reportsCategoryChartDescription` in `lib/app/app_strings.dart` add:

```dart
  static const reportsOtherCategoryLabel = 'سایر';
```

- [ ] **Step 2: Write the failing tests**

Add this import to the test file's import block (alphabetical), since the tests compare slice colours to design tokens:

```dart
import 'package:poultryfarm/app/design/tokens.dart';
```

Then add these tests inside `main()` after the Task 2 tests:

```dart
  testWidgets('expense category chart shows a pie above the full category list',
      (tester) async {
    final flock = _activeFlock();
    final state = ReportState(
      flock: flock,
      totalMortality: 1,
      financeSummary: const FinanceSummary(
        totalExpenses: MoneyRial(500),
        totalIncome: MoneyRial(0),
      ),
    );

    _widenViewportForFinanceSection(tester);
    await _pumpReports(
      tester,
      _controller(
        state,
        financeEntries: [
          _financeEntry(id: 'e1', category: 'دان', amount: 300),
          _financeEntry(id: 'e2', category: 'دارو', amount: 200),
        ],
      ),
    );

    expect(find.byType(PieChart), findsOneWidget);
    final sections = tester.widget<PieChart>(find.byType(PieChart)).data.sections;
    expect(sections.map((s) => s.value).toList(), [300, 200]);
    expect(sections.map((s) => s.color).toList(), [
      AppColors.chartSeries1,
      AppColors.chartSeries2,
    ]);

    // The list below keeps the exact per-category rows, one text per name,
    // and nothing is folded when there are <= 6 categories.
    expect(find.text('دان'), findsOneWidget);
    expect(find.text('دارو'), findsOneWidget);
    expect(find.text(AppStrings.reportsOtherCategoryLabel), findsNothing);

    // The pie is above the list: it ends before the first category row.
    final pieBottom = tester.getBottomLeft(find.byType(PieChart)).dy;
    final firstRowTop = tester.getTopLeft(find.text('دان')).dy;
    expect(pieBottom, lessThanOrEqualTo(firstRowTop));
  });

  testWidgets('with more than 6 categories the pie folds the tail into one '
      '"other" slice while the list keeps every category', (tester) async {
    final flock = _activeFlock();
    final state = ReportState(
      flock: flock,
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

    final sections = tester.widget<PieChart>(find.byType(PieChart)).data.sections;
    // 5 individually-coloured slices + 1 folded "other" slice (300+200+100).
    expect(sections.length, 6);
    expect(sections.last.value, 600);
    expect(sections.last.color, AppColors.chartSeries6);

    // The uncapped list still names all 8 categories, once each.
    for (final name in names) {
      expect(find.text(name), findsOneWidget);
    }
    // The shared "other" colour is explained by one legend row.
    expect(find.text(AppStrings.reportsOtherCategoryLabel), findsOneWidget);
  });

  testWidgets('expense category chart shows no pie and the no-data message '
      'when there are no expenses', (tester) async {
    final flock = _activeFlock();
    final state = ReportState(
      flock: flock,
      totalMortality: 1,
      financeSummary: const FinanceSummary(
        totalExpenses: MoneyRial(0),
        totalIncome: MoneyRial(1000),
      ),
    );

    _widenViewportForFinanceSection(tester);
    await _pumpReports(
      tester,
      _controller(
        state,
        financeEntries: [
          _financeEntry(
            id: 'e1',
            category: 'فروش',
            amount: 1000,
            direction: FinanceDirection.income,
          ),
        ],
      ),
    );

    expect(find.byType(PieChart), findsNothing);
    expect(
      find.descendant(
        of: find.ancestor(
          of: find.text(AppStrings.reportsCategoryChartTitle),
          matching: find.byType(ChartBlock),
        ),
        matching: find.text(AppStrings.reportsChartsNoDataMessage),
      ),
      findsOneWidget,
    );
    _expectCaptionedChart(
      AppStrings.reportsCategoryChartTitle,
      AppStrings.reportsCategoryChartDescription,
    );
  });
```

- [ ] **Step 3: Run the tests to verify they fail**

Run: `flutter test test/features/reports/presentation/reports_screen_test.dart --plain-name "expense category chart"`
Run: `flutter test test/features/reports/presentation/reports_screen_test.dart --plain-name "more than 6 categories"`
Expected: the first two new tests FAIL (`find.byType(PieChart)` finds nothing). The third (no pie / no-data) may already pass; that is fine — it locks the empty-state contract.

- [ ] **Step 4: Add the slice-colour helpers**

In `reports_screen.dart`, add at file level directly above `_formatFcr` (below the `ReportsScreen` classes):

```dart
/// The categorical palette for the expense pie — see the design spec's
/// "Color tokens" section. Its length is also the pie's slice cap
/// (`capCategoriesForChart`'s `maxSlices`), so a slice never lacks a colour.
const _chartSeriesPalette = <Color>[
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
/// assigned that same last colour.
Color _sliceColor(int index) => _chartSeriesPalette[
  index < _chartSeriesPalette.length ? index : _chartSeriesPalette.length - 1
];
```

- [ ] **Step 5: Rewrite `_expenseCategoryChart`**

Replace the whole `_expenseCategoryChart` method (and update its doc comment) with:

```dart
  /// A doughnut pie of expense share by category (capped to the palette size,
  /// the tail folded into one "other" slice) above a sorted horizontal bar list
  /// of exact amounts for *every* category. The list stays a plain proportional
  /// bar rather than an [fl_chart] widget, since category names are free-text
  /// farmer input and a rotated/mirrored bar-chart axis would complicate RTL
  /// label layout for no real benefit; each row's colour dot ties it to its pie
  /// slice, so the pie needs no separate legend of repeated names.
  Widget _expenseCategoryChart(ReportState report) {
    final categories = buildExpenseByCategory(report.financeEntries);
    if (categories.isEmpty) return _noChartData();

    final slices = capCategoriesForChart(
      categories: categories,
      otherLabel: AppStrings.reportsOtherCategoryLabel,
      maxSlices: _chartSeriesPalette.length,
    );
    final totalAmount = categories.fold<int>(
      0,
      (total, category) => total + category.amountRial,
    );
    final maxAmount = categories.first.amountRial;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (totalAmount > 0) ...[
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
                      color: _sliceColor(i),
                      radius: 36,
                      showTitle: false,
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        for (var i = 0; i < categories.length; i++) ...[
          Row(
            children: [
              _legendDot(_sliceColor(i)),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  categories[i].category,
                  style: AppTypography.label.copyWith(color: AppColors.ink),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          SizedBox(
            height: 8,
            child: Stack(
              children: [
                Container(
                  width: double.infinity,
                  height: 8,
                  decoration: BoxDecoration(
                    color: AppColors.rule,
                    borderRadius: BorderRadius.circular(AppSpacing.radius),
                  ),
                ),
                FractionallySizedBox(
                  alignment: AlignmentDirectional.centerStart,
                  widthFactor: maxAmount == 0
                      ? 0
                      : categories[i].amountRial / maxAmount,
                  child: Container(
                    height: 8,
                    decoration: BoxDecoration(
                      color: AppColors.amber,
                      borderRadius: BorderRadius.circular(AppSpacing.radius),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            formatMoney(
              MoneyRial(categories[i].amountRial),
              widget.currencyUnit,
            ),
            style: AppTypography.label.copyWith(color: AppColors.inkMuted),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        // Only when the pie folded categories together: explain the shared
        // colour of every list row from the palette's last index onward.
        if (totalAmount > 0 && slices.length < categories.length)
          Row(
            children: [
              _legendDot(_sliceColor(_chartSeriesPalette.length - 1)),
              const SizedBox(width: AppSpacing.xs),
              Text(
                AppStrings.reportsOtherCategoryLabel,
                style: AppTypography.label.copyWith(color: AppColors.inkMuted),
              ),
            ],
          ),
      ],
    );
  }
```

Notes for the implementer: (1) the category amount bars keep `AppColors.amber` fill exactly as before — only the leading dot and name row changed; (2) `_legendDot` is the existing 10px dot helper already on this class; (3) if `flutter analyze` flags `prefer_const_constructors` on `PieTouchData`, leave it non-const — in the installed `fl_chart` its constructor is not `const`.

- [ ] **Step 6: Run the tests to verify they pass**

Run: `flutter test test/features/reports/presentation/reports_screen_test.dart`
Expected: the whole file PASSES. Pay particular attention to the pre-existing assertions `find.text('دان')` `findsOneWidget` / `findsNWidgets(2)` (daily period) and `findsNothing` after stepping back a day — they must still pass unchanged, which proves the pie adds no duplicate category-name text.

- [ ] **Step 7: Static checks and commit**

Run: `flutter analyze lib/features/reports lib/app/app_strings.dart test/features/reports`
Expected: no issues.

Run: `grep -rnP "'[^']*[\x{0600}-\x{06FF}][^']*'" lib/features/*/presentation/`
Expected: no matches.

```bash
git add lib/app/app_strings.dart lib/features/reports/presentation/reports_screen.dart test/features/reports/presentation/reports_screen_test.dart
git commit -m "feat(reports): add expense-by-category pie chart above category list

Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>"
```

---

### Task 4: Phase verification

**Files:** none (verification only).

- [ ] **Step 1: Run static analysis**

Run: `flutter analyze`
Expected: no errors or warnings introduced by this phase.

- [ ] **Step 2: Run the full test suite**

Run: `flutter test`
Expected: all tests pass, including:
- `test/features/reports/presentation/reports_screen_test.dart` (extended in Tasks 1-3: captions via `ChartBlock`, mortality `LineChart`, category `PieChart` with cap/fold behaviour, no-data states)
- `test/app/design/chart_block_test.dart` and `test/app/design/contrast_test.dart` (Phase 1, unchanged)
- `test/features/reports/domain/report_chart_data_test.dart` and `test/features/reports/application/report_controller_test.dart` (Phase 2, unchanged)
- `test/features/reports/application/report_pdf_service_test.dart` (unchanged — the PDF still has no charts until Phase 4)
- `test/integration_full_v1_flow_test.dart` (cross-feature acceptance; this phase only touched presentation, but re-confirm it still passes per `CLAUDE.md`)

If the test runner appears to hang (no output for minutes), see `KNOWN_ISSUES.md` — it indicates a real Drift `.watch()` stream was combined with `testWidgets`; this phase adds no such combination (the screen tests use `Stream.value` fakes).

No `dart run build_runner build` is needed — no table or DAO changes.

- [ ] **Step 3: Confirm the Persian-literal rule still holds**

Run: `grep -rnP "'[^']*[\x{0600}-\x{06FF}][^']*'" lib/features/*/presentation/`
Expected: no matches.

- [ ] **Step 4: Confirm Phase 3's scope is fully landed**

Verify, by reading the files directly:
- `lib/app/app_strings.dart` — has `reportsTrendChartDescription`, `reportsMortalityTrendChartTitle`, `reportsMortalityTrendChartDescription`, `reportsCategoryChartDescription`, `reportsOtherCategoryLabel`.
- `lib/features/reports/presentation/reports_screen.dart` — exactly three `ChartBlock` uses (mortality in the flock performance section; trend and category in the finance section), no remaining bare `Text(AppStrings.reports…ChartTitle, style: AppTypography.label)` above a chart; `_mortalityTrendChart` uses `buildMortalityTrend` + `report.dailyLogs`; `_expenseCategoryChart` uses `capCategoriesForChart` and still lists every category.
- No file under `lib/features/reports/application/` or `lib/features/reports/domain/` changed in this phase (`git diff --stat <phase-start>..HEAD -- lib/features/reports/application lib/features/reports/domain` is empty).

- [ ] **Step 5 (optional, device/visual): eyeball the screen**

If an emulator or device is available: `flutter run`, open Reports with an active flock that has daily logs with non-zero mortality and several expense categories, and confirm in each period (daily/weekly/monthly/yearly) that the line chart axis labels do not collide, the pie slice colours match the dots beside each category row, and every chart's caption reads sensibly in RTL. This is not covered by `flutter test`; record any layout issue as a follow-up rather than altering design tokens.

No commit needed for this task — it verifies work already committed in Tasks 1-3. If any check fails, fix it under the task it belongs to and re-run this task's steps.
