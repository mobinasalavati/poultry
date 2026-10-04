# Reports Chart Variety — Phase 2: Chart Data Layer Implementation Plan

> phased-delivery: stage=phase-plan phase=2 roadmap=docs/superpowers/plans/2026-09-23-reports-chart-variety-roadmap.md planning_baseline=bd1b0ab0faf47b579447f6ce48082943506e18a1 status=complete

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Extend the reports domain layer with pure, testable chart data functions — mortality-trend bucketing and category-slice capping — and expose period-scoped daily logs on `ReportState`, so Phase 3 (on-screen charts) and Phase 4 (PDF export) can share one source of computed chart data instead of each recomputing it.

**Architecture:** All new logic lives in the existing `lib/features/reports/domain/report_chart_data.dart` (pure functions, no Flutter/Drift imports) alongside the existing `buildFinanceTrend`/`buildExpenseByCategory`, reusing that file's private `_bucketStarts`/`_bucketIndex` helpers rather than duplicating bucketing math. `ReportState` (in `report_models.dart`) gains a `dailyLogs` field populated from `ReportController`'s already-computed `scoped` list, mirroring exactly how `financeEntries` was wired in a prior phase. `DailyLog` gains value equality (mirroring `FinancialEntry`'s existing pattern) as a prerequisite, so `ReportState`'s `Stream.distinct()` continues to correctly dedup consecutive identical emissions once `dailyLogs` participates in `ReportState.==`.

**Tech Stack:** Flutter/Dart, `package:test` / `flutter_test` (plain `test()`, no widget pumping — this phase touches only pure domain functions and a controller already covered by hand-written fakes), no Drift schema changes (no `build_runner` regeneration needed this phase).

---

## Context for the engineer

- This plan only touches four files plus their tests: `lib/features/daily_logs/domain/daily_log_models.dart`, `lib/features/reports/domain/report_chart_data.dart`, `lib/features/reports/domain/report_models.dart`, `lib/features/reports/application/report_controller.dart`.
- Do **not** add any new `testWidgets` test, and do not wire a `testWidgets` test to a real (non-fake) Drift repository with an open `.watch()` stream — see `KNOWN_ISSUES.md`: that combination hangs the test runner for the full 10-minute timeout. Every test added in this phase is a plain `test()`, either exercising a pure function directly or `ReportController` through the existing hand-written fakes (`_FakeFlockRepository`, `_FakeDailyLogRepository`, `_FakeFinanceRepository`) already in `test/features/reports/application/report_controller_test.dart`. Two of that file's *existing* tests use real Drift repositories, but as plain `test()` (never `testWidgets`) — do not change that.
- No `AppStrings` entries, no UI, no PDF export code in this phase — that's Phases 3 and 4. Do not add Persian string literals anywhere under `lib/features/*/presentation/` (there's nothing to touch there this phase, but if a step ever appears to require one, stop — that means the task has drifted out of Phase 2's scope).
- Money is untouched here (no `MoneyRial` values are introduced by this phase's new code — mortality counts are plain `int`, and `capCategoriesForChart` only re-sums existing `CategoryAmount.amountRial` values it's handed).

---

### Task 1: `DailyLog` value equality (prerequisite)

**Why first:** `ReportState.dailyLogs` (Task 4) needs `DailyLog.==` to exist so `ReportState`'s `Stream.distinct()` correctly collapses consecutive identical emissions, exactly as it already does for `financeEntries` via `FinancialEntry.==`. Without this, `ReportState`'s equality would still compile (list equality falls back to identity per-element) but would silently defeat dedup for every re-emission — get this in before anything depends on it.

**Files:**
- Modify: `lib/features/daily_logs/domain/daily_log_models.dart`
- Test: `test/features/daily_logs/domain/daily_log_models_test.dart` (new file)

- [ ] **Step 1: Write the failing test**

Create `test/features/daily_logs/domain/daily_log_models_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/features/daily_logs/domain/daily_log_models.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';

void main() {
  group('DailyLog equality', () {
    test('two logs with identical field values are equal and hash equal', () {
      final a = DailyLog(
        flockId: const FlockId('flock-1'),
        date: DateTime.utc(2026, 1, 10),
        mortalityCount: 3,
        feedKg: 12.5,
        waterLiters: 20,
        temperatureCelsius: 24.5,
        liveWeightGainKg: 1.2,
      );
      final b = DailyLog(
        flockId: const FlockId('flock-1'),
        date: DateTime.utc(2026, 1, 10),
        mortalityCount: 3,
        feedKg: 12.5,
        waterLiters: 20,
        temperatureCelsius: 24.5,
        liveWeightGainKg: 1.2,
      );

      expect(a, b);
      expect(a.hashCode, b.hashCode);
    });

    test('logs with nullable fields left unset are equal', () {
      final a = DailyLog(
        flockId: const FlockId('flock-1'),
        date: DateTime.utc(2026, 1, 10),
        mortalityCount: 0,
        feedKg: 10,
        waterLiters: 15,
      );
      final b = DailyLog(
        flockId: const FlockId('flock-1'),
        date: DateTime.utc(2026, 1, 10),
        mortalityCount: 0,
        feedKg: 10,
        waterLiters: 15,
      );

      expect(a, b);
      expect(a.hashCode, b.hashCode);
    });

    test('a difference in any single field makes logs unequal', () {
      final base = DailyLog(
        flockId: const FlockId('flock-1'),
        date: DateTime.utc(2026, 1, 10),
        mortalityCount: 3,
        feedKg: 12.5,
        waterLiters: 20,
        temperatureCelsius: 24.5,
        liveWeightGainKg: 1.2,
      );

      expect(
        base,
        isNot(
          DailyLog(
            flockId: const FlockId('flock-2'),
            date: base.date,
            mortalityCount: base.mortalityCount,
            feedKg: base.feedKg,
            waterLiters: base.waterLiters,
            temperatureCelsius: base.temperatureCelsius,
            liveWeightGainKg: base.liveWeightGainKg,
          ),
        ),
      );
      expect(
        base,
        isNot(
          DailyLog(
            flockId: base.flockId,
            date: DateTime.utc(2026, 1, 11),
            mortalityCount: base.mortalityCount,
            feedKg: base.feedKg,
            waterLiters: base.waterLiters,
            temperatureCelsius: base.temperatureCelsius,
            liveWeightGainKg: base.liveWeightGainKg,
          ),
        ),
      );
      expect(
        base,
        isNot(
          DailyLog(
            flockId: base.flockId,
            date: base.date,
            mortalityCount: 9,
            feedKg: base.feedKg,
            waterLiters: base.waterLiters,
            temperatureCelsius: base.temperatureCelsius,
            liveWeightGainKg: base.liveWeightGainKg,
          ),
        ),
      );
      expect(
        base,
        isNot(
          DailyLog(
            flockId: base.flockId,
            date: base.date,
            mortalityCount: base.mortalityCount,
            feedKg: 99,
            waterLiters: base.waterLiters,
            temperatureCelsius: base.temperatureCelsius,
            liveWeightGainKg: base.liveWeightGainKg,
          ),
        ),
      );
      expect(
        base,
        isNot(
          DailyLog(
            flockId: base.flockId,
            date: base.date,
            mortalityCount: base.mortalityCount,
            feedKg: base.feedKg,
            waterLiters: 99,
            temperatureCelsius: base.temperatureCelsius,
            liveWeightGainKg: base.liveWeightGainKg,
          ),
        ),
      );
      expect(
        base,
        isNot(
          DailyLog(
            flockId: base.flockId,
            date: base.date,
            mortalityCount: base.mortalityCount,
            feedKg: base.feedKg,
            waterLiters: base.waterLiters,
            temperatureCelsius: 30,
            liveWeightGainKg: base.liveWeightGainKg,
          ),
        ),
      );
      expect(
        base,
        isNot(
          DailyLog(
            flockId: base.flockId,
            date: base.date,
            mortalityCount: base.mortalityCount,
            feedKg: base.feedKg,
            waterLiters: base.waterLiters,
            temperatureCelsius: base.temperatureCelsius,
            liveWeightGainKg: 9,
          ),
        ),
      );
    });
  });
}
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `flutter test test/features/daily_logs/domain/daily_log_models_test.dart`
Expected: FAIL — `expect(a, b)` fails because `DailyLog` currently has no `operator==` override (identity equality only), so `a != b` even though every field matches.

- [ ] **Step 3: Add value equality to `DailyLog`**

In `lib/features/daily_logs/domain/daily_log_models.dart`, replace the `DailyLog` class (currently lines 23-41) with:

```dart
final class DailyLog {
  const DailyLog({
    required this.flockId,
    required this.date,
    required this.mortalityCount,
    required this.feedKg,
    required this.waterLiters,
    this.temperatureCelsius,
    this.liveWeightGainKg,
  });

  final FlockId flockId;
  final DateTime date;
  final int mortalityCount;
  final double feedKg;
  final double waterLiters;
  final double? temperatureCelsius;
  final double? liveWeightGainKg;

  @override
  bool operator ==(Object other) =>
      other is DailyLog &&
      other.flockId == flockId &&
      other.date == date &&
      other.mortalityCount == mortalityCount &&
      other.feedKg == feedKg &&
      other.waterLiters == waterLiters &&
      other.temperatureCelsius == temperatureCelsius &&
      other.liveWeightGainKg == liveWeightGainKg;

  @override
  int get hashCode => Object.hash(
        flockId,
        date,
        mortalityCount,
        feedKg,
        waterLiters,
        temperatureCelsius,
        liveWeightGainKg,
      );
}
```

Leave `DailyLogDraft` (lines 3-21) untouched — it has no equality requirement.

- [ ] **Step 4: Run the test to verify it passes**

Run: `flutter test test/features/daily_logs/domain/daily_log_models_test.dart`
Expected: PASS (3 tests).

- [ ] **Step 5: Commit**

```bash
git add lib/features/daily_logs/domain/daily_log_models.dart test/features/daily_logs/domain/daily_log_models_test.dart
git commit -m "feat(daily-logs): add value equality to DailyLog"
```

---

### Task 2: `MortalityTrendBucket` + `buildMortalityTrend`

**Files:**
- Modify: `lib/features/reports/domain/report_chart_data.dart`
- Test: `test/features/reports/domain/report_chart_data_test.dart`

- [ ] **Step 1: Write the failing tests**

In `test/features/reports/domain/report_chart_data_test.dart`, add this import alongside the existing ones at the top of the file:

```dart
import 'package:poultryfarm/features/daily_logs/domain/daily_log_models.dart';
```

Then add a new `group('buildMortalityTrend', ...)` immediately after the existing `group('buildFinanceTrend', ...)` block (i.e. right before `group('buildExpenseByCategory', ...)`, currently starting at line 135):

```dart
  group('buildMortalityTrend', () {
    test('buckets a weekly range into one point per day', () {
      final range = ReportRange(
        start: DateTime(2026, 3, 2),
        end: DateTime(2026, 3, 9),
      );
      final buckets = buildMortalityTrend(
        logs: [
          _log(DateTime(2026, 3, 2), mortalityCount: 4),
          _log(DateTime(2026, 3, 4), mortalityCount: 2),
          // Same day as the first entry: totals must accumulate, not overwrite.
          _log(DateTime(2026, 3, 2), mortalityCount: 1),
        ],
        range: range,
        unit: ChartBucketUnit.day,
      );

      expect(buckets, hasLength(7));
      expect(buckets[0].mortalityCount, 5);
      expect(buckets[2].mortalityCount, 2);
      expect(buckets.skip(3).every((b) => b.mortalityCount == 0), isTrue);
    });

    test('buckets a monthly range into one point per week', () {
      final range = ReportRange(
        start: DateTime(2026, 3),
        end: DateTime(2026, 4),
      );
      final buckets = buildMortalityTrend(
        logs: [
          _log(DateTime(2026, 3, 1), mortalityCount: 3),
          // Eight days later: the second week bucket.
          _log(DateTime(2026, 3, 9), mortalityCount: 6),
        ],
        range: range,
        unit: ChartBucketUnit.week,
      );

      expect(buckets, hasLength(5));
      expect(buckets[0].mortalityCount, 3);
      expect(buckets[1].mortalityCount, 6);
    });

    test('buckets a yearly range into one point per month', () {
      final range = ReportRange(start: DateTime(2026), end: DateTime(2027));
      final buckets = buildMortalityTrend(
        logs: [
          _log(DateTime(2026, 1, 15), mortalityCount: 2),
          _log(DateTime(2026, 6, 3), mortalityCount: 7),
        ],
        range: range,
        unit: ChartBucketUnit.month,
      );

      expect(buckets, hasLength(12));
      expect(buckets[0].mortalityCount, 2);
      expect(buckets[5].mortalityCount, 7);
    });

    test('ignores logs outside the range', () {
      final range = ReportRange(
        start: DateTime(2026, 3),
        end: DateTime(2026, 4),
      );
      final buckets = buildMortalityTrend(
        logs: [_log(DateTime(2026, 5, 1), mortalityCount: 9)],
        range: range,
        unit: ChartBucketUnit.week,
      );

      expect(buckets.every((b) => b.mortalityCount == 0), isTrue);
    });
  });
```

Add the fixture helper next to the existing `_entry` helper at the bottom of the file (after the closing `}` of `main()`, alongside `FinancialEntry _entry(...)`):

```dart
DailyLog _log(DateTime date, {required int mortalityCount}) => DailyLog(
  flockId: const FlockId('flock-1'),
  date: date,
  mortalityCount: mortalityCount,
  feedKg: 0,
  waterLiters: 0,
);
```

- [ ] **Step 2: Run the tests to verify they fail**

Run: `flutter test test/features/reports/domain/report_chart_data_test.dart`
Expected: FAIL to compile — `buildMortalityTrend` and `MortalityTrendBucket` don't exist yet.

- [ ] **Step 3: Implement `MortalityTrendBucket` and `buildMortalityTrend`**

In `lib/features/reports/domain/report_chart_data.dart`, add this import at the top (alongside the existing `finance_models.dart`/`report_models.dart` imports):

```dart
import '../../daily_logs/domain/daily_log_models.dart';
```

Then insert the following immediately after `buildFinanceTrend`'s closing `}` (i.e. right after line 65, before the `_bucketStarts` helper):

```dart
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
/// [_bucketStarts]/[_bucketIndex] helpers below, so the mortality trend chart
/// stays aligned with the finance trend chart for the same period.
List<MortalityTrendBucket> buildMortalityTrend({
  required List<DailyLog> logs,
  required ReportRange range,
  required ChartBucketUnit unit,
}) {
  final starts = _bucketStarts(range, unit);
  final mortality = List<int>.filled(starts.length, 0);
  for (final log in logs) {
    final localDate = log.date.toLocal();
    final index = _bucketIndex(localDate, range, unit);
    if (index < 0 || index >= starts.length) continue;
    mortality[index] += log.mortalityCount;
  }
  return [
    for (var i = 0; i < starts.length; i++)
      MortalityTrendBucket(start: starts[i], mortalityCount: mortality[i]),
  ];
}
```

(`_bucketStarts` and `_bucketIndex` stay exactly as they are — this function only calls them, it doesn't need to change them.)

- [ ] **Step 4: Run the tests to verify they pass**

Run: `flutter test test/features/reports/domain/report_chart_data_test.dart`
Expected: PASS (all `buildFinanceTrend` tests still pass, plus the 4 new `buildMortalityTrend` tests).

- [ ] **Step 5: Commit**

```bash
git add lib/features/reports/domain/report_chart_data.dart test/features/reports/domain/report_chart_data_test.dart
git commit -m "feat(reports): add buildMortalityTrend bucketing"
```

---

### Task 3: `capCategoriesForChart`

**Files:**
- Modify: `lib/features/reports/domain/report_chart_data.dart`
- Test: `test/features/reports/domain/report_chart_data_test.dart`

- [ ] **Step 1: Write the failing tests**

In `test/features/reports/domain/report_chart_data_test.dart`, add a new `group('capCategoriesForChart', ...)` immediately after the existing `group('buildExpenseByCategory', ...)` block (right before the closing `}` of `main()`):

```dart
  group('capCategoriesForChart', () {
    test('returns categories unchanged when under maxSlices', () {
      final categories = [_category('دان', 500), _category('دارو', 300)];

      final result = capCategoriesForChart(
        categories: categories,
        otherLabel: 'سایر',
      );

      expect(result, categories);
    });

    test('returns categories unchanged when exactly at maxSlices', () {
      final categories = [
        _category('a', 600),
        _category('b', 500),
        _category('c', 400),
        _category('d', 300),
        _category('e', 200),
        _category('f', 100),
      ];

      final result = capCategoriesForChart(
        categories: categories,
        otherLabel: 'سایر',
        maxSlices: 6,
      );

      expect(result, categories);
    });

    test('folds everything past maxSlices - 1 into one "other" slice', () {
      final categories = [
        _category('a', 600),
        _category('b', 500),
        _category('c', 400),
        _category('d', 300),
        _category('e', 200),
        _category('f', 100),
        _category('g', 50),
      ];

      final result = capCategoriesForChart(
        categories: categories,
        otherLabel: 'سایر',
        maxSlices: 6,
      );

      expect(result, hasLength(6));
      expect(result.take(5).toList(), categories.take(5).toList());
      expect(result[5].category, 'سایر');
      expect(result[5].amountRial, 150); // 100 (f) + 50 (g)
    });

    test('returns an empty list unchanged', () {
      final result = capCategoriesForChart(
        categories: const [],
        otherLabel: 'سایر',
      );

      expect(result, isEmpty);
    });
  });
