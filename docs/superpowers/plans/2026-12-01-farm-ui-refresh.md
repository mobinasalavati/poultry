# Farm UI Refresh Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. Prefer inline execution here to respect the user's token budget; no Astra models without explicit user approval.

**Goal:** Deliver the approved cream/green/wheat interface with prominent daily and financial recording, truthful daily status, and consistent reporting screens.

**Architecture:** Keep manual dependency injection, feature controllers and existing Drift repositories. Centralize visual changes in tokens, theme and reusable widgets. Share entry routing between the dashboard and shell so both open the same forms.

**Tech Stack:** Flutter stable, Dart 3.13+, Material 3, Drift, existing flutter_test and fl_chart.

**Spec:** `docs/superpowers/specs/2026-12-01-farm-ui-refresh-design.md` (user approved).

## Execution Record

- [x] Shared card/theme foundation, tested through Section and existing control tests.
- [x] Today status, UTC rollover signals, and preservation of stream errors until recovery.
- [x] Daily prefill/edit validation, unit conversion, retry and pinned save feedback.
- [x] Shared picker and daily/expense/income routes; financial save failures preserve input.
- [x] Green farm header, overview cards and central recording action.
- [x] Report surfaces, active daily reporting, responsive period labels and long-value layout checks.
- [x] Focused tests, clean Flutter analysis, formatting and diff checks; no full suite run.
- [ ] Manual Android device verification: no Android device/emulator was connected. Widget rendering at 360/412 widths and 1/1.5 text scales was verified, including keyboard-visible save. A real-font widget render is saved under ignored build/ui-preview/home.png.

Execution used the existing checkout on codex/farm-ui-refresh, preserving the user's untracked AGENTS.md. No subagents or external preview browser were used. Tests were rerun only for changed behavior or failures. Implementation is retained on the feature branch; merging/publishing requires a separate integration decision.

## Global Constraints

- Offline encrypted storage, integer rials, user-selected display units and UTC day keys remain intact; no schema, backup-format, PDF or state-management migration.
- All new Persian UI copy belongs in `lib/app/app_strings.dart`; preserve app-level RTL and Vazirmatn.
- Card radius 20; input/button radius 16; screen/card gap 16; padding 16/24; body 17; labels at least 14; touch targets at least 56 logical pixels.
- Use existing cream/white/pine/amber palette; normal text contrast at least 4.5:1. State has a label/icon as well as color.
- No browser companion, generated illustrations, gamification or new notifications.
- Run only tests relevant to changed behavior. Never run the full suite without an explicit request. Respect `KNOWN_ISSUES.md`: use fake streams for widget tests, real databases for plain Dart tests.
- Preserve unrelated untracked `AGENTS.md`; stage explicit task files only. Do not commit unrelated changes.
- At execution start, follow using-git-worktrees and executing-plans skills; choose an authorized writable isolated worktree if needed. No implementation has started in this plan-writing step.

## File Ownership and Boundaries

- `lib/app/design/tokens.dart`, `lib/app/app_theme.dart`: shared palette, radii, Material defaults.
- New `lib/app/design/farm_card.dart`: reusable rounded white surface; `section.dart` composes it without changing its public constructor.
- Dashboard controller: active flock aggregation, today status and injected clock signals; screens never query SQL.
- Daily-log controller: load/edit/save validation; screen handles inputs and loading/error presentation.
- New `lib/app/record_entry.dart`: typed entry selection, bottom sheet and shared form routing.
- Shell: navigation and lifecycle; dashboard: home composition; report screen: existing charts in refreshed surfaces.

### Task 1: Shared Visual Foundation

**Files:** Modify `lib/app/design/{tokens,section,primary_action,number_field}.dart`, `lib/app/app_theme.dart`; create `lib/app/design/farm_card.dart`; update `test/app/app_theme_test.dart`, `test/app/design/{section,primary_action,number_field,contrast,scaling}_test.dart`; create `test/app/design/farm_card_test.dart`.

**Interfaces:** Produce `FarmCard({required Widget child, EdgeInsetsGeometry padding = const EdgeInsets.all(AppSpacing.lg), Key? key})`. Add `AppSpacing.cardRadius = 20`; update input/action `radius = 16`. Existing `Section` constructor and enabled behavior stay compatible.

- [ ] Add meaningful surface/layout coverage, replacing assertions that explicitly require the superseded flat design. A card test pumps the following and asserts title content, rounded shape, and no overflow under scaled RTL text:

```dart
await tester.pumpWidget(MaterialApp(
  theme: AppTheme.build(),
  home: const Scaffold(body: FarmCard(child: Text('عنوان'))),
));
expect(find.text('عنوان'), findsOneWidget);
expect(tester.takeException(), isNull);
```

- [ ] Run `flutter test test/app/design/farm_card_test.dart` and confirm failure for the missing component before implementing it.
- [ ] Implement a white `Material` with rounded shape, subtle elevation, clipped child and token padding. Compose Section with FarmCard; remove superseded flat/no-radius comments. Theme inputs/buttons/sheets/navigation consistently; amber buttons use dark ink, green headers use white, errors use readable contrast. Reuse existing typography and dimensions.
- [ ] Run the named theme/design test files once after updates; format only changed Dart files. Commit explicit task files with `feat(ui): add rounded farm design foundation`.

