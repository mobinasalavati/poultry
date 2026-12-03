# Financial Report Implementation Plan (part 3, slice A)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The Reports screen separates «نتیجه بر اساس ثبت‌ها» from «دریافت و پرداخت», shows receivable/payable balances with overdue deals and the count of unreviewed deals, and offers a collapsed «نمودارهای مالی بیشتر» block (cumulative two-line result chart, farm comparison).

**Architecture:** Two new read-only methods on the existing `AllFarmsReportSource` (settlement documents' allocations with the document date, and flock→farm names — the source is already injected at every `ReportController` construction site, so no site changes) feed a pure-Dart calculation, `buildReportFinancials`, whose result the existing `ReportController` adds to `ReportState` (`financials`). The balances/flows are computed from the *unfiltered* entry list the controller already holds plus the allocations; the balance date comes from an injectable clock (never from the screen's anchor day). No table, column, backup or migration change. The screen gets three small presentation files instead of growing `reports_screen.dart`.

> Revised after an independent Opus review of the first draft (2026-12-03): clock instead of `now` for the balance date; page-only title constant (PDF heading untouched); ledger streams merged into `AllFarmsReportSource`; acceptance scenario made legal under `findSettlementViolation`; value equality on every element type; collapsible `Section` header; label-collision guard for existing screen tests; missing tests added.

**Tech Stack:** Flutter, Drift (read-only joins), fl_chart (cumulative line chart only), manual DI in `lib/app/app.dart`.

**Spec:** `docs/superpowers/specs/2026-12-03-financial-report-design.md` (parent: `2026-12-02-sales-credit-settlement-reports-design.md`, bands 3.1 + 3.3). Branch: `feat/financial-report` (already created; never work on master).

## Global Constraints

- Persian-only UI; every user-facing literal under `lib/features/*/presentation/` is an `AppStrings` constant. Gate: `grep -rnP "'[^']*[\x{0600}-\x{06FF}][^']*'" lib/features/*/presentation/` returns nothing.
- Only design tokens (`AppColors`, `AppSpacing`, `AppTypography`); compose from `Section`, `MetricRow`, `ChartBlock`, `MoneyValue`, `chart_palette`. No new hex colour, spacing or font size.
- Money is integer rial, **displayed unsigned** through `formatMoney` / `MoneyValue`; a negative result is conveyed by the words «زیان»/«خالص پرداختی», never by a `-`. Colour is never the only carrier of meaning (solid vs dashed line, words).
- Missing data is «اطلاعات کافی نیست» (`AppStrings.insufficientData`), never a zero or a flat line.
- Day comparisons use the local calendar day of a stored date through `shownDay` (`lib/core/date/day_key.dart`); never compare raw instants for settlement dates.
- "Today" comes from an injectable clock, never from `now` (the screen sends the *selected anchor day*, e.g. the 1st of an earlier month, as `now`).
- No schema/backup change (schema stays v5, backup format v4). **No PDF change** — in particular `AppStrings.reportsFinanceSectionTitle` (`'گزارش مالی'`, printed by `report_pdf_service.dart:152`) keeps its value; the screen uses new constants. No `dart format` on whole directories — format only the files you touched.
- Tests: real collaborators where cheap; **no `testWidgets` with a real Drift `.watch()`** (use fakes); real-DB tests are plain `test()`. Layout test: width 360, text scale 1.5, no overflow.
- Run only targeted tests per task; the final task runs `flutter analyze` and the reports/finance directories.
- Commits: Conventional Commits ending with `Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>`; stage explicit paths (never `git add -A`).

## Review Focus

Inputs the spec implies but the per-feature tests would not otherwise exercise (each is pinned by a named test below):

1. A settlement document that pays deals of two farms: the all-farms report counts it once; a one-farm report counts only that farm's share. (Task 1, `shared document is counted once for all farms and per share for one farm`)
2. The current month, viewed mid-month: the balance date is today, not the month's last day, and a deal due later this month is **not** overdue; a due date equal to the balance date is not overdue either. A **past** month reached with ◀ (the screen then sends the 1st of that month as `now`) uses that month's last day, not its 1st. (Task 1, `balance date is today for a range that ends in the future` and `due on the balance date is not overdue`; Task 3, `balance date ignores the anchor day and follows the clock`)
3. A range with no entries and no documents (or entirely in the future): no cumulative points and `hasCumulativeData == false` so the UI says «اطلاعات کافی نیست» instead of drawing a flat line. (Task 1 and Task 5)
4. Old entries/documents stored as an instant (not UTC midnight) on a UTC+3:30 phone must land on the day the farmer sees. Day keys in tests are built with `DateTime.utc(y, m, d)`; only the instant test uses a local-time instant (`DateTime(2026, 1, 12, 9).toUtc()`), which is the same local day in every timezone. (Task 1, `an instant-dated entry belongs to its local day`)
5. Huge amounts and a loss at 360 dp / text scale 1.5: no overflow, no minus sign anywhere. (Task 4, `financial sections fit 360 at scale 1.5 and show no minus sign`)
6. Existing screen tests find rows by exact semantic label/text (`هزینه: ۱,۰۰۰ تومان` with `findsOneWidget`, `reports_screen_test.dart:228/418/769`). Entries are `unreviewed` by default, so the new unreviewed rows appear in almost every screen test: their prefix carries the count (`هزینه: ۱ مورد، `) so no old label is duplicated. (Task 4, run the whole `presentation/` directory)

---

## File Structure