```

Add the fixture helper next to `_entry` at the bottom of the file:

```dart
CategoryAmount _category(String name, int amountRial) =>
    CategoryAmount(category: name, amountRial: amountRial);
```

- [ ] **Step 2: Run the tests to verify they fail**

Run: `flutter test test/features/reports/domain/report_chart_data_test.dart`
Expected: FAIL to compile — `capCategoriesForChart` doesn't exist yet.

- [ ] **Step 3: Implement `capCategoriesForChart`**

In `lib/features/reports/domain/report_chart_data.dart`, add this function at the end of the file, after `buildExpenseByCategory`'s closing `}`:

```dart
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
  return [
    ...kept,
    CategoryAmount(category: otherLabel, amountRial: remainder),
  ];
}
```

- [ ] **Step 4: Run the tests to verify they pass**

Run: `flutter test test/features/reports/domain/report_chart_data_test.dart`
Expected: PASS (all existing tests plus the 4 new `capCategoriesForChart` tests).

- [ ] **Step 5: Commit**

```bash
git add lib/features/reports/domain/report_chart_data.dart test/features/reports/domain/report_chart_data_test.dart
git commit -m "feat(reports): add capCategoriesForChart"
```

---

### Task 4: `ReportState.dailyLogs` + `ReportController` wiring

**Files:**
- Modify: `lib/features/reports/domain/report_models.dart`
- Modify: `lib/features/reports/application/report_controller.dart:100-124`
- Test: `test/features/reports/application/report_controller_test.dart`

- [ ] **Step 1: Write the failing test**

In `test/features/reports/application/report_controller_test.dart`, add a new test immediately after the existing `'financeEntries mirrors financeSummary\'s period scoping'` test (currently ending at line 156, right before the `'financial totals include the inclusive range start...'` test):

```dart
  test('dailyLogs mirrors financeEntries\' period scoping', () async {
    final flock = _flock();
    final now = DateTime(2026, 3, 15);
    final range = ReportRange.forPeriod(ReportPeriod.monthly, now: now);
    final controller = ReportController(
      flockRepository: _FakeFlockRepository(flock),
      dailyLogRepository: _FakeDailyLogRepository([
        DailyLog(
          flockId: flock.id,
          date: range.start.add(const Duration(days: 5)),
          mortalityCount: 3,
          feedKg: 10,
          waterLiters: 15,
        ),
        // Three months earlier - well outside the selected monthly period.
        DailyLog(
          flockId: flock.id,
          date: DateTime.utc(2025, 12, 10),
          mortalityCount: 99,
          feedKg: 1,
          waterLiters: 1,
        ),
      ]),
      financeRepository: _FakeFinanceRepository(),
    );

    final report = await controller
        .watchReport(period: ReportPeriod.monthly, now: now)
        .first;

    expect(report.dailyLogs, hasLength(1));
    expect(report.dailyLogs.single.mortalityCount, 3);
  });