### Task 2: Truthful Today Status

**Files:** Modify `lib/features/dashboard/application/dashboard_controller.dart`, `lib/features/daily_logs/application/daily_log_controller.dart`, `test/features/dashboard/dashboard_controller_test.dart`.

**Interfaces:** Add `final bool loggedToday` (default false) to DashboardState; emit it only with a complete successful snapshot. Add `DailyLogController.watchLogs(FlockId flockId)` returning `Stream<List<DailyLog>>`. Extend `watchDashboard({DateTime Function()? now, Stream<DateTime>? dayChanges})`; existing callers remain valid. Loading/errors continue through stream loading/error states, never interpreted as an unrecorded day.

- [ ] Extend existing real-repository plain tests: create active flock, inject a fixed UTC clock, record yesterday then today, edit today, change active flock, inject next-day signal, and cancel listener. Assert status sequence, live counts and no emissions from stale flock subscriptions. Example assertion after today's saved emission:

```dart
expect(state.loggedToday, isTrue);
expect(state.metrics!.cumulativeMortality, 4);
```

- [ ] Run `flutter test test/features/dashboard/dashboard_controller_test.dart`; confirm new assertions fail before adding status handling.
- [ ] Derive metrics and today status from the same log emission, using existing calculateFlockMetrics and utcDayKey. Keep existing generation guard and readiness logic. Clock signals recompute status from cached logs; cancel their subscription with all database subscriptions. Avoid duplicate reads or metrics/status races.
- [ ] Run that controller test file; commit `feat(dashboard): derive daily status from recorded logs`.

### Task 3: Safe Daily Entry and Edit

**Files:** Modify `lib/features/daily_logs/application/daily_log_controller.dart`, `lib/features/daily_logs/presentation/daily_log_screen.dart`, `lib/app/app_strings.dart`, `test/features/daily_logs/application/daily_log_controller_test.dart`, `test/features/daily_logs/presentation/daily_log_screen_test.dart`.

**Interfaces:** Add `Future<DailyLog?> loadForDate(FlockId flockId, DateTime date)` delegating to repository.forDate. Existing `saveDailyLog({required int currentLiveBirds, required DailyLogDraft draft})` keeps its signature; currentLiveBirds means current persisted live count. When editing, restore previous mortality to that count for validation inside the controller, not twice in the screen.

- [ ] Add controller regression for current live count 2 and today's existing mortality 8: editing mortality to 9 succeeds; editing to 11 fails. Verify one upsert and unchanged daily identity. Extend the existing repository fake's forDate to return its matching saved record.
- [ ] Run the controller file and confirm the edit regression fails.
- [ ] Load existing record before enabling entry, prefill Persian values with selected feed/water units, and display loading/retry UI on failure. In controller, fetch existing dated record before validating and use `currentLiveBirds + (existing?.mortalityCount ?? 0)` as the editable capacity. Retain all other validators and repository upsert.
- [ ] Group primary and optional inputs using Section; preserve mortality stepper. Put save action in SafeArea above keyboard using scaffold resize behavior and a scrollable body. On failed save keep controllers intact; on success show localized confirmation and refresh caller. Respect busy/loaded guards.
- [ ] Add widget tests with fakes for prefilled values, unit round trip, retry, preserved invalid input, busy double taps and success feedback. Run `flutter test test/features/daily_logs/application/daily_log_controller_test.dart test/features/daily_logs/presentation/daily_log_screen_test.dart`; commit `feat(daily-logs): enable safe daily entry and editing`.

### Task 4: Shared Record Launcher and Financial Direction

**Files:** Create `lib/app/record_entry.dart`, `test/app/record_entry_test.dart`; modify `lib/features/finance/presentation/finance_screen.dart`, `lib/app/app_strings.dart`, `test/features/finance/presentation/finance_screen_test.dart`.

**Interfaces:** Define `enum RecordEntryKind { dailyLog, expense, income }`; `Future<RecordEntryKind?> showRecordEntryPicker(BuildContext context)` renders three localized choices. Define `Future<void> openRecordEntry(BuildContext context, {required RecordEntryKind kind, required DashboardController controller, required CurrencyUnit currencyUnit, required FeedUnit feedUnit, required WaterUnit waterUnit})`. Add optional `FinanceDirection initialDirection = FinanceDirection.expense` to FinanceScreen and initialize screen state from it.

- [ ] Add a picker widget test and income-initialization test. Core picker interaction:

```dart
await tester.tap(find.text(AppStrings.recordIncome));
await tester.pumpAndSettle();
expect(selectedKind, RecordEntryKind.income);
```

