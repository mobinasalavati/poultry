# Reports Chart Variety — Phase 1: Design-System Foundation for Charts Implementation Plan

> phased-delivery: stage=phase-plan phase=1 roadmap=docs/superpowers/plans/2026-09-23-reports-chart-variety-roadmap.md planning_baseline=09de9f638ad3057c2ae19251d217d89967f46fb0 status=complete

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add the shared `ChartBlock` caption component and six new `chartSeries1..6` categorical colour tokens to the app's design system, each contrast-verified against `AppColors.paper`, so every chart added in later phases has a consistent title/chart/description shell and an approved palette to draw from.

**Architecture:** `lib/app/design/chart_block.dart` is a new flat `StatelessWidget` — no `Card`, no elevation, no border — following the same "no ad hoc card containers" pattern already established by `lib/app/design/section.dart`. `lib/app/design/tokens.dart`'s existing `abstract final class AppColors` gains six new `static const Color` fields, each a distinct muted warm/paper-family hue (not a saturated primary) with a WCAG contrast ratio of at least 4.5:1 against `AppColors.paper` (`0xFFFAF7F0`), verified below with the exact relative-luminance math the existing `test/app/design/contrast_test.dart` uses. Tests are added as `test/app/design/chart_block_test.dart` (mirroring `test/app/design/section_test.dart`'s structure) and as new cases appended to the existing `test/app/design/contrast_test.dart`.

**Tech Stack:** Flutter, `flutter_test`.

---

## Colour values for this phase

These six hex values were chosen and contrast-checked against `AppColors.paper` (`0xFFFAF7F0`, relative luminance ≈ 0.9313) using the WCAG 2.x formula `(L_lighter + 0.05) / (L_darker + 0.05)` — the same formula `test/app/design/contrast_test.dart`'s `_contrastRatio` helper implements via `Color.computeLuminance()`. All six clear the required 4.5:1 minimum with margin, and are hue-distinct from each other and from the existing `pine` (`0xFF2D6A4F`), `rust` (`0xFF9B1C1C`), `amber` (`0xFFF2B705`), and `amberDeep` (`0xFFD9A100`) tokens:

| Token | Hex | Hue | Contrast vs. `paper` |
|---|---|---|---|
| `chartSeries1` | `0xFFB2532D` | muted terracotta/clay | 4.71 |
| `chartSeries2` | `0xFF7E6415` | muted ochre/gold | 5.28 |
| `chartSeries3` | `0xFF5F6B1F` | muted olive | 5.44 |
| `chartSeries4` | `0xFF3F5C73` | muted slate blue | 6.56 |
| `chartSeries5` | `0xFF7A4A6B` | muted plum/mauve | 6.50 |
| `chartSeries6` | `0xFF6E4A2E` | muted umber/brown | 7.32 |

---

### Task 1: `chartSeries1..6` colour tokens on `AppColors` + contrast tests

**Files:**
- Modify: `lib/app/design/tokens.dart:36-39` (end of the `AppColors` class, right after the `onAmber` field)
- Modify: `test/app/design/contrast_test.dart:38-42` (end of `main()`, right after the existing `rust` test)

- [ ] **Step 1: Write the six failing contrast tests**

Edit `test/app/design/contrast_test.dart`, inserting six new `test(...)` blocks immediately after the existing `'rust on paper meets the 4.5:1 minimum'` test (currently lines 38-41) and before the closing `});` of `main()` (currently line 42):

```dart
  test('rust on paper meets the 4.5:1 minimum', () {
    final ratio = _contrastRatio(AppColors.rust, AppColors.paper);
    expect(ratio, greaterThanOrEqualTo(4.5));
  });

  test('chartSeries1 on paper meets the 4.5:1 minimum', () {
    final ratio = _contrastRatio(AppColors.chartSeries1, AppColors.paper);
    expect(ratio, greaterThanOrEqualTo(4.5));
  });

  test('chartSeries2 on paper meets the 4.5:1 minimum', () {
    final ratio = _contrastRatio(AppColors.chartSeries2, AppColors.paper);
    expect(ratio, greaterThanOrEqualTo(4.5));
  });

  test('chartSeries3 on paper meets the 4.5:1 minimum', () {
    final ratio = _contrastRatio(AppColors.chartSeries3, AppColors.paper);
    expect(ratio, greaterThanOrEqualTo(4.5));
  });

  test('chartSeries4 on paper meets the 4.5:1 minimum', () {
    final ratio = _contrastRatio(AppColors.chartSeries4, AppColors.paper);
    expect(ratio, greaterThanOrEqualTo(4.5));
  });

  test('chartSeries5 on paper meets the 4.5:1 minimum', () {
    final ratio = _contrastRatio(AppColors.chartSeries5, AppColors.paper);
    expect(ratio, greaterThanOrEqualTo(4.5));
  });

  test('chartSeries6 on paper meets the 4.5:1 minimum', () {
    final ratio = _contrastRatio(AppColors.chartSeries6, AppColors.paper);
    expect(ratio, greaterThanOrEqualTo(4.5));
  });
}
```

