# Plan 006: Make the dashboard and reports actually reactive

> phased-delivery: stage=phase-plan planning_baseline=3fb41b6952cfa257f27b61df4723542913b75fab roadmap=unknown status=complete

> **Executor instructions**: Follow this plan step by step. Run every
> verification command and confirm the expected result before moving to the
> next step. If anything in the "STOP conditions" section occurs, stop and
> report — do not improvise. When done, update the status row for this plan
> in `plans/README.md`.
>
> **Drift check (run first)**: `git diff --stat <baseline SHA from plans/README.md>..HEAD -- lib/features/dashboard lib/features/reports`
> If any listed file changed since the baseline, compare the "Current state"
> excerpts against the live code before proceeding; on a mismatch, treat it as
> a STOP condition.

## Status

- **Priority**: P1
- **Effort**: M
- **Risk**: MED — touches how both main screens load their data
- **Depends on**: `plans/001-git-baseline.md`. Run **after**
  `plans/005-report-period-finance.md` if that plan is also being executed —
  both touch `ReportController.watchReport`, and 005 is the smaller diff.
- **Category**: bug / tech-debt
- **Planned at**: commit `bceae8d`, 2026-08-26

## Why this matters

Two defects at different altitudes, in the same data path. Fixing only one
leaves the screen broken, so this plan fixes both.

**1. The controllers return streams that emit exactly once.** Both
`DashboardController.watchDashboard` and `ReportController.watchReport` are
`async*` functions that call `.first` on each underlying Drift stream, `yield`
one composed state, and complete. Drift's `.watch()` queries are reactive —
they re-emit whenever the underlying tables change — and both controllers throw
that away by taking only the first value. So saving a daily log does not update
the dashboard behind it. The dashboard papers over this by rebuilding its
entire stream every time the user navigates back (`_refreshDashboard`), which
re-runs every query on the screen.

**2. The reports screen builds a new stream inside `build()`.** Every rebuild
constructs a fresh stream *and* passes a fresh `DateTime.now()`, so
`StreamBuilder` cancels its subscription, re-subscribes, re-queries, and flashes
the loading spinner — on every frame that rebuilds the widget. The result never
settles, because `now` is different each time.

Together these are why the app feels laggy and stale: it re-queries constantly
in one place and never updates in the other.

## Current state

**Dashboard controller** — `lib/features/dashboard/application/dashboard_controller.dart:38-64`:

```dart
  Stream<DashboardState> watchDashboard() async* {
    final activeFlock = await flockRepository.active();
    if (activeFlock == null) {
      yield const DashboardState();
      return;
    }

    final metrics = await dailyLogController
        .watchMetrics(
          flockId: activeFlock.id,
          initialBirds: activeFlock.initialBirds,
        )
        .first;                                   // ← one value, then done
    final financeSummary = await financeRepository
        .watchSummary(activeFlock.id)
        .first;                                   // ← one value, then done
    final schedules = await scheduleRepository
        .watchActive(activeFlock.id)
        .first;                                   // ← one value, then done

    yield DashboardState(
      activeFlock: activeFlock,
      metrics: metrics,
      financeSummary: financeSummary,
      urgentSchedules: schedules,
    );
  }
```

**The workaround it forces** — `lib/features/dashboard/presentation/dashboard_screen.dart:34-41` and `:247-251`:

```dart
final class _DashboardScreenState extends State<DashboardScreen> {
  late Stream<DashboardState> _dashboardStream;

  @override
  void initState() {
    super.initState();
    _dashboardStream = widget.controller.watchDashboard();
  }
  // ...
  void _refreshDashboard() {
    if (mounted) {
      setState(() => _dashboardStream = widget.controller.watchDashboard());
    }
  }
```

`_refreshDashboard` is called after returning from every one of the four
sub-screens (lines 206, 216 area, 227, 231, 244).

**Reports screen** — `lib/features/reports/presentation/reports_screen.dart:20-34`:

