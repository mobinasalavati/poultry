# Report slice B — plan B1 (karnameh summary, event markers, events sheet) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add the one-line karnameh summary above the finance trend chart, a display-only event-marker row under it (with one full-width tap target that opens a sheet of the period's events), from new light data streams and pure domain functions.

**Architecture:** Three new read-only streams (`watchSales`, `watchMedicationsDone`, `watchCloseouts`) are added to `AllFarmsReportSource` and `ReportFlockFarm` gains `arrivalDate` + `initialBirds`; a pure function in `domain` turns them into a `ReportKarnameh` (summary counts + dated events with bucket index); `ReportController` computes it into a new `ReportState.karnameh` (gated by ready flags, sliced to the reported flock for farm/cycle reports); the screen renders the summary line, an LTR marker row sized to the chart, and a bottom sheet. No schema or backup change.

**Tech Stack:** Flutter 3.47, Drift, `fl_chart` (existing), existing design system (`lib/app/design/`), `flutter_test`.

**Spec:** `docs/superpowers/specs/2026-12-03-report-karnameh-design.md` — sections «روز هر رویداد و سطل‌بندی»، «منبع داده»، «خلاصهٔ کارنامه»، «رویدادها و علامت‌ها». Branch: `feat/report-karnameh` (never work on master). Plan B0 (feed hint, category tap) is already merged on this branch (`c2ce586`, `19926db`, `1814e0e`); plan B2 (PDF) comes after this one and will reuse `application/report_karnameh_text.dart` (Task 5) — keep that file free of Flutter widgets.

## Global Constraints

- Money is displayed **unsigned**: only through `formatMoney` / `MoneyValue`; never a visible `-` or `−`.
- Every user-facing Persian string under `lib/features/*/presentation/` is a named constant in `lib/app/app_strings.dart`; **no inline Persian literal**. Gate (Grep tool, not `grep -P`): pattern `'[^']*[\x{0600}-\x{06FF}][^']*'` over `lib/features/*/presentation/` must return no matches. Strings used by `application/` text builders are also `AppStrings` constants.
- Design tokens only (`AppColors`, `AppSpacing`, `AppTypography`); no new hex colour, spacing value or font size. Touch targets ≥ `AppSpacing.targetMin` (48). Colour is never the only carrier of meaning: every marker has a shape **and** a letter.
- RTL stays; digits through `toPersianDigits`; layouts must not overflow at width 360 with text scale 1.5.
- **Day rule (shared):** every event day and every summary count uses `reportDay(stored)` (handles UTC day keys and old instants), converted to local midnight of the same y/m/d before `chartBucketIndex`/`chartBucketStarts`; never `difference.inDays` on local `DateTime`s (DST skew). Counting calendar days between two **UTC day keys** with `difference.inDays` (+1 when inclusive) is exact and allowed. **Range bounds are also read with `reportDay`** (`reportDay(range.start)` inclusive, `reportDay(range.end)` exclusive), never `dayKeyOf`: a closed cycle's range is built from the raw stored `arrivalDate`/`closedAt` (see `reports_screen.dart` `_customStart`/`_customEnd`), which may be an old instant such as `2026-02-10T20:30Z`.
- A component gaining a small backward-compatible optional parameter is fine; changing what existing callers render is not.
- Tests: only the targeted files named per task (never the whole suite); no `testWidgets` wired to a real Drift `.watch()` (use fakes, or plain `test()` for Drift); known baseline failure elsewhere: only `app_shell_test.dart` 'mobile shell fits width 360.0/412.0 scale 1.5'.
- `dart format` only the files you changed and **check `git diff --stat` afterwards**: if it reformatted unrelated old lines of an existing file, restore that file and re-apply only your change. Stage explicit paths (never `git add -A`). Conventional Commits; every commit message ends with the line `Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>`. Do not install any APK.

## Review Focus

1. **Old instant vs day key, per event kind:** a stored `20:30Z` instant (shows on the next local day on a UTC+3:30 phone) and an exact UTC-midnight key must land on the same logical day rule for all of arrival, closeout, sale, medication-done, mortality and the expense count (Task 3 pins it with both input shapes).
2. **Denominator edge cases:** a flock mid-month, the gap between two cycles, days after a close, future days, zero active days, and a daily log on a day the flock was not active must never produce a negative «بدون ثبت» or a fabricated zero (Task 3).
3. **Cross-flock leakage:** two flocks with a high-mortality day on the same date are two events, never summed; a farm/cycle report never shows another flock's sale/medication/closeout/arrival (Tasks 3, 4).
4. **Chart empty but events exist:** a period with an arrival and mortality but no finance entries still shows the marker row (with its own bucket labels) and opens the sheet (Task 9).
5. **Closed cycle with old-instant bounds:** a cycle whose `closedAt`/`arrivalDate` are old instants (e.g. `20:30Z`) still shows its own «پ» and «ج» events and the right `activeDays` (Task 3).
6. **Tap geometry and crowding:** a tap at x = 0, one pixel inside the right edge, on an **empty** bucket (no glyph there) and with a single bucket resolves to a valid bucket; with ~40 buckets (long custom range) glyphs shrink instead of overlapping and the row stays one ≥ 48 dp target (Task 7).

---

### Task 1: Shared day helpers

**Files:**
- Create: `lib/features/reports/domain/report_days.dart`
- Modify: `lib/features/reports/domain/report_financial_calculations.dart` (remove the private helpers and `reportDay`, import/re-export from the new file)
- Test: create `test/features/reports/domain/report_days_test.dart`