```

(`DailyLog` and `ReportRange` are already imported by this test file, so no new imports are needed.)

- [ ] **Step 2: Run the test to verify it fails**

Run: `flutter test test/features/reports/application/report_controller_test.dart`
Expected: FAIL to compile — `ReportState` has no `dailyLogs` getter yet.

- [ ] **Step 3: Add `dailyLogs` to `ReportState`**

In `lib/features/reports/domain/report_models.dart`, add this import at the top, alongside the existing `finance_models.dart`/`flock_models.dart` imports:

```dart
import '../../daily_logs/domain/daily_log_models.dart';
```

Then replace the `ReportState` class (currently lines 67-126) with:

```dart
final class ReportState {
  const ReportState({
    this.period = ReportPeriod.monthly,
    this.range,
    this.flock,
    this.metrics,
    this.dailyRecordCount = 0,
    this.totalMortality = 0,
    this.totalFeedKg = 0,
    this.totalWaterLiters = 0,
    this.financeSummary,
    this.financeEntries = const [],
    this.dailyLogs = const [],
  });

  final ReportPeriod period;
  final ReportRange? range;
  final Flock? flock;

  /// **Period-scoped**, not cycle-wide: it is folded from the daily logs
  /// inside [range] only. `fcr` and `feedPerLiveBirdKg` are meaningful that
  /// way (numerator and denominator both come from the same in-period logs),
  /// but `liveBirds` and `cumulativeMortality` are not — they subtract only
  /// the in-period mortality from `flock.initialBirds`, so they overstate the
  /// true live-bird count whenever the period excludes earlier days.
  final FlockMetrics? metrics;
  final int dailyRecordCount;
  final int totalMortality;
  final double totalFeedKg;
  final double totalWaterLiters;
  final FinanceSummary? financeSummary;

