# Plan 005: Scope the report's financial figures to the selected period

> phased-delivery: stage=phase-plan planning_baseline=eb0bd79eef5b17a4eefa752759e7aeac47b6cd39 roadmap=unknown status=complete

> **Executor instructions**: Follow this plan step by step. Run every
> verification command and confirm the expected result before moving to the
> next step. If anything in the "STOP conditions" section occurs, stop and
> report — do not improvise. When done, update the status row for this plan
> in `plans/README.md`.
>
> **Drift check (run first)**: `git diff --stat <baseline SHA from plans/README.md>..HEAD -- lib/features/reports lib/features/finance/data`
> If any listed file changed since the baseline, compare the "Current state"
> excerpts against the live code before proceeding; on a mismatch, treat it as
> a STOP condition.

## Status

- **Priority**: P1
- **Effort**: S
- **Risk**: LOW
- **Depends on**: `plans/001-git-baseline.md`
- **Category**: bug
- **Planned at**: commit `bceae8d`, 2026-08-26

## Why this matters

The reports screen lets the farmer choose a period — روزانه / هفتگی / ماهانه /
سالانه / بازه دلخواه. The flock and daily-log figures on that screen honour the
choice. The financial figures do not: `ReportController.watchReport` calls
`financeRepository.watchSummary(flock.id)` without the date range it just
computed, so درآمد / هزینه / سود always show lifetime totals.

So the same card stack shows "تلفات در دوره: ۳" (this week) directly above
"سود: …" (all time), with nothing marking the difference. A farmer reading a
weekly report and seeing a whole cycle's expenses will draw a wrong conclusion
about a real business.

The fix is small: the repository already accepts `start` and `end`, and the
range object is already built two lines above the call. This is a missed
argument, not a missing capability.

## Current state

`lib/features/reports/application/report_controller.dart:17-54` — the whole
method. Note line 23 building the range, line 38 using it for logs, line 39
**not** using it for finance:

```dart
  Stream<ReportState> watchReport({
    ReportPeriod period = ReportPeriod.monthly,
    DateTime? now,
    DateTime? customStart,
    DateTime? customEnd,
  }) async* {
    final range = ReportRange.forPeriod(
      period,
      now: now,
      customStart: customStart,
      customEnd: customEnd,
    );
    final flock = await flockRepository.active();
    if (flock == null) {
      yield ReportState(period: period, range: range);
      return;
    }

    final allLogs = await dailyLogRepository.watch(flock.id).first;
    final logs = (now == null && customStart == null && customEnd == null)
        ? allLogs
        : allLogs.where((log) => range.contains(log.date)).toList(growable: false);
    final financeSummary = await financeRepository.watchSummary(flock.id).first;
    final totalMortality = logs.fold<int>(0, (total, log) => total + log.mortalityCount);
    final totalFeedKg = logs.fold<double>(0, (total, log) => total + log.feedKg);
    final totalWaterLiters = logs.fold<double>(0, (total, log) => total + log.waterLiters);

    yield ReportState(
      period: period,
      range: range,
      flock: flock,
      dailyRecordCount: logs.length,
      totalMortality: totalMortality,
      totalFeedKg: totalFeedKg,
      totalWaterLiters: totalWaterLiters,
      financeSummary: financeSummary,
    );
  }
```

The repository already supports the range —
`lib/features/finance/data/finance_repository.dart:54-68`:

```dart
  @override
  Stream<FinanceSummary> watchSummary(
    FlockId flockId, {
    DateTime? start,
    DateTime? end,
  }) {
    return (database.select(database.financialEntries)
          ..where((entry) => entry.flockId.equals(flockId.value))
          ..where((entry) {
            if (start != null && end != null) {
              return entry.entryDate.isBetweenValues(start.toUtc(), end.toUtc());
            }
            return const Constant(true);
          }))
        .watch()
```