| File | Responsibility |
|---|---|
| `lib/features/reports/domain/report_financial_models.dart` (new) | Value types: `ReportAllocation`, `ReportFlockFarm`, `DirectionBalance`, `CumulativePoint`, `FarmResult`, `ReportFinancials` |
| `lib/features/reports/domain/report_financial_calculations.dart` (new) | Pure `buildReportFinancials`, `reportAsOf`, `reportDay` |
| `lib/features/reports/domain/report_chart_data.dart` (modify) | Make bucket helpers public: `chartBucketStarts`, `chartBucketIndex` |
| `lib/features/reports/data/all_farms_report_source.dart` (modify) | `AllFarmsReportSource` gains `watchAllocations()` and `watchFlockFarms()`; `DriftAllFarmsReportSource` implements them |
| `lib/features/reports/domain/report_models.dart` (modify) | `ReportState.financials` |
| `lib/features/reports/application/report_controller.dart` (modify) | Optional `clock`; subscribe to the allocation (and flock-farm) streams; compute `financials` in `emit` |
| `lib/app/design/section.dart` (modify) | Optional, backward-compatible collapsible header (`onTitleTap`, `expanded`) |
| `lib/app/app_strings.dart` (modify) | New `reports*` strings (Task 4/5); `reportsFinanceSectionTitle` untouched |
| `lib/features/reports/presentation/report_financial_sections.dart` (new) | `ReportCashFlowSection`, `ReportBalancesSection`, `ReportMoreChartsSection` |
| `lib/features/reports/presentation/report_cumulative_chart.dart` (new) | `CumulativeResultChart` |
| `lib/features/reports/presentation/report_farm_comparison.dart` (new) | `FarmComparisonBars` |
| `lib/features/reports/presentation/reports_screen.dart` (modify) | Split the finance section; insert the new sections |
| `test/support/farm_fakes.dart` (modify) | `FakeAllFarmsReportSource` gains `allocations`, `flockFarms`, `setAllocations`, `hasAllocationListener` |

`lib/app/app.dart` and the ~15 `ReportController(` construction sites do **not** change (the source is already injected; `clock` is optional).

Rulings recorded in the spec's «تصمیم‌های من» stand. Additional calls made while planning (the executor ledgers any deviation):
- Allocations carry only `entryId`, `date`, `amount`; the report slices by the *entry ids it already holds* (direction comes from the entry). This is equivalent to the spec's farm/flock/direction fields and needs no extra joins; the flock→farm names come from `watchFlockFarms`, used only by the all-farms report.
- The cumulative chart stops at the balance date (buckets that start after the balance date are dropped) so the future never reads as a flat «nothing happened» tail. Each point is the running total **at the end of its bucket**; the running total is zero before the first bucket, and the chart draws a zero baseline. The captions say «از ابتدای بازه جمع زده می‌شوند», not «از صفر شروع می‌شوند».
- «سررسیدگذشته» is reported per direction (receivable and payable separately).
- The farm-comparison block is shown only when ≥ 2 farms have an entry in the range.
- A farm (or cycle) report only holds that flock's entries, so its balances cover **that cycle only**: the balances subtitle says so (a different string than the all-farms report). The unreviewed block counts only entries *inside the range* and is titled «… این بازه» to avoid implying it matches the balances' wider scope.
- Cash paid at creation owns an origin document dated with `dealDay` (UTC day), while the report buckets by `shownDay` (local day). For an *old instant-dated* entry the two can differ by one day on a UTC+3:30 phone (the document may land in the neighbouring bucket). Accepted; not worth a data change.

---

### Task 1: Pure financial calculation

**Files:**
- Create: `lib/features/reports/domain/report_financial_models.dart`, `lib/features/reports/domain/report_financial_calculations.dart`
- Modify: `lib/features/reports/domain/report_chart_data.dart` (rename private `_bucketStarts`/`_bucketIndex` to public `chartBucketStarts`/`chartBucketIndex`; update the four internal call sites; no behaviour change)
- Test: `test/features/reports/domain/report_financial_calculations_test.dart`

**Interfaces:**
- Consumes: `FinancialEntry`, `FinanceDirection`, `EntrySettlementState` (`finance_models.dart`); `ReportRange`, `ChartBucketUnit`; `shownDay` (`core/date/day_key.dart`); `MoneyRial`; `FlockId`, `FarmId`.
- Produces (exact):

```dart
final class ReportAllocation {
  const ReportAllocation({required this.entryId, required this.date, required this.amount});
  final String entryId; final DateTime date; final MoneyRial amount; // date = settlement document date
}
// EVERY value type below (ReportAllocation, ReportFlockFarm, DirectionBalance, CumulativePoint,
// FarmResult, ReportFinancials) gets value ==/hashCode over all fields (lists element-wise):
// ReportState.== is used by the controller's .distinct(), and tests compare states.
final class ReportFlockFarm {
  const ReportFlockFarm({required this.flockId, required this.farmId, required this.farmName});
  final FlockId flockId; final FarmId farmId; final String farmName;
}
final class DirectionBalance {            // one direction's open position
  const DirectionBalance({required this.remaining, required this.overdueCount, required this.overdueAmount});
  final MoneyRial remaining; final int overdueCount; final MoneyRial overdueAmount;
}
final class CumulativePoint {             // signed rials; display unsigned
  const CumulativePoint({required this.start, required this.recordsRial, required this.moneyRial});
  final DateTime start; final int recordsRial; final int moneyRial;
}
final class FarmResult {
  const FarmResult({required this.farmId, required this.farmName, required this.resultRial});
  final FarmId farmId; final String farmName; final int resultRial; // income − expense, signed
}
final class ReportFinancials {
  const ReportFinancials({required this.asOf, required this.receipts, required this.payments,
    required this.receivable, required this.payable,
    required this.unreviewedIncomeCount, required this.unreviewedIncome,
    required this.unreviewedExpenseCount, required this.unreviewedExpense,
    required this.cumulative, required this.farmResults});
  final DateTime asOf;                    // UTC day key, the balance date
  final MoneyRial receipts, payments;     // documents dated inside the range
  final DirectionBalance receivable, payable;
  final int unreviewedIncomeCount, unreviewedExpenseCount;
  final MoneyRial unreviewedIncome, unreviewedExpense;
  final List<CumulativePoint> cumulative; // one per bucket up to asOf
  final List<FarmResult> farmResults;     // empty unless flockFarms was given
  int get netFlowRial;                    // receipts − payments (signed)
  bool get hasCumulativeData;             // cumulative.isNotEmpty
  // value ==/hashCode over every field (lists element-wise), as ReportState needs it
}
DateTime reportDay(DateTime stored);                       // = shownDay(stored): a UTC day key of the day the farmer sees
DateTime reportAsOf(ReportRange range, DateTime today);    // UTC day key of min(range's last local day, calendarDay(today)); `today` is the clock's value, NOT the screen anchor
ReportFinancials buildReportFinancials({
  required List<FinancialEntry> entries,        // ALL entries of the reported scope, not range-filtered
  required List<ReportAllocation> allocations,  // may include other scopes' allocations; sliced by entry id
  required ReportRange range,
  required ChartBucketUnit unit,
  required DateTime asOf,
  List<ReportFlockFarm>? flockFarms,            // non-null ⇒ build farmResults (all-farms report)
});
```

