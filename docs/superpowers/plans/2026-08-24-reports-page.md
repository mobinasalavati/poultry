# Combined Reports Page Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add a persistent two-tab app shell and a combined Reports page showing active-flock, daily-log, and financial summaries.

**Architecture:** Add a report domain model and controller that aggregate existing repository streams into one report state. Add a stateful app shell that preserves the current dashboard as tab one and renders the Reports screen as tab two. Keep Drift access inside repositories/controllers and reuse existing dependencies.

**Tech Stack:** Flutter, Dart, Drift repositories, Material bottom navigation, Flutter widget tests.

## Global Constraints

- Keep the existing Persian RTL UI and existing dashboard/settings/workflow screens.
- Add no third-party dependencies.
- Keep report calculations local and read-only; report navigation must not mutate data.
- Preserve existing first-launch onboarding and encrypted database startup.
- Run `flutter test --no-pub` and `flutter analyze --no-pub` before completion.

---

### Task 1: Define report state and aggregation controller

**Files:**
- Create: `lib/features/reports/domain/report_models.dart`
- Create: `lib/features/reports/application/report_controller.dart`
- Test: `test/features/reports/application/report_controller_test.dart`

**Interfaces:**
- Consumes: `FlockRepository.active()`, `DailyLogRepository.watch(FlockId)`, and `FinanceRepository.watchSummary(FlockId)`.
- Produces: `ReportState` and `ReportController.watchReport()` for the Reports screen.

- [ ] **Step 1: Write the failing tests**

Create fake repositories and assert that `watchReport()` returns a no-active-flock state and a populated state with flock metrics, daily record count, feed total, water total, and financial summary.

```dart
test('returns an empty state when there is no active flock', () async {
  final controller = ReportController(
    flockRepository: FakeFlockRepository(null),
    dailyLogRepository: FakeDailyLogRepository(),
    financeRepository: FakeFinanceRepository(),
  );

  expect(await controller.watchReport().first, const ReportState());
});

test('aggregates daily and financial values for the active flock', () async {
  final controller = ReportController(
    flockRepository: FakeFlockRepository(testFlock),
    dailyLogRepository: FakeDailyLogRepository([
      testLog(mortalityCount: 3, feedKg: 12.5, waterLiters: 20),
      testLog(mortalityCount: 2, feedKg: 10, waterLiters: 18),
    ]),
    financeRepository: FakeFinanceRepository(testSummary),
  );

  final report = await controller.watchReport().first;

  expect(report.flock?.initialBirds, 100);
  expect(report.dailyRecordCount, 2);
  expect(report.totalMortality, 5);
  expect(report.totalFeedKg, 22.5);
  expect(report.totalWaterLiters, 38);
  expect(report.financeSummary, testSummary);
});
```

- [ ] **Step 2: Run the focused test and verify it fails**

Run: `flutter test --no-pub test/features/reports/application/report_controller_test.dart`

Expected: FAIL because the report model/controller do not exist.

- [ ] **Step 3: Implement the report model and controller**

Define `ReportState` with nullable `Flock? flock`, `FlockMetrics? metrics`, `int dailyRecordCount`, `int totalMortality`, `double totalFeedKg`, `double totalWaterLiters`, and `FinanceSummary? financeSummary`.

Implement `ReportController.watchReport()` as an async stream: load the active flock; yield `const ReportState()` when absent; otherwise read the first daily-log list and finance summary, aggregate daily values, and yield one populated `ReportState`.

- [ ] **Step 4: Run the focused test and verify it passes**

Run: `flutter test --no-pub test/features/reports/application/report_controller_test.dart`

Expected: PASS.

### Task 2: Add the Reports screen

**Files:**
- Create: `lib/features/reports/presentation/reports_screen.dart`
- Test: `test/features/reports/presentation/reports_screen_test.dart`

**Interfaces:**
- Consumes: `ReportController.watchReport()`.
- Produces: Persian RTL report UI titled `گزارش‌ها`.

- [ ] **Step 1: Write failing widget tests**

Assert that the screen shows `گزارش‌ها`, displays the no-active-flock message for an empty state, and displays populated values such as `پرندگان اولیه`, `تلفات`, `مصرف دان`, `مصرف آب`, `درآمد`, and `هزینه` for a populated state.

- [ ] **Step 2: Run the focused widget tests and verify failure**

Run: `flutter test --no-pub test/features/reports/presentation/reports_screen_test.dart`

Expected: FAIL because `ReportsScreen` does not exist.

- [ ] **Step 3: Implement the screen**

Use a `Scaffold` with `AppBar(title: const Text('گزارش‌ها'))` and a `StreamBuilder<ReportState>`. Render a loading indicator before data, an error message on stream error, a clear no-flock message when `state.flock == null`, and cards for flock performance, daily usage, and financial summary when populated.

- [ ] **Step 4: Run the focused widget tests and verify success**

Run: `flutter test --no-pub test/features/reports/presentation/reports_screen_test.dart`

Expected: PASS.

### Task 3: Add persistent bottom navigation and app wiring

**Files:**
- Create: `lib/app/app_shell.dart`
- Modify: `lib/app/app.dart`
- Modify: `lib/features/dashboard/presentation/dashboard_screen.dart` only if a constructor/controller accessor is required
- Test: `test/app/app_shell_test.dart`

**Interfaces:**
- Consumes: existing `DashboardScreen`, `DashboardController`, `ReportController`, and `ReportsScreen`.
- Produces: two-tab shell with dashboard selected initially and reports selected when the user taps `گزارش‌ها`.

- [ ] **Step 1: Write failing app-shell tests**

Build the shell with fake dashboard/report controllers and assert both bottom-navigation labels exist, dashboard is initially shown, and tapping `گزارش‌ها` shows the Reports app bar.

- [ ] **Step 2: Run the shell test and verify failure**

Run: `flutter test --no-pub test/app/app_shell_test.dart`

Expected: FAIL because `AppShell` does not exist.

- [ ] **Step 3: Implement `AppShell`**

Create a stateful scaffold with `NavigationBar` destinations `داشبورد` and `گزارش‌ها`. Keep the selected index in state and use an `IndexedStack` or indexed body list so switching tabs does not recreate the screens unnecessarily. Pass the existing controllers to both screens.

- [ ] **Step 4: Replace direct dashboard startup with the shell**

In `_StartupContentState`, return `AppShell` instead of `DashboardScreen` when initialized or when a profile already exists. Construct one `ReportController` in `_AppSession` from the existing flock, daily-log, and finance repositories, then pass it to the shell.

- [ ] **Step 5: Run the app-shell test and verify success**

Run: `flutter test --no-pub test/app/app_shell_test.dart`

Expected: PASS.

### Task 4: Full verification

**Files:**
- Modify: any implementation/test files needed for failures found during verification.

- [ ] **Step 1: Run all tests**

Run: `flutter test --no-pub`

Expected: all tests pass with zero failures.

- [ ] **Step 2: Run static analysis**

Run: `flutter analyze --no-pub`

Expected: `No issues found!`.

- [ ] **Step 3: Build the signed release APK**

Load the existing signing values without printing them, then run `android\gradlew.bat assembleRelease` from the Windows project path.

Expected: `BUILD SUCCESSFUL` and `build\app\outputs\apk\release\app-release.apk` exists.

- [ ] **Step 4: Install and verify the phone UI**

Run `adb install -r` for the new APK, launch `com.example.poultryfarm/.MainActivity`, and inspect the UI hierarchy. Confirm both `داشبورد` and `گزارش‌ها` navigation destinations are visible and selecting reports exposes the `گزارش‌ها` page.