Note: `isBetweenValues` is **inclusive** on both bounds, while
`ReportRange.contains` is half-open —
`lib/features/reports/domain/report_models.dart:12-15`:

```dart
  bool contains(DateTime value) {
    final date = value.toLocal();
    return !date.isBefore(start) && date.isBefore(end);
  }
```

That difference matters and step 2 handles it explicitly.

`ReportRange.forPeriod` (`report_models.dart:17-44`) builds `end` as an
exclusive upper bound in every branch — e.g. daily is
`start: day, end: day.add(const Duration(days: 1))`.

The screen that consumes this — `lib/features/reports/presentation/reports_screen.dart:111-115`:

```dart
        _card(context, 'گزارش مالی', [
          Text('درآمد: ${report.financeSummary!.totalIncome.value} ریال'),
          Text('هزینه: ${report.financeSummary!.totalExpenses.value} ریال'),
          Text('سود/زیان: ${report.financeSummary!.profit.value} ریال'),
        ]),
```

**Repo conventions to match**: controllers are plain Dart classes coordinating
repository interfaces (`CLAUDE.md`); `ReportController` is `const` with
`final` repository fields — keep that. Tests use real Drift repositories where
practical; `test/features/reports/application/report_controller_test.dart`
already exists — read it before writing new cases.

## Commands you will need

| Purpose      | Command                                                             | Expected on success |
|--------------|---------------------------------------------------------------------|---------------------|
| Analyze      | `flutter analyze`                                                   | `No issues found!`  |
| Tests        | `flutter test`                                                      | `All tests passed!` |
| Focused test | `flutter test test/features/reports/application/report_controller_test.dart` | all pass    |

**Toolchain note**: if `flutter` fails with
`shared.sh: line 5: $'\r': command not found`, use the Windows toolchain:
`cmd.exe /c "cd /d C:\Users\Mobina\Desktop\Projects\Flutter\Poultryfarm && flutter test"`.

## Scope

**In scope**:
- `lib/features/reports/application/report_controller.dart`
- `test/features/reports/application/report_controller_test.dart`

**Out of scope** (do NOT touch, even though they look related):
- `lib/features/finance/data/finance_repository.dart` — its range support is
  already correct and is used elsewhere.
- `lib/features/reports/presentation/reports_screen.dart` — the stream-rebuild
  problem in that file is plan 006, and money formatting is plan 008. Changing
  it here entangles three separate fixes in one diff.
- `lib/features/reports/domain/report_models.dart` — `ReportRange` semantics
  stay as they are; step 2 adapts at the call site.
- The `(now == null && customStart == null && customEnd == null)` branch for
  logs. It is odd but harmless (the screen always passes `now`), and changing
  filtering semantics for logs is not what this plan is about.

## Git workflow

- Branch: `advisor/005-report-period-finance`
- One commit, e.g. `fix(reports): scope financial totals to the selected period`
- Do NOT push or open a PR.

## Steps

### Step 1: Write the failing test first

In `test/features/reports/application/report_controller_test.dart`, add a case
that proves the bug. Read the existing tests in that file first and reuse their
setup style (real Drift in-memory database and real repositories if that is
what they do; otherwise their existing fakes).

The case:

- One active flock.
- Two financial entries for that flock: one dated **inside** the selected
  period, one dated **well outside** it (e.g. three months earlier).
- Call `watchReport(period: ReportPeriod.monthly, now: <a date in the current month>)`.
- Assert the returned `financeSummary` reflects **only** the in-period entry.

Name it so the intent is unmistakable, e.g.
`financial totals exclude entries outside the selected period`.

**Verify**: `flutter test test/features/reports/application/report_controller_test.dart`
→ the new test **fails**, showing the out-of-period amount included in the
total. If it passes, STOP.

### Step 2: Pass the range, adjusting for the inclusive upper bound