  /// The finance entries backing [financeSummary], scoped to [range] the
  /// same way the daily-log totals above are — used for the trend/category
  /// charts, which need entry-level detail a scalar summary can't provide.
  final List<FinancialEntry> financeEntries;

  /// The daily logs backing [totalMortality]/[totalFeedKg]/[totalWaterLiters]
  /// above, scoped to [range] the same way [financeEntries] is — used for the
  /// mortality trend chart, which needs per-day detail a scalar total can't
  /// provide.
  final List<DailyLog> dailyLogs;

  @override
  bool operator ==(Object other) =>
      other is ReportState &&
      other.period == period &&
      other.flock == flock &&
      other.dailyRecordCount == dailyRecordCount &&
      other.totalMortality == totalMortality &&
      other.totalFeedKg == totalFeedKg &&
      other.totalWaterLiters == totalWaterLiters &&
      other.financeSummary == financeSummary &&
      _listEquals(other.financeEntries, financeEntries) &&
      _listEquals(other.dailyLogs, dailyLogs);

  @override
  int get hashCode => Object.hash(
    period,
    flock,
    dailyRecordCount,
    totalMortality,
    totalFeedKg,
    totalWaterLiters,
    financeSummary,
    Object.hashAll(financeEntries),
    Object.hashAll(dailyLogs),
  );
}
```

(`_listEquals` at the bottom of the file is unchanged — it's already generic over `T`.)

- [ ] **Step 4: Populate `dailyLogs` from `ReportController.emit()`**

In `lib/features/reports/application/report_controller.dart`, the `emit()` function already computes `scoped` (the period-scoped `List<DailyLog>`, line 86-88) but only folds it into scalar totals. Add `dailyLogs: scoped,` to the `ReportState(...)` constructor call inside `emit()` (currently lines 100-124), right after `financeEntries: scopedFinanceEntries,`:

```dart
      controller.add(
        ReportState(
          period: period,
          range: range,
          flock: flock,
          metrics: calculateFlockMetrics(
            initialBirds: flock!.initialBirds,
            mortalityCounts: scoped.map((log) => log.mortalityCount),
            totalFeedKg: totalFeedKg,
            liveWeightGainKg: liveWeightGainKg > 0 ? liveWeightGainKg : null,
          ),
          dailyRecordCount: scoped.length,
          totalMortality: scoped.fold<int>(
            0,
            (total, log) => total + log.mortalityCount,
          ),
          totalFeedKg: totalFeedKg,
          totalWaterLiters: scoped.fold<double>(
            0,
            (total, log) => total + log.waterLiters,
          ),
          financeSummary: financeSummary,
          financeEntries: scopedFinanceEntries,
          dailyLogs: scoped,
        ),
      );