**Interfaces:**
- Produces: `DateTime reportDay(DateTime stored)` (unchanged behaviour: `shownDay`), `DateTime dayKeyOf(DateTime local)` (UTC key of the local y/m/d), `DateTime localMidnightOf(DateTime key)` (local midnight of the key's y/m/d). `report_financial_calculations.dart` keeps exporting `reportDay` via `export 'report_days.dart' show reportDay;` so existing imports keep compiling.

- [ ] **Step 1: Write the failing tests** — `report_days_test.dart`: `reportDay(DateTime.utc(2026,1,5))` equals `DateTime.utc(2026,1,5)`; `reportDay` of an instant `DateTime.utc(2026,1,5,20,30)` equals the key of its **local** y/m/d (`DateTime.utc(local.year, local.month, local.day)` computed from `.toLocal()` in the test, so it is zone-independent); `dayKeyOf(DateTime(2026,3,2,23,59))` equals `DateTime.utc(2026,3,2)`; `localMidnightOf(DateTime.utc(2026,3,2))` equals `DateTime(2026,3,2)` and `.isUtc` is false.
- [ ] **Step 2: Run to verify fail** — `flutter test test/features/reports/domain/report_days_test.dart` → FAIL (file/functions missing).
- [ ] **Step 3: Implement** — move the bodies as they are; delete the private `_dayKeyOf`/`_localMidnightOf` and use the new public names inside `report_financial_calculations.dart`.
- [ ] **Step 4: Verify** — `flutter test test/features/reports/domain/report_days_test.dart test/features/reports/domain/report_financial_calculations_test.dart` → PASS (the existing financial calculation tests must pass unchanged).
- [ ] **Step 5: Analyze, format (changed files only), commit** — `flutter analyze` on changed files: `No issues found!`.

```bash
git add lib/features/reports/domain/report_days.dart lib/features/reports/domain/report_financial_calculations.dart test/features/reports/domain/report_days_test.dart
git commit -m "refactor(reports): share the report day helpers"
```
(append the Co-Authored-By trailer)

---

### Task 2: Source models, streams and flock info

**Files:**
- Create: `lib/features/reports/domain/report_event_models.dart` (the three light source types only; event/summary types come in Task 3 in the same file)
- Modify: `lib/features/reports/domain/report_financial_models.dart` (`ReportFlockFarm` gains `arrivalDate`, `initialBirds`)
- Modify: `lib/features/reports/data/all_farms_report_source.dart` (interface + Drift impl)
- Modify: `test/support/farm_fakes.dart` (`FakeAllFarmsReportSource`)
- Modify (compile fixes only): every existing test constructing `ReportFlockFarm` — note `report_financial_calculations_test.dart` uses `const ReportFlockFarm(...)`: a `DateTime` field makes `const` impossible there, so drop `const` (and from the surrounding `const [...]` lists); and `_LateSource` in `test/features/reports/application/report_controller_test.dart` (~line 1080), which implements `AllFarmsReportSource` and needs the three new methods returning `Stream.value(const [])`
- Modify: the doc comment on `ReportFlockFarm` (`report_financial_models.dart`, «used only by the all-farms comparison») — it now also feeds the karnameh
- Test: `test/features/reports/data/all_farms_report_source_test.dart`

**Interfaces:**
- Produces (all with `==`/`hashCode`, `const` constructors, in `report_event_models.dart`):
  - `ReportSale({required FlockId flockId, required DateTime date, required int birds, required MoneyRial amount})` — `date` is the stored `saleDate`.
  - `ReportMedicationDone({required FlockId flockId, required String title, required DateTime scheduledAt, required DateTime completedAt})`.
  - `ReportCloseout({required FlockId flockId, required DateTime closedAt})`.
- `ReportFlockFarm({required FlockId flockId, required FarmId farmId, required String farmName, required DateTime arrivalDate, required int initialBirds})` (both new fields join `==`/`hashCode`).
- `AllFarmsReportSource` gains `Stream<List<ReportSale>> watchSales()`, `Stream<List<ReportMedicationDone>> watchMedicationsDone()` (rows with `status == completed`, `kind == medication`, non-null `completedAt`), `Stream<List<ReportCloseout>> watchCloseouts()`; `watchFlockFarms` fills the two new fields from the `flocks` row. Dates are returned UTC (`.toUtc()` on every Drift-read date).
- `FakeAllFarmsReportSource({…, this.sales = const [], this.medicationsDone = const [], this.closeouts = const []})` — each `watch…()` is `Stream.value(list)`; existing constructor arguments keep working.

- [ ] **Step 1: Write the failing tests** (plain `test()` against `newTestDatabase()` like the file's existing tests; reuse its seeding helpers): sales rows → `ReportSale` with birds/amount/UTC date; a `pending` medication, a `completed` **health**, and a `completed` medication → only the completed medication is returned, with title/scheduledAt/completedAt; two closeout rows → two `ReportCloseout`; `watchFlockFarms` items now carry `initialBirds` and `arrivalDate` of the flock row. Inserting a `flock_sales` row needs an existing `financial_entries` row (FK + unique `financialEntryId`): add a small local helper in this test file that inserts the entry then the sale. Add `==` tests for the three types in a small `report_event_models_test.dart`.
- [ ] **Step 2: Run** — `flutter test test/features/reports/data/all_farms_report_source_test.dart` → FAIL (compile errors).
- [ ] **Step 3: Implement** — the types, the interface methods, the Drift queries (`flockSales`, `scheduleItems` filtered by `kind.equals(ScheduleKind.medication.name)` and `status.equals(ScheduleStatus.completed.name)` and `completedAt.isNotNull()`, `flockCloseouts`), the fake; then fix every existing `ReportFlockFarm(...)` call site in tests (compile-guided; use `arrivalDate: DateTime.utc(2026, 1, 1)`, `initialBirds: 1000`).
- [ ] **Step 4: Verify** — `flutter test test/features/reports/data/all_farms_report_source_test.dart test/features/reports/domain/report_financial_calculations_test.dart test/features/reports/application/report_controller_test.dart` → PASS.
- [ ] **Step 5: Analyze, format, commit** — analyze the changed lib and test files.

```bash
git add lib/features/reports/domain/report_event_models.dart lib/features/reports/domain/report_financial_models.dart lib/features/reports/data/all_farms_report_source.dart test/support/farm_fakes.dart test/features/reports
git commit -m "feat(reports): stream sales, done medications and closeouts for the karnameh"
```
(append the trailer; `git add test/features/reports` only after checking `git status` shows nothing unrelated there)

---

### Task 3: Pure karnameh calculation (events + summary)

**Files:**
- Modify: `lib/features/reports/domain/report_event_models.dart` (add event/summary types)
- Create: `lib/features/reports/domain/report_karnameh_calculations.dart`
- Test: create `test/features/reports/domain/report_karnameh_calculations_test.dart`

**Interfaces:**
- Consumes: Task 1 (`reportDay`, `dayKeyOf`, `localMidnightOf`), Task 2 types, `chartBucketStarts`/`chartBucketIndex`/`ChartBucketUnit`, `ReportRange`, `DailyLog`, `FinancialEntry`, `FinanceDirection`.
- Produces in `report_event_models.dart`:
  - `enum ReportEventKind { arrival, closeout, sale, medication, highMortality }` — declaration order is the marker order ج پ ف و ت.
  - `final class ReportEvent` (`==`/`hashCode`): `kind`, `day` (local midnight), `bucket` (int), `flockId`, `farmName` (String?, **null** when the report is for one farm — only the all-farms builder input sets it), `count` (int?: initial birds / birds sold / dead birds), `amount` (MoneyRial?, sale only), `title` (String?, medication), `scheduledDay` (DateTime? local midnight, medication only and only when it differs from `day`).
  - `final class KarnamehSummary` (`==`/`hashCode`): `recordedDays` (int), `activeDays` (int), `sales`, `medications`, `expenses` (ints).
  - `final class ReportKarnameh` (`==`/`hashCode` with list equality): `summary`, `events` (sorted by `day`, then kind order, then `flockId.value`; `FlockId` is not `Comparable`).
- Produces in `report_karnameh_calculations.dart`:
  - `const double highMortalityDailyFraction = 0.005;` (named constant, doc comment: 0.5 % of the flock's initial birds per day).
  - `ReportKarnameh buildReportKarnameh({required List<ReportFlockFarm> flocks, required List<DailyLog> logs, required List<ReportSale> sales, required List<ReportMedicationDone> medications, required List<ReportCloseout> closeouts, required List<FinancialEntry> entries, required int recordedDays, required ReportRange range, required ChartBucketUnit unit, required DateTime today})` — `recordedDays` is supplied by the caller (the controller passes its own `scoped.length`); the other inputs are **unscoped** (everything of the scope; the function filters by day); `flocks` is the scope's flock list (one item for farm/cycle reports, all for all-farms); items whose `flockId` is not in `flocks` are ignored.

**Rules (all pinned by the tests below):**
- In-range = `reportDay(stored)` ≥ `reportDay(range.start)` and < `reportDay(range.end)` (**not** `dayKeyOf` — see Global Constraints). `rangeLastDay` = the day before `reportDay(range.end)`; `todayKey = calendarDay(today)` (as `reportAsOf` does). `bucket = chartBucketIndex(localMidnightOf(day), range, unit)`.
- Events: arrival = day of `arrivalDate` (flock-level, `count` = initialBirds); closeout = day of `closedAt`; sale = day of `date` (`count` = birds, `amount`); medication = day of `completedAt` (`title`; `scheduledDay` when `reportDay(scheduledAt)` differs); highMortality = per flock **per day**: that flock's summed mortality on the day `>= highMortalityDailyFraction × initialBirds` and `> 0`. `farmName` comes from the flock item.
- Summary: `sales` = in-range sale count; `medications` = in-range done-medication count; `expenses` = in-range expense entries by `reportDay(entryDate)`; `recordedDays` = in-range logs of in-scope flocks, where *in-range* for a log uses the **same predicate the controller uses for `dailyRecordCount`** (`range.contains(log.date)`), so the fraction's numerator always equals the number printed in the daily section (the builder takes `recordedDays` as a parameter, see Task 4); `activeDays` = Σ over flocks of the calendar days in `[max(arrivalDay, rangeStartDay), min(endDay, rangeLastDay, todayKey)]` where `endDay` = the day of the flock's **latest** closeout (the table has no uniqueness on flock), else `todayKey` (inclusive; computed on UTC day keys with `difference.inDays + 1`, 0 when the interval is empty).

- [ ] **Step 1: Write the failing tests** (pure `test()`; helper builders for flock/log/sale/medication/closeout/entry; range = a custom 2026-01-01..2026-01-31 with `ChartBucketUnit.day`, `today` = 2026-02-15 unless stated):
  - each of the five event kinds lands on the right `day` and `bucket` (e.g. sale on Jan 10 → bucket 9);
  - **threshold boundary:** `initialBirds: 1000`, mortality 5 → event, 4 → none, 0 → never (even with `initialBirds: 0`); a flock whose mortality sums to 5 only across two *different* flocks gets no event;
  - **two flocks, same day, both ≥ threshold → two events** (distinct `flockId`s, not one summed);
  - **old closed cycle:** a flock with closeout, logs, arrival and a completed medication but no sales → events arrival, closeout, medication, highMortality and no `sale`;
  - `ReportMedicationDone` of a `health` kind is never produced here (the source filters), but a medication completed on a different day than scheduled gets `scheduledDay`, and the same day gets `null`;
  - **day key vs old instant for every kind:** for each of arrival/closeout/sale/medication `completedAt`/log date/expense `entryDate`, run once with `DateTime.utc(2026,1,10)` and once with `DateTime.utc(2026,1,9,20,30)` (build the expected day as `reportDay`-equivalent from `.toLocal()` in the test so it is zone-independent) and assert the event/summary count falls in the same bucket the rule predicts;
  - **denominator:** flock arrived Jan 11, still open, today after the range → `activeDays` 21; flock closed Jan 20 → `activeDays` 10 (arrival Jan 11); two cycles with a gap → only their days; range entirely after `today` → 0; range entirely before arrival → 0; two simultaneous flocks → `activeDays` is the sum (unit is flock-days); `recordedDays` is exactly the value passed in (the builder does not recount logs); a log on a non-active day does not change `activeDays`; a closed cycle whose range bounds are old instants (`ReportRange(start: DateTime.utc(2026,1,1), end: DateTime.utc(2026,2,10,20,30).add(const Duration(days: 1)))` with `closedAt: DateTime.utc(2026,2,10,20,30)`) still has its «پ» event and the matching `activeDays`; a flock with two closeouts uses the later one.
- [ ] **Step 2: Run** — `flutter test test/features/reports/domain/report_karnameh_calculations_test.dart` → FAIL (compile errors).
- [ ] **Step 3: Implement** the types and `buildReportKarnameh` per the rules above (one pass per source; group mortality by `(flockId, day key)`; sort the events once).
- [ ] **Step 4: Verify** — same command → PASS.
- [ ] **Step 5: Analyze, format, commit.**

```bash
git add lib/features/reports/domain/report_event_models.dart lib/features/reports/domain/report_karnameh_calculations.dart test/features/reports/domain/report_karnameh_calculations_test.dart
git commit -m "feat(reports): compute the karnameh summary and events"
```
(append the trailer)

---

### Task 4: `ReportState.karnameh` and the controller

**Files:**
- Modify: `lib/features/reports/domain/report_models.dart` (`ReportState.karnameh`, `==`, `hashCode`)
- Modify: `lib/features/reports/application/report_controller.dart`
- Test: `test/features/reports/application/report_controller_test.dart`

**Interfaces:**
- Consumes: Task 2 streams, Task 3 `buildReportKarnameh`, `ReportFlockFarm`.
- Produces: `ReportState({…, ReportKarnameh? karnameh})` — null only in the empty "no flock" state; included in `operator ==` and `hashCode`.

**Behaviour:**
- Three new ready flags named `karnamehSalesReady`, `karnamehMedicationsReady`, `karnamehCloseoutsReady` (not `closeoutsReady`, which is one letter from the existing `closeoutReady`) gate `emit()` exactly like `allocationsReady`; the three streams are subscribed in **both** scopes through one `subscribeKarnamehSources(source)` helper called next to `subscribeAllocations` (global subscriptions, torn down in `onCancel`).
- Flock list passed to the builder: all-farms → `flockFarms`; farm/cycle → a single `ReportFlockFarm(flockId: flock.id, farmId: flock.farmId, farmName: farmName ?? '', arrivalDate: flock.arrivalDate, initialBirds: flock.initialBirds)` for the reported flock (so other flocks' events are dropped by the builder's flock filter). Pass `today` (the existing `clock`-derived value), the unscoped `logs`, `financeEntries`, the three lists and `recordedDays: scoped.length` (the same `scoped` list that gives `dailyRecordCount`).

- [ ] **Step 1: Write the failing tests** (the file's fakes; use `FakeAllFarmsReportSource(sales:…, medicationsDone:…, closeouts:…)`): (a) a farm report with a sale of flock-1 and a sale of flock-2 → `state.karnameh!.summary.sales == 1` and events contain only flock-1's; (b) all-farms report with the same sources and two `ReportFlockFarm` → both sales counted, each event carries its `farmName`; (c) **ready flags:** extend the file's `_LateSource` (~line 1080) with three `StreamController`s (`sales`, `medicationsDone`, `closeouts`) and, for **each** of the three, write a test in the style of the existing 'late allocations delay the first state' test (~lines 1014–1040): until that one stream emits, `states` stays empty after `Future.delayed(100ms)`; after `add(const [])` one state arrives; (d) a closed-cycle report (`FarmReportScope` with `flockId`) includes that flock's arrival and closeout events; (e) `state.karnameh!.summary.recordedDays == state.dailyRecordCount` in the all-farms, farm and closed-cycle scopes; (f) `ReportState ==`: two states identical except `karnameh` are not equal, and equal ones are (so `distinct()` re-emits a change).
- [ ] **Step 2: Run** — `flutter test test/features/reports/application/report_controller_test.dart` → the new tests FAIL.
- [ ] **Step 3: Implement** per Behaviour; the empty "no flock" `ReportState` keeps `karnameh: null`.
- [ ] **Step 4: Verify** — `flutter test test/features/reports/application/report_controller_test.dart test/features/reports/domain` → PASS.
- [ ] **Step 5: Analyze, format, commit.**

```bash
git add lib/features/reports/domain/report_models.dart lib/features/reports/application/report_controller.dart test/features/reports/application/report_controller_test.dart
git commit -m "feat(reports): add the karnameh to the report state"
```
(append the trailer)

---

### Task 5: Karnameh text builders (pure)

**Files:**
- Create: `lib/features/reports/application/report_karnameh_text.dart` (pure Dart + `AppStrings`, no Flutter widgets; plan B2's PDF reuses it)
- Modify: `lib/app/app_strings.dart`
- Test: create `test/features/reports/application/report_karnameh_text_test.dart`

**Interfaces:**
- Consumes: Task 3 types, `toPersianDigits`, `groupThousands`, `formatMoney`, `formatJalali`.
- Produces:
  - `final class KarnamehSegment { const KarnamehSegment(this.text, {this.warning = false}); final String text; final bool warning; }`
  - `String karnamehSummaryPrefix({required bool isDaily})` — `reportsKarnamehDayPrefix` when daily, else `reportsKarnamehPeriodPrefix` (so the PDF does not repeat the logic).
  - `List<KarnamehSegment> karnamehSummarySegments(KarnamehSummary summary, {required bool isAllFarms})` — order: recorded days `'n از d <unit>'` (unit = `reportsKarnamehDaysRecordedSuffix`, or `reportsKarnamehFlockDaysRecordedSuffix` when `isAllFarms`), then the warning segment `'m روز بدون ثبت'` (only when `m = activeDays − recordedDays > 0`, `warning: true`), then sales, medications, expenses (each only when > 0). The printed numerator is `min(recordedDays, activeDays)` (a log on a day before the flock's recorded arrival must not read «۳۱ از ۳۰»). `activeDays == 0` drops the recorded/missing segments; if nothing else exists the single segment is `reportsKarnamehNoActiveFlock`. Every number is `toPersianDigits(groupThousands('$n'))` (flock-days in a yearly all-farms report exceed 999).
  - `String reportEventLetter(ReportEventKind)`, `String reportEventName(ReportEventKind)`, `String reportEventDetail(ReportEvent event, CurrencyUnit unit)` (sale: birds + unsigned amount; medication: title, plus `reportsEventScheduledOnPrefix` + Jalali scheduled day when `scheduledDay != null`; highMortality: dead count; arrival: `reportsEventInitialBirdsPrefix` + count; closeout: `reportsEventCloseoutDetail`), `String reportEventSemanticsLabel(ReportEvent event, CurrencyUnit unit, {required bool withFarm})` (Jalali day + name + detail [+ farm name when `withFarm` and non-null]).
- New `AppStrings` constants (exact names; values are the spec's wording): `reportsKarnamehPeriodPrefix = 'این بازه: '`, `reportsKarnamehDayPrefix = 'این روز: '`, `reportsKarnamehOf = ' از '`, `reportsKarnamehDaysRecordedSuffix = ' روز ثبت‌شده'`, `reportsKarnamehFlockDaysRecordedSuffix = ' روزِ گله ثبت‌شده'`, `reportsKarnamehMissingSuffix = ' روز بدون ثبت'`, `reportsKarnamehSalesSuffix = ' فروش'`, `reportsKarnamehMedicationSuffix = ' واکسن/دارو انجام‌شده'`, `reportsKarnamehExpensesSuffix = ' هزینه'`, `reportsKarnamehNoActiveFlock = 'در این بازه گله‌ای فعال نبود'`, `reportsKarnamehSeparator = ' · '`; event letters `reportEventLetterArrival='ج'`, `…Closeout='پ'`, `…Sale='ف'`, `…Medication='و'`, `…HighMortality='ت'`; names `reportEventNameArrival='جوجه‌ریزی'`, `…Closeout='پایان دوره'`, `…Sale='فروش'`, `…Medication='واکسن/دارو انجام‌شده'`, `…HighMortality='تلفات زیاد'`; detail fragments `reportsEventBirdsSuffix=' پرنده'`, `reportsEventDeadSuffix=' قطعه تلفات'`, `reportsEventInitialBirdsPrefix='تعداد اولیه: '`, `reportsEventScheduledOnPrefix='روز برنامه: '`, `reportsEventCloseoutDetail='پایان دوره'`; and for the all-farms relabel `reportsRecordedFlockDaysLabelPrefix = 'تعداد روزِ گلهٔ ثبت‌شده: '`.

- [ ] **Step 1: Write the failing tests** — the spec example (`recorded 28, active 30, sales 3, medications 2, expenses 14`) yields segments that joined with the separator read `۲۸ از ۳۰ روز ثبت‌شده · ۲ روز بدون ثبت · ۳ فروش · ۲ واکسن/دارو انجام‌شده · ۱۴ هزینه`, the missing segment has `warning: true`; all-farms uses the flock-day unit; `recorded == active` → no missing segment; `recorded 31, active 30` → prints `۳۰ از ۳۰` and no missing segment; `active == 0` with sales → no recorded/missing segment; `active == 0` and nothing else → exactly `[reportsKarnamehNoActiveFlock]`; zero sales/medications/expenses omitted; a 1,234 flock-day count prints `۱,۲۳۴`; no text contains `-`/`−`. Event builders: sale detail has birds and unsigned money (rial and toman units); medication detail with and without `scheduledDay`; highMortality, arrival, closeout details; `reportEventSemanticsLabel` contains day, name, detail, and the farm name only when `withFarm`; letters and names are five distinct values each; `karnamehSummaryPrefix` both ways.
- [ ] **Step 2: Run** — `flutter test test/features/reports/application/report_karnameh_text_test.dart` → FAIL (compile errors).
- [ ] **Step 3: Implement** the builders and the constants.
- [ ] **Step 4: Verify** — same command → PASS.
- [ ] **Step 5: Analyze, format, commit.**

```bash
git add lib/features/reports/application/report_karnameh_text.dart lib/app/app_strings.dart test/features/reports/application/report_karnameh_text_test.dart
git commit -m "feat(reports): add the karnameh text builders"
```
(append the trailer)

---

### Task 6: Summary line on the screen

**Files:**
- Create: `lib/features/reports/presentation/report_karnameh_summary.dart`
- Modify: `lib/features/reports/presentation/reports_screen.dart` (insert the line at the top of the «روند مالی» section, before the first `ChartBlock`; relabel the all-farms recorded-days line)
- Test: create `test/features/reports/presentation/report_karnameh_summary_test.dart`; extend `reports_screen_test.dart`

**Interfaces:**
- Consumes: Task 5 (`karnamehSummarySegments`, `karnamehSummaryPrefix`, `reportsRecordedFlockDaysLabelPrefix`), `ReportState.karnameh`.
- Produces: `ReportKarnamehSummaryLine({required KarnamehSummary summary, required bool isAllFarms, required bool isDaily, super.key})` — a `Wrap` of `Text`s; the separator `reportsKarnamehSeparator` is **appended to the end of the preceding segment's text** (never a separate `Wrap` child, so a wrapped line never starts with «·»); the warning segment is a `Text.rich` in `AppColors.rust` (words, not colour alone). Hidden when `report.karnameh == null`.

- [ ] **Step 1: Write the failing tests** — widget (`pumpUiPreview`, 360 wide, scale 1.5): the line does not overflow, shows the daily prefix when `isDaily` and the period prefix otherwise, and the missing segment's `Text.rich` style colour is `AppColors.rust`; no line of the wrapped text starts with the separator (the first `Text` of each `Wrap` run is not a separator-only widget — assert there is no `Text` whose data is exactly `reportsKarnamehSeparator`). Screen (use `_widenViewportForFinanceSection`, `_pumpReports`, and find the trend block with `find.widgetWithText(ChartBlock, AppStrings.reportsTrendChartTitle)`): with a fake source holding one sale, `find.byType(ReportKarnamehSummaryLine)` is found and its top `dy` < the trend `ChartBlock`'s top `dy`; in an all-farms report the daily section label starts with `reportsRecordedFlockDaysLabelPrefix`, in a single-farm report with `reportsRecordedDaysLabelPrefix`.
- [ ] **Step 2: Run** — the two test files → FAIL.
- [ ] **Step 3: Implement** the widget and the two screen edits.
- [ ] **Step 4: Verify** — `flutter test test/features/reports/presentation/report_karnameh_summary_test.dart test/features/reports/presentation/reports_screen_test.dart` → PASS.
- [ ] **Step 5: Analyze, Persian-literal gate, format (check diff stat), commit.**

```bash
git add lib/features/reports/presentation/report_karnameh_summary.dart lib/features/reports/presentation/reports_screen.dart test/features/reports/presentation/report_karnameh_summary_test.dart test/features/reports/presentation/reports_screen_test.dart
git commit -m "feat(reports): show the karnameh summary above the trend chart"
```
(append the trailer)

---

### Task 7: Event marker row

**Files:**
- Create: `lib/features/reports/presentation/report_event_markers.dart`
- Modify: `lib/app/app_strings.dart` (`reportsEventsRowLabelPrefix = 'رویدادهای این بازه: '`)
- Test: create `test/features/reports/presentation/report_event_markers_test.dart`

**Interfaces:**
- Consumes: `ReportEvent`, `ReportEventKind`, `reportEventLetter`/`reportEventName` (Task 5), `AppColors`/`AppSpacing`/`AppTypography`.
- Produces:
  - `int bucketIndexAtX(double dx, double width, int bucketCount)` — `⌊dx ÷ (width / n)⌋` clamped to `0..n-1` (`n ≤ 0` → 0; `width ≤ 0` → 0).
  - `ReportEventGlyph({required ReportEventKind kind, required double size})` — **public** from this file (the sheet in Task 8 reuses it) — and `ReportEventMarkerRow({required List<ReportEvent> events, required int bucketCount, required void Function(int bucket) onTap, super.key})` — display-only. Wrapped in `Directionality(textDirection: TextDirection.ltr)`; `bucketCount` equal-width slots (`Expanded`); each slot stacks (vertically, ≤ 5) one glyph per kind present in that bucket in `ReportEventKind` order; glyph = shape + letter, all inside `ExcludeSemantics`; the whole row is one `GestureDetector(behavior: HitTestBehavior.opaque, …)` inside a `LayoutBuilder` (so empty slots are hit too and the width is `constraints.maxWidth`; the row is `SizedBox(width: double.infinity)`), `onTapUp` → `onTap(bucketIndexAtX(details.localPosition.dx, constraints.maxWidth, bucketCount))` inside a `ConstrainedBox(minHeight: AppSpacing.targetMin)` and one `Semantics(button: true, label: '${AppStrings.reportsEventsRowLabelPrefix}${toPersianDigits('${events.length}')}', onTap: () => onTap(<first bucket that has events>), excludeSemantics: true)`.
  - Shapes (distinct per kind): arrival circle, closeout rounded rectangle, sale diamond (`StarBorder.polygon(sides: 4)`), medication hexagon (`StarBorder.polygon(sides: 6)`), highMortality triangle (`StarBorder.polygon(sides: 3)`) filled with `AppColors.rust`; the other four use `chartSeries1..4` fills with a contrasting letter colour from tokens. Glyph side = `min(AppSpacing.lg, slotWidth)`; the letter is drawn only when the side ≥ `AppSpacing.md` (shape-only otherwise), via `FittedBox` so text scale cannot grow it.

- [ ] **Step 1: Write the failing tests** — `bucketIndexAtX`: `(0, 300, 10) → 0`, `(299.9, 300, 10) → 9`, `(300, 300, 10) → 9` (edge clamp), `(-5, 300, 10) → 0`, `(100, 300, 1) → 0`, `(1, 0, 5) → 0`. Widget (via `pumpUiPreview`, 360 wide): with events in buckets 0 and 2 of 3, the glyph of bucket 0 sits **left** of the glyph of bucket 2 (`tester.getCenter`); one slot holding all five kinds shows five glyphs in the order ج پ ف و ت (letters read top to bottom by `dy`); tapping at the row's left edge reports bucket 0, one pixel inside its right edge (`getTopRight(row) + Offset(-1, height / 2)`; `Rect.contains` excludes the exact edge) reports `n-1`, the middle slot reports 1, and a tap on an **empty** slot (no glyph in it) still reports that slot's index (use `tester.tapAt` with computed offsets); the row's height ≥ 48; with semantics on, exactly one button node with the label `reportsEventsRowLabelPrefix + ۵` for 5 events and no glyph text in the semantics tree (`find.bySemanticsLabel('ج')` finds nothing); with 40 buckets no overflow (`takeException` null) and every glyph's width ≤ slot width; text scale 1.5 at 360 → no overflow.
- [ ] **Step 2: Run** — `flutter test test/features/reports/presentation/report_event_markers_test.dart` → FAIL.
- [ ] **Step 3: Implement** per Interfaces.
- [ ] **Step 4: Verify** — same command → PASS.
- [ ] **Step 5: Analyze, Persian-literal gate, format, commit.**

```bash
git add lib/features/reports/presentation/report_event_markers.dart lib/app/app_strings.dart test/features/reports/presentation/report_event_markers_test.dart
git commit -m "feat(reports): add the event marker row"
```
(append the trailer)

---

### Task 8: Events sheet

**Files:**
- Create: `lib/features/reports/presentation/report_events_sheet.dart`
- Modify: `lib/app/app_strings.dart` (`reportsEventsSheetTitle = 'رویدادهای این بازه'`, `reportsEventsNoneMessage = 'در این بازه رویدادی ثبت نشده است.'`)
- Test: create `test/features/reports/presentation/report_events_sheet_test.dart`

**Interfaces:**
- Consumes: `ReportEvent`, `chartBucketLabel`, `ChartBucketUnit`, Task 5 text builders, `formatJalali` (as `LedgerRow` uses it), `ReportEventGlyph` (public, Task 7).
- Produces: `ReportEventsSheet({required List<ReportEvent> events, required ChartBucketUnit unit, required List<DateTime> bucketStarts, required int initialBucket, required bool isAllFarms, required CurrencyUnit currencyUnit})` and `Future<void> showReportEventsSheet({required BuildContext context, …same…})` (`showModalBottomSheet`, `isScrollControlled: true`, `SafeArea`, `AppSpacing.lg` padding like `showCategoryEntriesSheet`). Content: title, then events **grouped by bucket** (header = `chartBucketLabel(unit, bucketStarts[b], b)`), each row = glyph + name + `reportEventDetail` + Jalali day [+ farm name when `isAllFarms`], one `Semantics(label: reportEventSemanticsLabel(..., withFarm: isAllFarms))` per row. After first layout the group of `initialBucket` (or the nearest following bucket that has events) is scrolled into view with `Scrollable.ensureVisible`; if no bucket at or after `initialBucket` has events, the nearest **earlier** one. The content is a plain `SingleChildScrollView` + `Column` (like `report_category_sheet.dart`), **not** a lazy `ListView.builder`, so every group's `GlobalKey.currentContext` exists. Each event row is `Semantics(label: reportEventSemanticsLabel(...), excludeSemantics: true)` so the child texts are not read twice. Read-only; empty list shows `reportsEventsNoneMessage`.

- [ ] **Step 1: Write the failing tests** (`pumpUiPreview`, a `Scaffold` that opens the sheet from a button, or the widget directly inside a scroll view): events across 12 buckets with **4 events per bucket** (so the content is certainly taller than the 860 dp test view) → opening at bucket 8 puts that bucket's header inside the viewport (`tester.getTopLeft(header).dy` between 0 and the view height) while bucket 0's header is not visible; one row per event; farm name shown only when `isAllFarms`; semantics label of a sale row contains the day, the name `reportEventNameSale`, the birds and the unsigned money (no `-`/`−` in any `Text`); medication row shows `reportsEventScheduledOnPrefix` when `scheduledDay != null`; 360 wide at scale 1.5 → no overflow; empty list → the none message.
- [ ] **Step 2: Run** — `flutter test test/features/reports/presentation/report_events_sheet_test.dart` → FAIL.
- [ ] **Step 3: Implement** per Interfaces.
- [ ] **Step 4: Verify** — same command → PASS.
- [ ] **Step 5: Analyze, Persian-literal gate, format, commit.**

```bash
git add lib/features/reports/presentation/report_events_sheet.dart lib/features/reports/presentation/report_event_markers.dart lib/app/app_strings.dart test/features/reports/presentation/report_events_sheet_test.dart
git commit -m "feat(reports): add the events sheet"
```
(append the trailer)

---

### Task 9: Wire the row and sheet into the screen; acceptance test; docs

**Files:**
- Modify: `lib/features/reports/presentation/reports_screen.dart` (`_financeTrendChart`)
- Test: `test/features/reports/presentation/reports_screen_test.dart`; extend `test/integration_financial_report_test.dart`
- Modify: `CLAUDE.md` (one sentence: slice B1 implemented on `feat/report-karnameh`), `docs/superpowers/specs/2026-12-03-report-karnameh-design.md` status line (B1 implemented)

**Behaviour:**
- Directly under the bar chart (inside the same column, before `_chartLegend()`, and **outside** `_chartSemantics`, which wraps its child in `ExcludeSemantics` and would delete the row's button semantics), render `ReportEventMarkerRow(events: report.karnameh!.events, bucketCount: buckets.length, onTap: …)` **only when `events` is non-empty**; `onTap` calls `showReportEventsSheet` with `initialBucket`, `bucketStarts`, `isAllFarms: report.isAllFarms`, `currencyUnit: widget.currencyUnit`. The row must have the same width as the `BarChart` (put both in the same `Column` with no horizontal padding difference) and no left/right axis (already hidden).
- **Empty chart:** when `hasData` is false, `_financeTrendChart` returns the no-data text **plus**, if events exist, the marker row and below it a row of axis labels (`chartBucketAxisLabel(unit, starts, i)` for each slot, explicit `TextDirection.ltr`, same n equal slots) so the row stays readable; no events → exactly today's no-data text.
- `report.karnameh == null` → nothing new is shown.

- [ ] **Step 1: Write the failing tests** — screen tests (controller with `FakeAllFarmsReportSource` holding one sale, one done medication, one closeout, plus logs; `_widenViewportForFinanceSection` and `_pumpReports` helpers): (a) the marker row is present under the trend chart (its top `dy` ≥ the chart's bottom) and its glyph letters match the events present; (b) `tester.tapAt` at the centre of slot k (`left + (k + 0.5) · W / n`) opens exactly one `ReportEventsSheet` with `initialBucket == k` (`find.byWidgetPredicate((w) => w is ReportEventsSheet && w.initialBucket == k)`; real scrolling is covered in Task 8); (c) **empty chart + events** (no finance entries, one arrival event) → no-data text, marker row **and** its bucket labels are present, tap opens the sheet; (d) no events → no `ReportEventMarkerRow`; (e) no `Text` anywhere contains `-`/`−`; (f) 360 wide, scale 1.5 → `takeException` null with the summary line, the row and an open sheet. Integration: add a **separate `group` with its own `setUp` (fresh database)** in `integration_financial_report_test.dart` — a sale through `DriftSalesRepository` also creates an income `financial_entries` row and would break the existing `receivable`/`farmResults`/`unreviewedIncomeCount` expectations if put in the shared setup. Use plain `test()`. Record the sale in January 2026 (the file's fixed range); insert the schedule row **directly** with `kind: medication`, `status: completed`, `completedAt: DateTime.utc(2026, 1, 12)` (do not call `ScheduleRepository.complete`, which stamps `DateTime.now()` and would fall outside the range). Assert on the all-farms report: `summary.sales == 1`, `summary.medications == 1`, exactly one `highMortality` event (≥ 0.5 % of that flock's initial birds) with the right `flockId` and `farmName`; and on the other farm's report: no event of the first farm's flock.
- [ ] **Step 2: Run** — `flutter test test/features/reports/presentation/reports_screen_test.dart --plain-name "event"` (new tests named with "event") → FAIL.
- [ ] **Step 3: Implement** the screen change and the docs sentences.
- [ ] **Step 4: Verify (whole slice)** — `flutter test test/features/reports test/integration_financial_report_test.dart test/features/daily_logs/presentation/daily_log_screen_test.dart` → PASS (all targeted reports tests; the known `app_shell_test` baseline is outside this set). Then `flutter build apk --debug` → builds (do **not** install it).
- [ ] **Step 5: Analyze, Persian-literal gate, format (check diff stat), commit.**

```bash
git add lib/features/reports/presentation/reports_screen.dart test/features/reports/presentation/reports_screen_test.dart test/integration_financial_report_test.dart CLAUDE.md docs/superpowers/specs/2026-12-03-report-karnameh-design.md
git commit -m "feat(reports): show event markers and the events sheet on the trend chart"
```
(append the trailer)

---

## Self-review (done)

- **Spec coverage:** shared day rule → Task 1 + Task 3 tests; sources (`ReportSale`, light medication type, closeouts, `ReportFlockFarm` extension, no 4th stream) → Task 2; per-scope slicing and ready flags and `ReportState ==` → Task 4; summary line rules (denominator, «روزِ گله», rust words, zero cases, counts, daily prefix) → Tasks 3, 5 + 6; events and marker order ج پ ف و ت, one glyph per kind per bucket, ت daily per flock, old closed cycle no «ف» → Tasks 3 + 7; LTR display-only row with one ≥ 48 dp target, semantics, `ExcludeSemantics` glyphs → Task 7, row shown when chart empty → Task 9; sheet grouped by bucket opened at the tapped one with farm name in all-farms and unsigned amounts → Task 8; tests listed in the spec's «آزمون و پذیرش» (domain/controller/widget/integration) → Tasks 3, 4, 5–9. PDF and the new hint were handled/deferred (B2, B0).
- **Type consistency:** `ReportSale`/`ReportMedicationDone`/`ReportCloseout`/`ReportFlockFarm`(+2 fields), `ReportEvent`, `KarnamehSummary`, `ReportKarnameh`, `buildReportKarnameh`, `ReportState.karnameh`, `karnamehSummarySegments`, `reportEvent*` builders, `ReportEventMarkerRow`, `bucketIndexAtX`, `ReportEventsSheet`/`showReportEventsSheet` are named identically in every task that uses them.
- **Rulings pre-made here (the spec left them open):** `recordedDays` always equals `dailyRecordCount` (same predicate, passed in by the controller); a log on a non-active day (e.g. before a corrected arrival date) still counts there, but the printed numerator is `min(recordedDays, activeDays)` and «بدون ثبت» never goes negative, so the line never reads «۳۱ از ۳۰»; glyph shrink / shape-only rule for crowded rows; the high-mortality threshold is `0.005`; the marker row's `Semantics.onTap` opens the first bucket that has events.
- **Verified by the plan review (fl_chart 1.2.0, `bar_chart_data_extension.dart:82-92`):** with `spaceAround` and hidden left/right axes bar group `i` is centred at `(i + 0.5)·W/n`, so equal slots under the chart line up with the bars; a measurement test is optional.
- **Out of scope here (later plans):** PDF (B2). B2 must also print the new all-farms label `reportsRecordedFlockDaysLabelPrefix` in place of `reportsRecordedDaysLabelPrefix` (`report_pdf_service.dart` prints the latter today) and reuse `karnamehSummaryPrefix`/`karnamehSummarySegments`/`reportEvent*` from Task 5.