In `report_controller.dart`, change line 39 to pass the range. Because
`watchSummary` uses `isBetweenValues` (inclusive on both ends) while
`ReportRange.end` is an exclusive bound, subtract one millisecond from `end`
so a `monthly` report cannot pick up an entry timestamped exactly at midnight
on the first day of the following month:

```dart
    final financeSummary = await financeRepository
        .watchSummary(
          flock.id,
          start: range.start,
          // ReportRange.end is exclusive; watchSummary's isBetweenValues is
          // inclusive, so step back one millisecond to keep the boundary
          // semantics identical to ReportRange.contains.
          end: range.end.subtract(const Duration(milliseconds: 1)),
        )
        .first;
```

Keep that comment in the code — the mismatch is not obvious and the next reader
will otherwise "simplify" it back into a bug.

**Verify**: `flutter test test/features/reports/application/report_controller_test.dart`
→ all pass, including the step-1 test.

### Step 3: Test the boundary explicitly

Add a second case: an entry dated exactly at `range.end` (midnight on the first
day of the next month) must be **excluded**, and an entry dated exactly at
`range.start` must be **included**. This is the case the millisecond adjustment
exists for, and without a test it will be refactored away.

**Verify**: `flutter test test/features/reports/application/report_controller_test.dart`
→ all pass.

### Step 4: Confirm the screen still renders

`test/features/reports/presentation/reports_screen_test.dart` asserts the
report cards render populated values. It must still pass unchanged.

```bash
flutter test test/features/reports
flutter test test/integration_full_v1_flow_test.dart
```

**Verify**: all pass, with no edit to `reports_screen_test.dart`.

### Step 5: Full suite

```bash
flutter analyze
flutter test
```

**Verify**: `No issues found!` and `All tests passed!`.

## Test plan

- New case in `test/features/reports/application/report_controller_test.dart`:
  out-of-period financial entries excluded (step 1) — the regression test for
  this defect, observed failing first.
- New case in the same file: inclusive `start` / exclusive `end` boundary
  behaviour (step 3).
- Structural pattern: the existing cases in that same file.
- Verification: `flutter test` → all pass; `reports_screen_test.dart` unedited.

## Done criteria

ALL must hold:

- [ ] `flutter analyze` exits 0 with `No issues found!`
- [ ] `flutter test` exits 0 with `All tests passed!`
- [ ] The step-1 test was observed failing before the fix and passing after —
      say so in your report
- [ ] `grep -n "watchSummary" lib/features/reports/application/report_controller.dart`
      shows `start:` and `end:` arguments
- [ ] `git diff --stat` lists only `report_controller.dart` and
      `report_controller_test.dart`
- [ ] `plans/README.md` status row updated

## STOP conditions

Stop and report back (do not improvise) if:

- The step-1 test passes before the fix.
- Any "Current state" excerpt does not match the live code.
- `test/features/reports/presentation/reports_screen_test.dart` fails after
  step 2. It may depend on lifetime totals; if so, report the failure rather
  than editing the test — changing an assertion to match new behaviour is a
  decision the reviewer should make knowingly, and it may indicate the fixture
  dates need adjusting instead.
- You conclude `ReportRange` or `watchSummary` needs to change. Neither does;
  the adaptation belongs at the call site.

## Maintenance notes

- The inclusive/exclusive mismatch between `ReportRange` (half-open) and
  `watchSummary`'s `isBetweenValues` (closed) is now handled at one call site
  with a comment. If a second caller ever needs a ranged summary, move the
  adaptation into `FinanceRepository` as a half-open contract rather than
  copying the millisecond trick.
- `ReportState.metrics` (`report_models.dart:63`) is still always `null` — the
  reports screen computes live birds by hand as
  `report.flock!.initialBirds - report.totalMortality`
  (`reports_screen.dart:101`), which ignores `FlockMetrics` entirely and cannot
  show FCR. Deliberately out of scope here; worth a follow-up.
- A reviewer should check the boundary test exists and that the millisecond
  comment survived.