- [ ] Run the two named test files and verify failures before implementation.
- [ ] Implement the three labeled/icon sheet rows, then resolve the current active flock via controller.flockRepository at action time. If none exists, explain and route to existing flock creation instead of opening an invalid form. Resolve live count from dailyLogController.watchMetrics(...).first before daily entry; surface read errors and guard context.mounted after awaits.
- [ ] Route to existing DailyLogScreen or FinanceScreen with selected direction/units. Never duplicate persistence logic. Restyle finance grouping/save position with shared components; preserve import/edit/date/payment flows.
- [ ] Run picker and finance screen tests including cancel, no flock, changed flock and read failure cases; commit `feat(entry): add shared daily and finance recording launcher`.

### Task 5: Home and Bottom Navigation

**Files:** Modify `lib/app/app_shell.dart`, `lib/features/dashboard/presentation/dashboard_screen.dart`, `lib/app/design/day_band.dart`, `lib/app/app_strings.dart`, `test/app/app_shell_test.dart`, `test/features/dashboard/dashboard_screen_test.dart`, `test/app/design/day_band_test.dart`.

**Interfaces:** Consume DashboardState.loggedToday and openRecordEntry from prior tasks. No new required constructor parameters for shell or dashboard. Keep two real destinations, home/reports; use a docked central FloatingActionButton and a BottomAppBar so record is an action rather than an empty tab.

- [ ] Replace existing disabled/coming-soon daily-entry expectations with tests for enabled entry, recorded edit state and central picker access from either tab. Run shell/dashboard tests to verify behavior assertions fail.
- [ ] Compose home in approved order: green farm/flock/day header, white today card, responsive flock metrics, finance summary and reminders. Keep settings, flock history/create/edit and reminder completion actions. Empty flock gets create action. Use Wrap/LayoutBuilder for metric cards to avoid narrow-screen overflow.
- [ ] Make DayBand render green identity area with readable light text and truthful status; primary recording actions use amber/dark text. Remove obsolete disabled-entry comments and labels from the active daily path. Route home daily action directly via openRecordEntry; FAB opens picker then same router.
- [ ] In dashboard lifecycle, supply an injectable clock/day stream to watchDashboard. Production owns a timer scheduled for next UTC day boundary and re-arms it after firing/resume; on resume recompute now and refresh subscription. Cancel timer/stream in dispose. Preserve loading/error and stale-subscription safety. Add fake-clock controller tests and bounded widget pumps for rollover/resume; no wall-clock waits.
- [ ] Run `flutter test test/app/app_shell_test.dart test/features/dashboard/dashboard_screen_test.dart test/app/design/day_band_test.dart test/features/dashboard/dashboard_controller_test.dart`; commit `feat(home): add farm overview and prominent recording actions`.

### Task 6: Reporting Consistency and Focused Acceptance

**Files:** Modify `lib/features/reports/presentation/reports_screen.dart`, `lib/app/design/chart_block.dart` and superseded design comments in touched files. Update `test/features/reports/presentation/reports_screen_test.dart`, `test/app/design/{chart_block,scaling,contrast}_test.dart`; update `test/integration_full_v1_flow_test.dart` if new daily-edit assertions are needed. No PDF changes.

- [ ] Group existing charts, filters and headline values with new card surfaces; preserve period navigation, series identities, empty/insufficient data, export and report calculations. Use flexible widths for long numbers and labels. Other screens inherit theme/Section changes; adjust only concrete overflow or readability issues found during checks.
- [ ] Add behavior/layout coverage across 360/412 widths and 1/1.5 text scales using fake streams. Check keyboard-visible save action, long farm/category names, RTL, no active flock, positive/negative money labels and reduced motion. Assert no overflow after each bounded pump:

```dart
expect(tester.takeException(), isNull);
expect(find.text(AppStrings.save), findsOneWidget);
```

- [ ] Run `flutter test test/features/reports/presentation/reports_screen_test.dart test/app/design/chart_block_test.dart test/app/design/scaling_test.dart test/app/design/contrast_test.dart test/integration_full_v1_flow_test.dart`. Only rerun earlier files after relevant subsequent modifications.
- [ ] Run `flutter analyze`, `git diff --check`, and `dart format --output=none --set-exit-if-changed` with the explicit changed Dart paths. Confirm no new inline Persian presentation literals. Review all affected callers of Section/NumberField for clipping introduced by padding changes.
- [ ] Run `flutter devices`; if a supported emulator/device exists, inspect home, sheet, daily edit, income entry, reports, settings, onboarding and backup at large text with keyboard. Capture local screenshots if available. If absent, report visual device verification as unavailable; widget checks do not substitute for it.
- [ ] Commit task files with `feat(reports): align report cards with farm interface`; report exact checks/results and any remaining device verification limitation. Do not claim measured increases in recording frequency without usage evidence.

## Plan Self-Review

Spec mapping: palette/accessibility/shared surfaces → Task 1; true today status → Task 2; safe daily editing/form feedback → Task 3; entry picker/finance → Task 4; home/navigation/day lifecycle → Task 5; reports/remaining screen consistency/acceptance → Task 6. No schema or PDF work. Public signatures above match their consumers. Inline execution is the cost-conscious default offered at handoff; review this plan before implementing.