(The final `}` above is the existing closing brace of `main()` — do not duplicate it.)

- [ ] **Step 2: Run the tests to verify they fail**

Run: `flutter test test/app/design/contrast_test.dart`
Expected: FAIL to compile, with errors like `Error: The getter 'chartSeries1' isn't defined for the type 'AppColors'` for each of the six new tokens (they don't exist yet on `AppColors`).

- [ ] **Step 3: Add the six colour tokens to `AppColors`**

Edit `lib/app/design/tokens.dart`, inserting the following immediately after the `onAmber` field (currently lines 36-38) and before the closing `}` of `AppColors` (currently line 39):

```dart
  /// Text on [amber] / [amberDeep]. Bright yellow fails contrast with white
  /// text (~1.8:1), so this is dark ink instead (~11.5:1 against [amber]).
  static const onAmber = Color(0xFF17140F);

  /// Chart series 1 of 6 — muted terracotta/clay. Categorical fill for chart
  /// series only (e.g. pie-slice colours); not a semantic positive/negative
  /// colour like [pine]/[rust]. ~4.7:1 contrast against [paper].
  static const chartSeries1 = Color(0xFFB2532D);

  /// Chart series 2 of 6 — muted ochre/gold. ~5.3:1 contrast against [paper].
  static const chartSeries2 = Color(0xFF7E6415);

  /// Chart series 3 of 6 — muted olive. ~5.4:1 contrast against [paper].
  static const chartSeries3 = Color(0xFF5F6B1F);

  /// Chart series 4 of 6 — muted slate blue. ~6.6:1 contrast against
  /// [paper].
  static const chartSeries4 = Color(0xFF3F5C73);

  /// Chart series 5 of 6 — muted plum/mauve. ~6.5:1 contrast against
  /// [paper].
  static const chartSeries5 = Color(0xFF7A4A6B);

  /// Chart series 6 of 6 — muted umber/brown. ~7.3:1 contrast against
  /// [paper].
  static const chartSeries6 = Color(0xFF6E4A2E);
}
```

(The final `}` above is the existing closing brace of `AppColors` — do not duplicate it.)

- [ ] **Step 4: Run the tests to verify they pass**

Run: `flutter test test/app/design/contrast_test.dart`
Expected: PASS — all 11 tests (5 existing + 6 new) green.

- [ ] **Step 5: Commit**

```bash
git add lib/app/design/tokens.dart test/app/design/contrast_test.dart
git commit -m "feat(design): add chartSeries1-6 categorical colour tokens"
```

---

### Task 2: `ChartBlock` shared caption component + widget tests

**Files:**
- Create: `lib/app/design/chart_block.dart`
- Test: `test/app/design/chart_block_test.dart`

- [ ] **Step 1: Write the failing widget tests**

Create `test/app/design/chart_block_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/design/chart_block.dart';
import 'package:poultryfarm/app/design/tokens.dart';

Widget _wrap(Widget child) {
  return Directionality(
    textDirection: TextDirection.rtl,
    child: Material(child: child),
  );
}

void main() {
  group('ChartBlock', () {
    testWidgets('renders title, chart, and description in order', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          const ChartBlock(
            title: 'روند تلفات',
            description: 'توضیح نمودار',
            chart: SizedBox(key: Key('chart'), height: 100, width: 100),
          ),
        ),
      );

      expect(find.text('روند تلفات'), findsOneWidget);
      expect(find.byKey(const Key('chart')), findsOneWidget);
      expect(find.text('توضیح نمودار'), findsOneWidget);

      final titleY = tester.getTopLeft(find.text('روند تلفات')).dy;
      final chartY = tester.getTopLeft(find.byKey(const Key('chart'))).dy;
      final descriptionY = tester.getTopLeft(find.text('توضیح نمودار')).dy;
      expect(titleY, lessThan(chartY));
      expect(chartY, lessThan(descriptionY));
    });

    testWidgets('draws no card/elevated surface (flat)', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const ChartBlock(
            title: 'عنوان',
            description: 'توضیح',
            chart: SizedBox(height: 50, width: 50),
          ),
        ),
      );

      expect(find.byType(Card), findsNothing);
    });

    testWidgets(
      'title uses AppTypography.label and description uses '
      'AppTypography.body with inkMuted colour',
      (tester) async {
        await tester.pumpWidget(
          _wrap(
            const ChartBlock(
              title: 'عنوان',
              description: 'توضیح',
              chart: SizedBox(height: 50, width: 50),
            ),
          ),
        );

        final titleWidget = tester.widget<Text>(find.text('عنوان'));
        expect(titleWidget.style, AppTypography.label);

        final descriptionWidget = tester.widget<Text>(find.text('توضیح'));
        expect(
          descriptionWidget.style,
          AppTypography.body.copyWith(color: AppColors.inkMuted),
        );
      },
    );
  });
}
```

- [ ] **Step 2: Run the tests to verify they fail**

Run: `flutter test test/app/design/chart_block_test.dart`
Expected: FAIL to compile, with an error like `Error: Error when reading 'lib/app/design/chart_block.dart': No such file or directory` / `Undefined class 'ChartBlock'` (the file and class don't exist yet).

- [ ] **Step 3: Create the `ChartBlock` component**

Create `lib/app/design/chart_block.dart`:

```dart
import 'package:flutter/material.dart';

import 'tokens.dart';

/// A title/chart/description shell — the design system's shared wrapper for
/// every chart in the app. No [Card], no elevation, and no background
/// change from the surrounding [AppColors.paper], matching [Section]'s
/// "flat, no ad hoc card containers" rule: a chart is visually part of the
/// surrounding surface, not a boxed widget floating on it. The trailing
/// [description] is a short, plain-language caption explaining what the
/// chart shows — every chart spot using [ChartBlock] gets one structurally,
/// rather than captions being optional per call site.
final class ChartBlock extends StatelessWidget {
  const ChartBlock({
    required this.title,
    required this.description,
    required this.chart,
    super.key,
  });

  /// The chart's short heading, rendered with [AppTypography.label].
  final String title;

  /// A short, plain-language explanation of what the chart shows, rendered
  /// below [chart] with [AppTypography.body] in [AppColors.inkMuted].
  final String description;

  /// The chart widget itself (e.g. an `fl_chart` `BarChart`/`LineChart`/
  /// `PieChart`), rendered between [title] and [description].
  final Widget chart;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(title, style: AppTypography.label),
        const SizedBox(height: AppSpacing.sm),
        chart,
        const SizedBox(height: AppSpacing.sm),
        Text(
          description,
          style: AppTypography.body.copyWith(color: AppColors.inkMuted),
        ),
      ],
    );
  }
}
```

- [ ] **Step 4: Run the tests to verify they pass**

Run: `flutter test test/app/design/chart_block_test.dart`
Expected: PASS — all 3 tests green.

- [ ] **Step 5: Commit**

```bash
git add lib/app/design/chart_block.dart test/app/design/chart_block_test.dart
git commit -m "feat(design): add ChartBlock shared chart caption component"
```

---

### Task 3: Phase verification

**Files:** none (verification only, no code changes)

- [ ] **Step 1: Run static analysis**

Run: `flutter analyze`
Expected: `No issues found!` (or only pre-existing issues unrelated to `lib/app/design/tokens.dart` / `lib/app/design/chart_block.dart`).

- [ ] **Step 2: Run the full design-system test directory**

Run: `flutter test test/app/design/`
Expected: PASS — every test in `test/app/design/` green, including the new `chart_block_test.dart` and the extended `contrast_test.dart`.

- [ ] **Step 3: Run the full test suite**

Run: `flutter test`
Expected: PASS — no regressions introduced by the additive changes in Task 1 and Task 2 (both are purely additive: new tokens, new file — nothing existing was modified in a way that changes behavior).