```dart
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('گزارش‌ها')),
      body: StreamBuilder<ReportState>(
        stream: widget.controller.watchReport(     // ← new stream every build
          period: _period,
          customStart: _customStart,
          customEnd: _customEnd,
          now: DateTime.now(),                     // ← new value every build
        ),
        builder: (context, snapshot) {
```

**Report controller** — `lib/features/reports/application/report_controller.dart:17-54`,
same single-yield shape (see `plans/005-report-period-finance.md` for the full
excerpt).

`ReportState` already implements `==` and `hashCode`
(`report_models.dart:70-90`), which matters for step 3.

**Repo conventions to match**: controllers are plain Dart classes holding
repository interfaces (`CLAUDE.md`), constructed by hand in
`lib/app/app.dart`'s `_AppSession.open()` — do **not** introduce Riverpod
providers. Screens receive controllers as constructor parameters.

## Commands you will need

| Purpose      | Command                                                     | Expected on success |
|--------------|-------------------------------------------------------------|---------------------|
| Analyze      | `flutter analyze`                                           | `No issues found!`  |
| Tests        | `flutter test`                                              | `All tests passed!` |
| Dashboard    | `flutter test test/features/dashboard`                      | all pass            |
| Reports      | `flutter test test/features/reports`                        | all pass            |
| Acceptance   | `flutter test test/integration_full_v1_flow_test.dart`      | passes              |

**Toolchain note**: if `flutter` fails with
`shared.sh: line 5: $'\r': command not found`, use the Windows toolchain:
`cmd.exe /c "cd /d C:\Users\Mobina\Desktop\Projects\Flutter\Poultryfarm && flutter test"`.

## Scope

**In scope**:
- `lib/features/dashboard/application/dashboard_controller.dart`
- `lib/features/dashboard/presentation/dashboard_screen.dart` (stream handling only)
- `lib/features/reports/application/report_controller.dart`
- `lib/features/reports/presentation/reports_screen.dart` (stream handling only)
- `test/features/dashboard/dashboard_controller_test.dart`
- `test/features/reports/application/report_controller_test.dart`

**Out of scope** (do NOT touch, even though they look related):
- Anything about how these screens *look* — cards, text, layout, money and date
  formatting. Plans 008 and 010 own that. This plan changes only where data
  comes from.
- `lib/app/app.dart` — controller construction does not change.
- The repositories. Their `.watch()` streams are already correct; the bug is
  that callers discard them.
- Introducing `rxdart` or any other new dependency. `StreamGroup` from
  `package:async` (already a transitive dependency via Flutter) or a manual
  `StreamController` is sufficient; if neither works cleanly, use the
  `await for` approach in step 2 rather than adding a package.

## Git workflow

- Branch: `advisor/006-reactive-streams`
- Commit per step is fine; message style Conventional Commits, e.g.
  `fix(dashboard): emit on every underlying data change`
- Do NOT push or open a PR.

## Steps

### Step 1: Write the failing test first

In `test/features/dashboard/dashboard_controller_test.dart`, add a case proving
the stream keeps emitting. Read the existing tests first — that file already
builds a real `AppDatabase(NativeDatabase.memory())` with real repositories
(see its `DriftScheduleRepository(database)` usage), so reuse that setup.

The case:

- Create an active flock and start listening to `watchDashboard()`.
- Take the first emission; assert `metrics.cumulativeMortality == 0`.
- Insert a daily log with `mortalityCount: 4` through the real repository.
- Assert a **second** emission arrives with `metrics!.cumulativeMortality == 4`,
  without anyone re-calling `watchDashboard()`.

Use `expectLater(stream, emitsInOrder([...]))` or collect emissions into a list
with a timeout — whatever matches the style already in the file. Give it a
bounded timeout so a non-emitting stream fails fast rather than hanging the
suite.

Name it e.g. `dashboard emits again when a daily log is saved`.

**Verify**: `flutter test test/features/dashboard/dashboard_controller_test.dart`
→ the new test **fails** (times out or completes after one emission). If it
passes, STOP.

### Step 2: Make `watchDashboard` re-emit