```

No other change is needed in this file: the `active == null` fallback path (`controller.add(ReportState(period: period, range: range));`, inside `onActiveFlockChanged`) already gets `dailyLogs: const []` for free from `ReportState`'s new default.

- [ ] **Step 5: Run the test to verify it passes**

Run: `flutter test test/features/reports/application/report_controller_test.dart`
Expected: PASS (all existing `ReportController` tests still pass, plus the new `dailyLogs` scoping test). This file includes two tests that spin up real Drift repositories (`AppDatabase(NativeDatabase.memory())`) but only through plain `test()`, never `testWidgets` — confirm none of your changes altered that.

- [ ] **Step 6: Commit**

```bash
git add lib/features/reports/domain/report_models.dart lib/features/reports/application/report_controller.dart test/features/reports/application/report_controller_test.dart
git commit -m "feat(reports): expose period-scoped dailyLogs on ReportState"
```

---

### Task 5: Phase verification

**Files:** none (verification only).

- [ ] **Step 1: Run static analysis**

Run: `flutter analyze`
Expected: No errors or warnings introduced by this phase's changes.

- [ ] **Step 2: Run the full test suite**

Run: `flutter test`
Expected: All tests pass, including:
- `test/features/daily_logs/domain/daily_log_models_test.dart` (new, Task 1)
- `test/features/reports/domain/report_chart_data_test.dart` (extended, Tasks 2-3)
- `test/features/reports/application/report_controller_test.dart` (extended, Task 4)
- `test/integration_full_v1_flow_test.dart` — this phase touched `DailyLog` (a cross-feature model used by daily logs, dashboard, and reports) and `ReportState`, so per `CLAUDE.md`'s testing guidance this acceptance test must be re-run and must still pass; `flutter test` already includes it, so no separate invocation is needed unless it fails and you need to isolate it (`flutter test test/integration_full_v1_flow_test.dart`).

No `dart run build_runner build` is needed this phase — no `lib/core/database/tables.dart` or DAO changes were made.

- [ ] **Step 3: Confirm no stray Persian string literals were introduced**

Run: `grep -rnP "'[^']*[\x{0600}-\x{06FF}][^']*'" lib/features/*/presentation/`
Expected: No matches (this phase added no presentation-layer code, so this should be unchanged from before the phase started — a sanity check, not an expected source of new findings).

- [ ] **Step 4: Confirm Phase 2's scope is fully landed**

Verify, by reading the files directly:
- `lib/features/daily_logs/domain/daily_log_models.dart` — `DailyLog` has `operator==`/`hashCode` over all 7 fields.
- `lib/features/reports/domain/report_chart_data.dart` — has `MortalityTrendBucket`, `buildMortalityTrend`, and `capCategoriesForChart` alongside the pre-existing `FinanceTrendBucket`/`buildFinanceTrend`/`CategoryAmount`/`buildExpenseByCategory`.
- `lib/features/reports/domain/report_models.dart` — `ReportState` has a `dailyLogs` field, included in `==`/`hashCode`.
- `lib/features/reports/application/report_controller.dart` — `emit()` passes `dailyLogs: scoped` into the `ReportState` it constructs.

No commit needed for this task — it's verification of work already committed in Tasks 1-4. If any check fails, fix it under the task it belongs to and re-run this task's steps before considering Phase 2 done.