Semantics (the calculation the signatures do not determine):
- Build once: `Map<String, FinancialEntry>` of the **tracked** entries, and the allocations grouped by `entryId` (O(n + m); never a nested entries×allocations loop — `emit` runs on every log/entry change).
- Only allocations whose `entryId` belongs to a tracked entry in `entries` count; the rest (other scopes, unreviewed entries, unknown ids) are ignored without error (this is what makes a two-farm document count once in the all-farms report and per share in a one-farm report).
- `receipts`/`payments`: allocation amounts whose `reportDay(date)` lies in `[day key of range.start, day key of range.end)` (the day keys of the range's local midnights), summed by the *entry's* direction (income → receipts, expense → payments).
- Balances: for each tracked entry with `reportDay(entryDate) <= asOf`: `remaining = amount − Σ allocations with reportDay(date) <= asOf`. If `remaining > 0` add to its direction's `remaining` (income → `receivable`, expense → `payable`); it is overdue when `dueDate != null && reportDay(dueDate) < asOf` (strictly before) → `overdueCount += 1`, `overdueAmount += remaining`. Deals older than the range are included.
- Unreviewed: entries not tracked with `range.contains(entryDate)` (the same test the existing summary uses), counted and summed by direction.
- `cumulative`: bucket starts from `chartBucketStarts(range, unit)`, keep those with `start <= asOf`. Per bucket: records delta = Σ (income − expense) of **all** entries (unreviewed included) with `range.contains(entryDate)` and `reportDay(entryDate) <= asOf`, bucketed by `chartBucketIndex(reportDay(entryDate), range, unit)` (the same local-day key as documents); money delta = Σ (receipts − payments) of in-range documents with `reportDay(date) <= asOf`, bucketed by `chartBucketIndex(reportDay(date), range, unit)`; both then running-summed (zero before the first bucket; each point is the total at the end of its bucket). Empty list when no item was counted.
- `farmResults`: group in-range entries (all, unreviewed included) by the farm of their flock via `flockFarms`; an entry whose flock is missing from `flockFarms` (a race between the two streams) is skipped silently; only farms with at least one in-range entry; sorted by `resultRial` descending then `farmName`.

- [ ] **Step 1: Write the failing tests** in `report_financial_calculations_test.dart`, using helpers that build tracked/unreviewed `FinancialEntry` (`settlementState`, `dueDate`, `direction`, `flockId`) and `ReportAllocation`s. All day keys via `DateTime.utc(y, m, d)`; only the instant test uses a local-time instant. Tests (names are the contract):
  - `receipts and payments count only documents dated inside the range`: income deal 1000 on 2026-01-05, receipt 400 on 2026-01-10, receipt 100 on 2026-02-02; range Jan → `receipts == 400`, `payments == 0`; `netFlowRial == 400`.
  - `net flow is negative when more was paid than received` → `netFlowRial == -250` (payments 250, receipts 0).
  - `balances are as of the balance date and include deals older than the range`: deal dated before the range, receipt after `asOf` is ignored (remaining = full amount), receipt on/before `asOf` reduces it.
  - `balance date is today for a range that ends in the future`: range = whole month, `today` mid-month ⇒ `reportAsOf` returns today's day key and a deal dated after today is not in the balance.
  - `due on the balance date is not overdue`: due == asOf → `overdueCount == 0`; due the day before → `overdueCount == 1`, `overdueAmount == remaining`.
  - `a fully settled deal is not a balance and not overdue`.
  - `unreviewed deals are counted in the range but not in any balance or flow`: two unreviewed (one income, one expense) in range, one outside → counts/sums by direction; `receipts == 0`, `receivable.remaining == 0`.
  - `shared document is counted once for all farms and per share for one farm`: one document with allocations to entry A (farm 1) 300 and entry B (farm 2) 200; all entries given → `receipts == 500`; only entry A given (the allocations list still holds both) → `receipts == 300`.
  - `an instant-dated entry belongs to its local day`: entry date `DateTime(2026, 1, 12, 9).toUtc()` and a range that starts 2026-01-12 local → the entry is inside the range and `reportDay` returns the day key 2026-01-12 (`DateTime.utc(2026, 1, 12)`); same for a document dated `DateTime(2026, 1, 12, 0, 30).toUtc()` (local 00:30 is the UTC 11th on a UTC+3:30 phone, still the 12th for the farmer).
  - `cumulative lines accumulate per bucket and each point is the end-of-bucket total`: four buckets b0..b3 — records +1000 in b1, −400 in b3, money +600 in b2 ⇒ `recordsRial` series `[0,1000,1000,600]`, `moneyRial` `[0,0,600,600]`; unreviewed entries count in the records line.
  - `cumulative drops buckets after the balance date`: month range, weekly unit, `asOf` inside the second bucket ⇒ every `point.start` is `<= asOf`, and `points.length == chartBucketStarts(range, unit).where((s) => !s.isAfter(asOf)).length` and is smaller than the total bucket count.
  - `no entries and no documents in range gives no cumulative data`: `hasCumulativeData == false`; same when every in-range item is dated after `asOf`.
  - `farm results rank farms by result and skip farms without entries`: three farms, one with no in-range entry, one loss → order and signed values; with `flockFarms == null` → empty list.
  - `an entry whose flock is unknown to flockFarms is skipped without error` (farmResults omit it; totals still count it).
  - `reportAsOf picks the earlier of the range's last day and today` (past month → last day of that month).
  - `a part-paid overdue payable keeps only the remainder`: expense deal 1000, payment 300, due the day before `asOf` ⇒ `payable.remaining == 700`, `overdueCount == 1`, `overdueAmount == 700`.
  - `a deal without a due date is never overdue` (`dueDate == null`, remaining > 0 ⇒ `overdueCount == 0`).
  - `an allocation pointing at an unreviewed or unknown entry is ignored` (`receipts == 0`, no throw).
  - `value equality: two financials built from the same input are equal` (covers every element type; `hashCode` equal too).
- [ ] **Step 2: Run** `flutter test test/features/reports/domain/report_financial_calculations_test.dart` — Expected: FAIL (files/symbols missing).
- [ ] **Step 3: Implement** the models and `reportDay`, `reportAsOf`, `buildReportFinancials` as specified above; make the two bucket helpers public (rename only) and confirm `report_chart_data_test` still passes.
- [ ] **Step 4: Run** `flutter test test/features/reports/domain/` — Expected: all pass (new + existing chart-data tests).
- [ ] **Step 5: Commit**

```powershell
dart format lib/features/reports/domain/report_financial_models.dart lib/features/reports/domain/report_financial_calculations.dart test/features/reports/domain/report_financial_calculations_test.dart
git add lib/features/reports/domain/report_financial_models.dart lib/features/reports/domain/report_financial_calculations.dart lib/features/reports/domain/report_chart_data.dart test/features/reports/domain/report_financial_calculations_test.dart
git commit -m "feat(reports): calculate cash flow, balances and cumulative result" -m "Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>"
```

---

### Task 2: Allocation and flock-farm streams on `AllFarmsReportSource`

**Files:**
- Modify: `lib/features/reports/data/all_farms_report_source.dart`, `test/support/farm_fakes.dart`
- Test: `test/features/reports/data/all_farms_report_source_test.dart` (existing file; append — plain `test()` over `newTestDatabase()`, read with `.first`)

**Interfaces:**
- Consumes: `db.AppDatabase`, tables `settlements`, `settlementAllocations`, `flocks`, `farms`; `ReportAllocation`, `ReportFlockFarm` (Task 1).
- Produces:

```dart
abstract interface class AllFarmsReportSource {
  Stream<List<FinancialEntry>> watchEntries();      // existing
  Stream<List<DailyLog>> watchLogs();               // existing
  Stream<List<ReportAllocation>> watchAllocations(); // every document allocation of every flock (despite the class name, farm reports use it too)
  Stream<List<ReportFlockFarm>> watchFlockFarms();   // every flock with its farm's name (archived farms included)
}
// DriftAllFarmsReportSource implements both new methods.
// test/support/farm_fakes.dart
final class FakeAllFarmsReportSource implements AllFarmsReportSource {
  FakeAllFarmsReportSource({this.entries = const [], this.logs = const [],
    List<ReportAllocation> allocations = const [], this.flockFarms = const []});
  void setAllocations(List<ReportAllocation> allocations); // pushes to the open watchAllocations streams
  bool get hasAllocationListener;                          // true while a watchAllocations stream is listened to
  // watchAllocations(): yields the current list first, then every later setAllocations (broadcast);
  // watchFlockFarms(): Stream.value(flockFarms) like the existing fakes.
}
```

- [ ] **Step 1: Write the failing tests** (append to `all_farms_report_source_test.dart`). Seed with the helpers in `test/support/` (`newTestDatabase()`, `seedActiveFlock()`); look at `test/integration_counterparty_settlement_test.dart` for how deals and documents are written — use the real `SettlementRepository`/`FinanceRepository` rather than raw inserts. Tests: `allocations carry the document date and the share`: a deal of 1000 paid 400 on a later day via a document → one `ReportAllocation(entryId, date == that day, amount == 400)` (compare `date.toUtc()`); `a document paying two deals yields one allocation per deal`; `deleting a document removes its allocations`; `moving a document's share to another deal shows the new entry id`; `flock farms list every flock with its farm name, archived farms included`. Fake: `FakeAllFarmsReportSource.setAllocations pushes to an open watchAllocations stream` and `hasAllocationListener is false after the subscription is cancelled`.
- [ ] **Step 2: Run** `flutter test test/features/reports/data/all_farms_report_source_test.dart` — Expected: FAIL (methods missing).
- [ ] **Step 3: Implement** the two Drift methods with typed joins (`select(settlementAllocations).join([innerJoin(settlements, …)]).watch()` and `select(flocks).join([innerJoin(farms, …)]).watch()`); call `.toUtc()` on the document date (CLAUDE.md: Drift returns local-flagged dates). Extend `FakeAllFarmsReportSource` (a broadcast `StreamController`, wrapped so each `watchAllocations` call yields the current list first).
- [ ] **Step 4: Run** the test file and `flutter analyze test/support lib/features/reports` — Expected: PASS / no issues (the existing `report_controller_test` compiles unchanged).
- [ ] **Step 5: Commit**

```powershell
dart format lib/features/reports/data/all_farms_report_source.dart test/features/reports/data/all_farms_report_source_test.dart test/support/farm_fakes.dart
git add lib/features/reports/data/all_farms_report_source.dart test/features/reports/data/all_farms_report_source_test.dart test/support/farm_fakes.dart
git commit -m "feat(reports): stream settlement allocations and flock farms to reports" -m "Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>"
```

---

### Task 3: Controller and state wiring

**Files:**
- Modify: `lib/features/reports/domain/report_models.dart`, `lib/features/reports/application/report_controller.dart`
- Test: `test/features/reports/application/report_controller_test.dart` (new tests appended). `lib/app/app.dart` and the existing `ReportController(` construction sites stay unchanged (`clock` is optional).

**Interfaces:**
- Consumes: Task 1 (`buildReportFinancials`, `reportAsOf`, `bucketUnitFor`), Task 2 (`watchAllocations`, `watchFlockFarms`, `FakeAllFarmsReportSource`).
- Produces: `ReportController({…, DateTime Function()? clock})` (null ⇒ `DateTime.now`; the constructor stays `const`); `ReportState.financials` — `final ReportFinancials? financials;` (null only for the empty "no flock" state), included in `==` and `hashCode`.

Behaviour: in `emit`, `financials = buildReportFinancials(entries: financeEntries /* unfiltered */, allocations: allocations, range: range, unit: bucketUnitFor(period), asOf: reportAsOf(range, (clock ?? DateTime.now)()), flockFarms: isAllFarms ? flockFarms : null)`; `today` is sampled once beside `range`, **never** derived from `now` (the screen sends the selected anchor day as `now`). The allocation stream is global, so it is subscribed **once, outside the flock generation**: in `start()` for a `FarmReportScope` (before `followFlocks`) and in `subscribeAllFarms` for the all-farms scope (which also subscribes `watchFlockFarms`); the subscriptions go into a list cancelled by `onCancel`, and `onActiveFlockChanged` does not reset `allocationsReady` / `flockFarmsReady` (`flockFarmsReady` starts `true` for a farm-scope report). `emit` waits for them like for the other streams (a late source emits nothing until it answers). The empty "no active flock" state is emitted directly and does not wait.

- [ ] **Step 1: Write the failing tests** (append to `report_controller_test.dart`, same fake-repository style, `FakeAllFarmsReportSource(allocations: …)`):
  - `farm report fills financials from the flock's deals and allocations`: tracked income deal 1000 (flock A), allocation 400 inside the range → `state.financials!.receipts == 400`, `receivable.remaining == 600`.
  - `farm report ignores another flock's allocations`: an allocation for an entry id not held by flock A does not change `receipts`.
  - `all-farms report counts a shared document once and lists every farm's result`: two farms' entries, matching `flockFarms` → `receipts` counted once, `farmResults.length == 2`.
  - `financials follow a new allocation without resubscribing`: `source.setAllocations(...)` after the first emission → next state has the new `receipts`; the flock's other streams are not re-subscribed.
  - `balance date ignores the anchor day and follows the clock`: monthly period, `now` = the 1st of last month, `clock` = today (fixed in the test) → `financials.asOf` is the **last day of last month**, and a deal dated on the 20th of last month is in `receivable`; with `now` = today and `clock` = the 10th of this month → `asOf` is the 10th.
  - `custom period uses customStart and customEnd` (as in `integration_full_v1_flow_test.dart:327`: `customStart: DateTime.utc(...)`): `financials` covers that range.
  - `late allocations delay the first state`: a source whose `watchAllocations` has not answered yet → no state is emitted until it answers (use a `StreamController` source).
  - `cancelling the report stream cancels the allocation subscription`: `source.hasAllocationListener` is true while listening and false after `cancel()`.
  - `no active flock still emits an empty state with null financials`.
- [ ] **Step 2: Run** `flutter test test/features/reports/application/report_controller_test.dart` — Expected: FAIL (compile error: `clock`/`financials` unknown).
- [ ] **Step 3: Implement** the optional constructor parameter, state field, subscriptions and `emit` change. Existing tests keep their expectations (the fake's allocations default to empty).
- [ ] **Step 4: Run** `flutter test test/features/reports/application/ test/app/wiring/money_round_trip_test.dart test/app/app_shell_test.dart test/integration_full_v1_flow_test.dart` — Expected: pass except the two known baseline failures in `app_shell_test.dart` (`mobile shell fits width 360.0/412.0 scale 1.5`, overflow by 4 px, identical on master). Note `money_round_trip_test.dart` is `@Skip` (`KNOWN_ISSUES.md`): this run only proves it still compiles. Then `flutter analyze` — no issues.
- [ ] **Step 5: Commit**

```powershell
dart format lib/features/reports/domain/report_models.dart lib/features/reports/application/report_controller.dart test/features/reports/application/report_controller_test.dart
git add lib/features/reports/domain/report_models.dart lib/features/reports/application/report_controller.dart test/features/reports/application/report_controller_test.dart
git commit -m "feat(reports): add financial position to the report state" -m "Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>"
```

---

### Task 4: Records / cash flow / balances sections on the screen

**Files:**
- Create: `lib/features/reports/presentation/report_financial_sections.dart` (`ReportCashFlowSection`, `ReportBalancesSection`; `ReportMoreChartsSection` arrives in Task 5)
- Modify: `lib/app/app_strings.dart`, `lib/features/reports/presentation/reports_screen.dart` (`_reportCards`)
- Test: `test/features/reports/presentation/report_financial_sections_test.dart` (widgets pumped directly with a hand-built `ReportFinancials`; no controller), plus one screen-level test appended to `reports_screen_test.dart`

**Interfaces:**
- Consumes: `ReportFinancials` (Task 1), `ReportState.financials` (Task 3), `formatMoney`, `MoneyValue`, `MetricRow`, `Section`, `formatJalali`.
- Produces: `ReportCashFlowSection({required ReportFinancials financials, required CurrencyUnit currencyUnit})`, `ReportBalancesSection({required ReportFinancials financials, required CurrencyUnit currencyUnit, required bool isAllFarms})` — both `Section`s; keys: `report-cash-flow`, `report-balances`, `report-unreviewed`.

Screen layout (`_reportCards`): the existing finance `Section` is **split**. Section 1 keeps the income / expense / profit lines and the daily transactions list, now titled with the **new** constant `reportsRecordsSectionTitle` («نتیجه بر اساس ثبت‌ها») with a muted subtitle line; then `ReportCashFlowSection`, then `ReportBalancesSection` (both skipped when `report.financials == null`, i.e. no flock), then (Task 5) the more-charts section, then a new `Section` «روند مالی» holding the two existing charts (`_financeTrendChart`, `_expenseCategoryChart`, unchanged). `reportsFinanceSectionTitle` (`گزارش مالی`) is **not touched**: the PDF prints it. Screen tests that find the old section by the literal «گزارش مالی» must be updated to `reportsRecordsSectionTitle`.

New `AppStrings` constants (names are the contract; the Persian copy may be polished but keeps its meaning):

| Constant | Value |
|---|---|
| `reportsRecordsSectionTitle` (new; `reportsFinanceSectionTitle` stays `گزارش مالی`) | `نتیجه بر اساس ثبت‌ها` |
| `reportsRecordsSubtitle` | `بر اساس تاریخ هر معامله؛ شامل معاملات تسویه‌نشده و بررسی‌نشده` |
| `reportsTrendSectionTitle` | `روند مالی` |
| `reportsCashFlowSectionTitle` | `دریافت و پرداخت` |
| `reportsCashFlowSubtitle` | `بر اساس تاریخ سند دریافت یا پرداخت در این بازه؛ موجودی بانکی نیست` |
| `reportsReceivedLabelPrefix` / `reportsPaidLabelPrefix` | `دریافت‌شده: ` / `پرداخت‌شده: ` |
| `reportsNetReceivedLabelPrefix` / `reportsNetPaidLabelPrefix` / `reportsNetZeroLabelPrefix` | `خالص دریافتی: ` / `خالص پرداختی: ` / `گردش خالص: ` |
| `reportsBalancesTitlePrefix` (rendered with the Jalali balance date after it) | `طلب و بدهی تا ` |
| `reportsBalancesSubtitle` (all-farms report) | `شامل معاملات پیش از این بازه که هنوز تسویه نشده‌اند` |
| `reportsBalancesCycleSubtitle` (farm/cycle report) | `فقط معاملات همین دوره؛ شامل معاملات پیش از این بازه که هنوز تسویه نشده‌اند` |
| `reportsReceivableLabelPrefix` / `reportsPayableLabelPrefix` | `طلب شما: ` / `بدهی شما: ` |
| `reportsOverdueLabelPrefix(int count)` | `سررسیدگذشته: ${toPersianDigits(count)} معامله، ` (a function; the money follows it) |
| `reportsNoBalanceMessage` | `طلب یا بدهی بازی نیست.` |
| `reportsUnreviewedTitle` | `معاملات بررسی‌نشدهٔ این بازه` |
| `reportsUnreviewedExplain` | `این معاملات در دریافت و پرداخت و در طلب و بدهی نیامده‌اند. وضعیتشان را در صفحهٔ مالی تعیین کنید.` |
| `reportsUnreviewedIncomeLabelPrefix(int count)` / `reportsUnreviewedExpenseLabelPrefix(int count)` | `درآمد: ${toPersianDigits(count)} مورد، ` / `هزینه: ${toPersianDigits(count)} مورد، ` (the money follows; the count is part of the prefix so it never equals the plain `هزینه: ` / `درآمد: ` summary labels the existing screen tests match exactly) |

Rules: net flow shows `reportsNetReceived…` when `netFlowRial > 0`, `reportsNetPaid…` when `< 0`, `reportsNetZero…` at 0, always through `MoneyValue` of the absolute value. The balances section is titled with the Jalali `asOf` and uses `reportsBalancesSubtitle` when `isAllFarms`, else `reportsBalancesCycleSubtitle`; when both balances are zero show `reportsNoBalanceMessage`; an overdue line appears under a balance only when its `overdueCount > 0`. The unreviewed block (key `report-unreviewed`, inside the balances section) appears only when either unreviewed count > 0, and each of its income/expense rows only when that direction's count > 0. Every row that can hold a long prefix plus a huge amount (`MoneyValue`) lives in a `Wrap`/`Expanded` so 360 dp at scale 1.5 cannot overflow.

- [ ] **Step 1: Write the failing tests** (`report_financial_sections_test.dart`, helper `pumpSection(tester, widget, {width = 360, scale = 1.0})` using `pumpUiPreview`-style RTL `MaterialApp` with `AppTheme.build()`):
  - `cash flow shows received, paid and a net-received line`; `net paid shows the net-paid label with the absolute amount` (no `-` in any `Text`).
  - `balances section shows receivable and payable with overdue lines only when overdue`.
  - `balances section says there is nothing open when both are zero`.
  - `balances section shows Persian digits for counts and the Jalali balance date in its title`; `the subtitle differs for the all-farms report and for a cycle report`.
  - `unreviewed rows do not duplicate the summary labels`: pump the section next to a `MetricRow` with `AppStrings` expense label `هزینه: ` + the same amount → `find.bySemanticsLabel('هزینه: ۱,۰۰۰ تومان')` still finds exactly one widget.
  - `unreviewed block lists counts and sums and is absent when there are none`.
  - `financial sections fit 360 at scale 1.5 and show no minus sign`: amounts of 9,999,999,999,999 rial, a negative net, overdue and unreviewed all present; `tester.takeException()` is null and `find.textContaining('-')` finds nothing (also check the Arabic minus `−`).
  - Screen-level (in `reports_screen_test.dart`): `report screen puts records, cash flow and balances before the trend charts`: build a screen with a `FakeAllFarmsReportSource(allocations: …)`; the vertical order of `reportsRecordsSectionTitle`, `reportsCashFlowSectionTitle`, `reportsBalancesTitlePrefix…`, `reportsTrendSectionTitle` is increasing (compare `tester.getTopLeft(...).dy`; view size 800×3000). `report screen without a flock shows none of the new sections` (`financials == null`).
  - PDF guard: `the PDF finance heading keeps its old text` — `expect(AppStrings.reportsFinanceSectionTitle, 'گزارش مالی')` (literal in the test; the PDF prints this constant).
- [ ] **Step 2: Run** `flutter test test/features/reports/presentation/report_financial_sections_test.dart` — Expected: FAIL (file/symbols missing).
- [ ] **Step 3: Implement** strings, the two section widgets and the `_reportCards` restructuring (the screen already passes the app currency unit to its other sections — pass the same one).
- [ ] **Step 4: Run** `flutter test test/features/reports/presentation/` (the **whole** directory: the unreviewed rows appear in nearly every screen test) and `grep -rnP "'[^']*[\x{0600}-\x{06FF}][^']*'" lib/features/*/presentation/` — Expected: tests pass (fix any test that matched the old section title literally or a now-duplicated label), grep empty.
- [ ] **Step 5: Commit**

```powershell
dart format lib/features/reports/presentation/report_financial_sections.dart test/features/reports/presentation/report_financial_sections_test.dart
git add lib/app/app_strings.dart lib/features/reports/presentation test/features/reports/presentation
git commit -m "feat(reports): show cash flow, balances and unreviewed deals" -m "Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>"
```

---

### Task 5: «نمودارهای مالی بیشتر» — cumulative result chart and farm comparison

**Files:**
- Create: `lib/features/reports/presentation/report_cumulative_chart.dart`, `lib/features/reports/presentation/report_farm_comparison.dart`
- Modify: `lib/app/design/section.dart` (collapsible header), `lib/features/reports/presentation/report_financial_sections.dart` (add `ReportMoreChartsSection`), `lib/features/reports/presentation/reports_screen.dart`, `lib/app/app_strings.dart`
- Test: `test/features/reports/presentation/report_more_charts_test.dart`, `test/app/design/section_collapsible_test.dart`

**Interfaces:**
- Consumes: `ReportFinancials.cumulative`, `.farmResults`, `.hasCumulativeData` (Task 1); `bucketUnitFor`, `chartBucketAxisLabel`, `chartBucketLabel`; `AppStrings.profitOrLossLabelPrefix(bool isLoss)`.
- Produces:

```dart
final class CumulativeResultChart extends StatelessWidget {
  const CumulativeResultChart({required this.points, required this.unit, required this.currencyUnit, super.key});
  final List<CumulativePoint> points; final ChartBucketUnit unit; final CurrencyUnit currencyUnit;
}
final class FarmComparisonBars extends StatelessWidget {
  const FarmComparisonBars({required this.results, required this.currencyUnit, super.key}); // plain proportional bars, not fl_chart
  final List<FarmResult> results; final CurrencyUnit currencyUnit;
}
final class ReportMoreChartsSection extends StatefulWidget {
  const ReportMoreChartsSection({required this.financials, required this.period, required this.isAllFarms, required this.currencyUnit, super.key});
}
```

Behaviour:
- **`Section` gains two optional, backward-compatible parameters**: `VoidCallback? onTitleTap` and `bool? expanded`. When `onTitleTap == null` (every existing caller) the widget tree is byte-for-byte what it renders today. When set, the title becomes a row — `Expanded(Text(title))` + a chevron `Icon` (`expand_more`/`expand_less` by `expanded`) — inside an `InkWell` with min height `AppSpacing.targetMin`, wrapped in `Semantics(button: true, expanded: expanded)`. No other caller changes.
- `ReportMoreChartsSection` is a `Section(title: reportsMoreChartsTitle, onTitleTap: toggle, expanded: open)`; **closed by default**, children not built while closed (tests tap `find.text(AppStrings.reportsMoreChartsTitle)`). When open: a `ChartBlock` with `CumulativeResultChart`, then — only when `isAllFarms && financials.farmResults.length >= 2` — a `ChartBlock` with `FarmComparisonBars`.
- `CumulativeResultChart`: empty `points` → `Text(AppStrings.insufficientData)` (no chart). Otherwise an `fl_chart` `LineChart` (height 180, touch disabled, no grid, no left titles) with two `LineChartBarData`: records line solid `AppColors.pine`, money line **dashed** (`dashArray`) `AppColors.ink`; a zero baseline via `extraLinesData`; Y range padded and always containing 0 (span 0 → ±1); a single point pads X by one on each side like `_mortalityTrendChart`; bottom labels from `chartBucketAxisLabel` with `interval: 1`; wrapped in the same `Semantics(label, image: true)` + `ExcludeSemantics` pattern as the other charts. Under the chart, one row per line (swatch drawn solid/dashed + name + **final value**, so the line is labelled directly without colour alone): records → `profitOrLossLabelPrefix(isLoss)` + `MoneyValue(abs)`; money → `reportsNetReceivedLabelPrefix`/`reportsNetPaidLabelPrefix` + `MoneyValue(abs)`. Each row is a `Wrap` (swatch + name, then the value) so it breaks onto a second line at 360 dp / scale 1.5 instead of overflowing.
- `FarmComparisonBars`: one row per farm — name, a bar whose length is `|result| / max|result|` of the available width (`FractionallySizedBox`; pine for ≥ 0, rust for < 0), then `profitOrLossLabelPrefix(isLoss)` + `MoneyValue(abs)`. Name above the bar so a long Persian name wraps instead of overflowing.

New strings: `reportsMoreChartsTitle` = `نمودارهای مالی بیشتر`; `reportsCumulativeChartTitle` = `نتیجهٔ تجمعی`; `reportsCumulativeChartDescription` = `خط توپر: نتیجه بر اساس ثبت‌ها. خط‌چین: پول واقعی (دریافت منهای پرداخت). هر دو از ابتدای بازه جمع زده می‌شوند.`; `reportsCumulativeRecordsLegend` = `بر اساس ثبت‌ها`; `reportsCumulativeMoneyLegend` = `پول واقعی`; `reportsCumulativeChartSemanticsLabel` = `نمودار خطی نتیجهٔ تجمعی بر اساس ثبت‌ها و پول واقعی`; `reportsFarmComparisonTitle` = `مقایسهٔ مرغداری‌ها`; `reportsFarmComparisonDescription` = `نتیجهٔ هر مرغداری بر اساس ثبت‌ها در این بازه`.

- [ ] **Step 1: Write the failing tests** (`report_more_charts_test.dart`, widgets pumped directly):
  - `more charts are collapsed by default and open on tap`: before the tap `find.byType(LineChart)` is empty; after tapping the title one `LineChart` exists; the title's semantics node reports `isButton` and `hasExpandedState`/expanded flipping false → true.
  - (`section_collapsible_test.dart`) `a Section without onTitleTap renders as before` (no `InkWell`, no `Icon` in its title row) and `a Section with onTitleTap calls it on tap and shows the chevron for its expanded state`.
  - `cumulative chart exposes its semantics label` (`find.bySemanticsLabel(AppStrings.reportsCumulativeChartSemanticsLabel)` finds one widget) and `cumulative chart legend rows wrap at 360 / scale 1.5` (no exception).
  - `cumulative chart without points says there is not enough data` (no `LineChart`, `AppStrings.insufficientData` shown).
  - `cumulative chart labels both lines with their final values and a loss reads as loss`: points ending records −400 / money +250 → texts `زیان: …` (`AppStrings.lossLabelPrefix`-based prefix) and `خالص دریافتی: …`; no `-`.
  - `cumulative chart draws the money line dashed`: the second `LineChartBarData.dashArray` is non-null and the first is null (read from the `LineChart`'s `data`).
  - `cumulative chart with a single point does not throw` (daily period).
  - `farm comparison is shown only for the all-farms report with two or more farms`: `isAllFarms: false` → absent; `true` with one result → absent; `true` with two → present.
  - `farm comparison bars scale to the largest magnitude and mark losses`: widths via `tester.getSize` of the bar boxes (keys `farm-bar-0`, `farm-bar-1`); the larger |result| fills its track, the other is proportional; the loss row shows `زیان`.
  - `more charts fit 360 at scale 1.5` with a long farm name and huge amounts: no exception.
- [ ] **Step 2: Run** `flutter test test/features/reports/presentation/report_more_charts_test.dart` — Expected: FAIL.
- [ ] **Step 3: Implement** the two widgets, `ReportMoreChartsSection`, the strings, and insert the section in `_reportCards` after `ReportBalancesSection` (null-guarded on `financials`; `isAllFarms: report.isAllFarms`).
- [ ] **Step 4: Run** `flutter test test/features/reports/presentation/ test/app/design/` (every existing `Section` user still renders the same) + the Persian-literal grep — Expected: pass / empty.
- [ ] **Step 5: Commit**

```powershell
dart format lib/app/design/section.dart lib/features/reports/presentation/report_cumulative_chart.dart lib/features/reports/presentation/report_farm_comparison.dart lib/features/reports/presentation/report_financial_sections.dart test/features/reports/presentation/report_more_charts_test.dart test/app/design/section_collapsible_test.dart
git add lib/app/design/section.dart lib/app/app_strings.dart lib/features/reports/presentation test/features/reports/presentation test/app/design/section_collapsible_test.dart
git commit -m "feat(reports): add cumulative result and farm comparison charts" -m "Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>"
```

---

### Task 6: End-to-end acceptance, docs, analyze

**Files:**
- Create: `test/integration_financial_report_test.dart` (plain `test()`, real in-memory Drift, `driftRuntimeOptions.dontWarnAboutMultipleDatabases = true`, as in `test/integration_counterparty_settlement_test.dart`)
- Modify: `CLAUDE.md` (Reports/settlement note + status: part 3 slice A implemented on `feat/financial-report`, slice B (summary, markers, help, PDF) not started), `docs/superpowers/specs/2026-12-02-sales-credit-settlement-reports-design.md` (status line for bands 3.1 + 3.3), `docs/superpowers/specs/2026-12-03-financial-report-design.md` (status line "implemented, device check pending")
- Memory: update `multi-farm-feature-state.md` with the slice-A state.

- [ ] **Step 1: Write the failing acceptance test** with the real repositories (same setup/helpers as `integration_counterparty_settlement_test.dart`: `DriftFinanceRepository`, `DriftSettlementRepository(database, now: () => now)`, `DriftCounterpartyRepository`, two farms with one active flock each) and a `ReportController` over `DriftAllFarmsReportSource` (take the first `ReportState` with `.first`; monthly period, `now` = a day inside **January 2026**, `clock: () => DateTime.utc(2026, 2, 10)` so the balance date is **2026-01-31** in any timezone; every repository `now` is later than all dates below so nothing is "in the future"). The scenario must be legal under `findSettlementViolation` (a receipt only pays `tracked` income deals **of the same counterparty**; a shared document needs a counterparty):
  - Farm 1: credit sale **A** = income 1000 on Jan 5, counterparty X, due Jan 20 (overdue at Jan 31).
  - Farm 2: credit sale **B** = income 500 on Jan 6, counterparty X, due Feb 15 (not overdue); expense deal **C** = 300 on Jan 7 paid in cash at creation (counterparty none, fully paid ⇒ origin payment document of 300); an **unreviewed** income 200 on Jan 8 (a plain entry without `settlement`, like an Excel import).
  - One **shared receipt** of 550 on Jan 10, counterparty X, shares 400 → A and 150 → B.
  
  Assertions:
  - **Farm 1 report:** `receipts == 400`, `payments == 0`, `receivable.remaining == 600`, `receivable.overdueCount == 1`, `receivable.overdueAmount == 600`, `payable.remaining == 0`, `unreviewedIncomeCount == 0`, `farmResults` empty.
  - **Farm 2 report:** `receipts == 150` (its share only), `payments == 300`, `receivable.remaining == 350`, `receivable.overdueCount == 0`, `unreviewedIncomeCount == 1`, `unreviewedIncome == 200` — and the 200 is in neither `receipts` nor `receivable`.
  - **All-farms report:** `receipts == 550` (the shared document counted once), `payments == 300`, `receivable.remaining == 950`, `receivable.overdueCount == 1`, `farmResults` = [farm 1: 1000, farm 2: 400 (500 + 200 − 300)] in that order, `unreviewedIncomeCount == 1`.
  - The records summary still includes the unreviewed entry: all-farms `financeSummary` income 1700 and expense 300 (this feature does not change income/expense/profit).
  - Cumulative (all farms, whatever unit `bucketUnitFor(ReportPeriod.monthly)` gives): the last point's `moneyRial == 250` (550 − 300) and `recordsRial == 1400`; `hasCumulativeData == true`.
- [ ] **Step 2: Run** `flutter test test/integration_financial_report_test.dart` — Expected: PASS (all code exists; if it fails, fix the code, not the assertion, after confirming the assertion matches the spec).
- [ ] **Step 3: Docs and memory** as listed.
- [ ] **Step 4: Verify** — `flutter analyze` (no issues), `flutter test test/features/reports test/features/finance test/integration_financial_report_test.dart test/integration_counterparty_settlement_test.dart` (all pass), the Persian-literal grep (empty), `flutter build apk --debug` (builds; **do not install** without asking).
- [ ] **Step 5: Commit**

```powershell
dart format test/integration_financial_report_test.dart
git add test/integration_financial_report_test.dart CLAUDE.md docs/superpowers/specs/2026-12-02-sales-credit-settlement-reports-design.md docs/superpowers/specs/2026-12-03-financial-report-design.md
git commit -m "test(reports): cover the financial report end to end" -m "Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>"
```

After Task 6: one whole-branch review on the most capable model (executing-plans' final review) with the Review Focus section above; then `finishing-a-development-branch` (merge only after the user chooses).