Rewrite `DashboardController.watchDashboard` so it composes the underlying
streams instead of sampling them. The straightforward approach that needs no
new dependency:

```dart
  Stream<DashboardState> watchDashboard() async* {
    final activeFlock = await flockRepository.active();
    if (activeFlock == null) {
      yield const DashboardState();
      return;
    }

    final metricsStream = dailyLogController.watchMetrics(
      flockId: activeFlock.id,
      initialBirds: activeFlock.initialBirds,
    );

    // Re-read the other sources whenever metrics change. Drift re-emits on
    // every write to the underlying tables, so this keeps the dashboard live
    // without a manual refresh.
    await for (final metrics in metricsStream) {
      final financeSummary =
          await financeRepository.watchSummary(activeFlock.id).first;
      final schedules =
          await scheduleRepository.watchActive(activeFlock.id).first;
      yield DashboardState(
        activeFlock: activeFlock,
        metrics: metrics,
        financeSummary: financeSummary,
        urgentSchedules: schedules,
      );
    }
  }
```

**Understand the trade-off before you commit to it, and record it in a comment
in the code**: this drives updates off the daily-log stream only. A finance
entry or schedule change alone will not push a new emission. That is a real
limitation, and it is acceptable here because every finance and schedule action
in the current app is reached by navigating away from the dashboard and back
(which re-mounts the screen).

If you can compose all three streams cleanly instead — e.g. with
`StreamGroup.merge` from `package:async` used purely as a change signal, then
re-reading all three sources — prefer that and drop the limitation comment. Do
not add a new package to achieve it.

**Verify**: `flutter test test/features/dashboard/dashboard_controller_test.dart`
→ all pass, including the step-1 test.

### Step 3: Same treatment for `watchReport`

`ReportController.watchReport` has the same single-yield shape. Restructure it
to drive off `dailyLogRepository.watch(flock.id)` with `await for`, re-reading
the finance summary per emission, keeping all the existing filtering and
folding logic exactly as it is.

Two things to preserve:
- If `plans/005-report-period-finance.md` has already landed, the `start:`/`end:`
  arguments on `watchSummary` **must** survive this restructuring. Check for
  them before and after.
- `ReportState` already implements `==`, so identical consecutive states are
  cheap to deduplicate. Add `.distinct()` to the returned stream so an unrelated
  table write does not cause a visible rebuild.

**Verify**: `flutter test test/features/reports` → all pass.

### Step 4: Hoist the reports stream out of `build()`

In `lib/features/reports/presentation/reports_screen.dart`, convert the screen
to hold its stream in state, the way `DashboardScreen` already does:

- Add a `late Stream<ReportState> _reportStream;` field.
- Add a private `void _subscribe()` that assigns
  `_reportStream = widget.controller.watchReport(period: _period, customStart: _customStart, customEnd: _customEnd, now: DateTime.now())`.
- Call `_subscribe()` from `initState`.
- Call `setState(_subscribe)` from the two places where the selection actually
  changes: the period dropdown's `onChanged` (line 67) and the custom-range
  picker's completion (line 91). Nowhere else.
- `StreamBuilder` takes `stream: _reportStream`.

The point: `DateTime.now()` is now sampled when the user changes the period,
not on every frame.

**Verify**:
```bash
grep -n "watchReport" lib/features/reports/presentation/reports_screen.dart
```
→ appears only inside `_subscribe()`, never inside `build`.

### Step 5: Drop the dashboard's refresh workaround

With `watchDashboard` live, `_refreshDashboard`'s stream rebuild is redundant
for daily logs. Be conservative here:

- Keep `_refreshDashboard` (finance and schedule writes still rely on it, per
  step 2's trade-off), but change its body to `setState(() {})` **only if** you
  implemented the merge-all-three-streams variant in step 2.
- If you implemented the `await for` on metrics only, **leave `_refreshDashboard`
  exactly as it is** and add a comment above it explaining that it covers
  finance/schedule writes that the metrics stream does not signal.

Do not delete the method or its call sites in either case.

**Verify**: `flutter test test/features/dashboard` → all pass.

### Step 6: Full suite

```bash
flutter analyze
flutter test
flutter test test/integration_full_v1_flow_test.dart
```

**Verify**: `No issues found!`, `All tests passed!`, acceptance test passes.

## Test plan

- New case in `test/features/dashboard/dashboard_controller_test.dart`:
  a second emission arrives after a daily log is written (step 1). Must be
  observed failing first.
- New case in `test/features/reports/application/report_controller_test.dart`:
  the report stream re-emits after a daily log is written, and consecutive
  identical states are deduplicated by `.distinct()`.
- Every new stream test needs a bounded timeout — a stream that never emits
  must fail the test, not hang the suite.
- Structural pattern: the existing real-Drift setup in
  `test/features/dashboard/dashboard_controller_test.dart`.
- Verification: `flutter test` → all pass.

## Done criteria

ALL must hold:

- [ ] `flutter analyze` exits 0 with `No issues found!`
- [ ] `flutter test` exits 0 with `All tests passed!`
- [ ] `flutter test test/integration_full_v1_flow_test.dart` passes
- [ ] The step-1 test was observed failing before the fix and passing after —
      say so in your report
- [ ] `grep -n "watchReport" lib/features/reports/presentation/reports_screen.dart`
      shows no call inside `build`
- [ ] `grep -n "\.first" lib/features/dashboard/application/dashboard_controller.dart`
      shows no `.first` on the metrics stream
- [ ] If plan 005 already landed: `grep -n "start:" lib/features/reports/application/report_controller.dart`
      still matches
- [ ] No files outside the in-scope list are modified (`git status`)
- [ ] `plans/README.md` status row updated

## STOP conditions

Stop and report back (do not improvise) if:

- The step-1 test passes before the fix.
- Any "Current state" excerpt does not match the live code.
- A test hangs rather than failing — that means a stream never completes and
  your test lacks a timeout. Add the timeout, do not increase the suite's
  global timeout.
- You conclude the fix needs `rxdart` or another new dependency. Use the
  `await for` form in step 2 instead and note the limitation.
- `test/integration_full_v1_flow_test.dart` fails. It exercises the full flow
  including backup/restore; report its output rather than adjusting the test.
- Two subscribers to the same controller stream cause duplicate database work
  in a way that visibly slows the tests. Report it; a broadcast/cached stream
  is a design decision beyond this plan.

## Maintenance notes

- **Plan 005's final review found that step 3 of this plan inherits a live
  inconsistency, not just the pre-existing one.** `ReportController`'s
  `(now == null && customStart == null && customEnd == null)` sentinel branch
  (still present at `report_controller.dart:36-38` as of plan 005 landing)
  leaves daily-log totals unfiltered on the no-argument path, while plan 005
  made the finance summary always period-scoped. So `watchReport()` called
  with no arguments now returns lifetime mortality/feed/water next to
  this-month income/expense/profit — the exact defect plan 005 fixed,
  relocated rather than removed. It's latent (no production caller omits
  `now`), but step 3 above says to preserve "all the existing filtering and
  folding logic exactly as it is" — don't carry this branch over unexamined;
  retire it or otherwise re-couple log and finance filtering as part of the
  rewrite. See `plans/README.md`'s "Findings with no plan yet" for the full
  writeup.
- **The known limitation, if you took the `await for` route**: dashboard
  updates are driven by the daily-log stream only. A finance or schedule write
  with the dashboard on screen will not refresh it until the screen re-mounts.
  This is why `_refreshDashboard` survives. When plan 012 adds in-place finance
  entry from the dashboard, this must be revisited — write it down in that
  plan's context if you are the one who lands it.
- `ReportState` already implements `==`/`hashCode`; `DashboardState`
  (`dashboard_controller.dart:9-23`) does **not**, so `.distinct()` will not
  work on the dashboard stream until it does. Deliberately deferred — adding
  value equality there is a small, separate change.
- A reviewer should scrutinise: no `.first` left where a subscription belongs,
  no stream constructed inside `build`, and every new stream test bounded by a
  timeout.
