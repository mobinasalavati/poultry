# Financial Report Implementation Plan (part 3, slice A)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The Reports screen separates «نتیجه بر اساس ثبت‌ها» from «دریافت و پرداخت», shows receivable/payable balances with overdue deals and the count of unreviewed deals, and offers a collapsed «نمودارهای مالی بیشتر» block (cumulative two-line result chart, farm comparison).

**Architecture:** A new read-only `ReportLedgerSource` (settlement documents' allocations with the document date, and flock→farm names) feeds a pure-Dart calculation, `buildReportFinancials`, whose result the existing `ReportController` adds to `ReportState` (`financials`). The balances/flows are computed from the *unfiltered* entry list the controller already holds plus the allocations; no table, column, backup or migration change. The screen gets three small presentation files instead of growing `reports_screen.dart`.

**Tech Stack:** Flutter, Drift (read-only joins), fl_chart (cumulative line chart only), manual DI in `lib/app/app.dart`.

**Spec:** `docs/superpowers/specs/2026-12-03-financial-report-design.md` (parent: `2026-12-02-sales-credit-settlement-reports-design.md`, bands 3.1 + 3.3). Branch: `feat/financial-report` (already created; never work on master).

## Global Constraints

- Persian-only UI; every user-facing literal under `lib/features/*/presentation/` is an `AppStrings` constant. Gate: `grep -rnP "'[^']*[\x{0600}-\x{06FF}][^']*'" lib/features/*/presentation/` returns nothing.
- Only design tokens (`AppColors`, `AppSpacing`, `AppTypography`); compose from `Section`, `MetricRow`, `ChartBlock`, `MoneyValue`, `chart_palette`. No new hex colour, spacing or font size.
- Money is integer rial, **displayed unsigned** through `formatMoney` / `MoneyValue`; a negative result is conveyed by the words «زیان»/«خالص پرداختی», never by a `-`. Colour is never the only carrier of meaning (solid vs dashed line, words).
- Missing data is «اطلاعات کافی نیست» (`AppStrings.insufficientData`), never a zero or a flat line.
- Day comparisons use the local calendar day of a stored date through `shownDay` (`lib/core/date/day_key.dart`); never compare raw instants for settlement dates.
- No schema/backup change (schema stays v5, backup format v4). No PDF change. No `dart format` on whole directories — format only the files you touched.
- Tests: real collaborators where cheap; **no `testWidgets` with a real Drift `.watch()`** (use fakes); real-DB tests are plain `test()`. Layout test: width 360, text scale 1.5, no overflow.
- Run only targeted tests per task; the final task runs `flutter analyze` and the reports/finance directories.
- Commits: Conventional Commits ending with `Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>`; stage explicit paths (never `git add -A`).

## Review Focus

Inputs the spec implies but the per-feature tests would not otherwise exercise (each is pinned by a named test below):

1. A settlement document that pays deals of two farms: the all-farms report counts it once; a one-farm report counts only that farm's share. (Task 1, `shared document is counted once for all farms and per share for one farm`)
2. The current month, viewed mid-month: the balance date is today, not the month's last day, and a deal due later this month is **not** overdue; a due date equal to the balance date is not overdue either. (Task 1, `balance date is today for a range that ends in the future` and `due on the balance date is not overdue`)
3. A range with no entries and no documents (or entirely in the future): no cumulative points and `hasCumulativeData == false` so the UI says «اطلاعات کافی نیست» instead of drawing a flat line. (Task 1 and Task 5)
4. Old entries/documents stored as an instant (not UTC midnight) on a UTC+3:30 phone must land on the day the farmer sees. Tests build dates with `DateTime(y, m, d).toUtc()` so they hold in any timezone. (Task 1, `an instant-dated entry belongs to its local day`)
5. Huge amounts and a loss at 360 dp / text scale 1.5: no overflow, no minus sign anywhere. (Task 4, `financial sections fit 360 at scale 1.5 and show no minus sign`)

---

## File Structure

| File | Responsibility |
|---|---|
| `lib/features/reports/domain/report_financial_models.dart` (new) | Value types: `ReportAllocation`, `ReportFlockFarm`, `DirectionBalance`, `CumulativePoint`, `FarmResult`, `ReportFinancials` |
| `lib/features/reports/domain/report_financial_calculations.dart` (new) | Pure `buildReportFinancials`, `reportAsOf`, `reportDay` |
| `lib/features/reports/domain/report_chart_data.dart` (modify) | Make bucket helpers public: `chartBucketStarts`, `chartBucketIndex` |
| `lib/features/reports/data/report_ledger_source.dart` (new) | `ReportLedgerSource` interface + `DriftReportLedgerSource` |
| `lib/features/reports/domain/report_models.dart` (modify) | `ReportState.financials` |
| `lib/features/reports/application/report_controller.dart` (modify) | New required `ledgerSource`; compute `financials` in `emit` |
| `lib/app/app.dart` (modify) | Wire `DriftReportLedgerSource(database)` |
| `lib/app/app_strings.dart` (modify) | New `reports*` strings (Task 4/5) |
| `lib/features/reports/presentation/report_financial_sections.dart` (new) | `ReportCashFlowSection`, `ReportBalancesSection`, `ReportMoreChartsSection` |
| `lib/features/reports/presentation/report_cumulative_chart.dart` (new) | `CumulativeResultChart` |
| `lib/features/reports/presentation/report_farm_comparison.dart` (new) | `FarmComparisonBars` |
| `lib/features/reports/presentation/reports_screen.dart` (modify) | Split the finance section; insert the new sections |
| `test/support/farm_fakes.dart` (modify) | `FakeReportLedgerSource` |

Rulings recorded in the spec's «تصمیم‌های من» stand. Additional calls made while planning (the executor ledgers any deviation):
- Allocations carry only `entryId`, `date`, `amount`; the report slices by the *entry ids it already holds* (direction comes from the entry). This is equivalent to the spec's farm/flock/direction fields and needs no extra joins; the flock→farm names come from a second small stream used only by the all-farms report.
- The cumulative chart stops at the balance date (buckets that start after today are dropped) so the future never reads as a flat «nothing happened» tail.
- «سررسیدگذشته» is reported per direction (receivable and payable separately).
- The farm-comparison block is shown only when ≥ 2 farms have an entry in the range.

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
  final DateTime asOf;                    // local date-only, the balance date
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
DateTime reportDay(DateTime stored);                       // local date-only of shownDay(stored)
DateTime reportAsOf(ReportRange range, DateTime today);    // local date-only min(range's last day, day of today)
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
- Only allocations whose `entryId` belongs to a **tracked** entry in `entries` count; the rest are ignored (this is what makes a two-farm document count once in the all-farms report and per share in a one-farm report).
- `receipts`/`payments`: allocation amounts whose `reportDay(date)` lies in `[date-only(range.start), date-only(range.end))`, summed by the *entry's* direction (income → receipts, expense → payments).
- Balances: for each tracked entry with `reportDay(entryDate) <= asOf`: `remaining = amount − Σ allocations with reportDay(date) <= asOf`. If `remaining > 0` add to its direction's `remaining` (income → `receivable`, expense → `payable`); it is overdue when `dueDate != null && reportDay(dueDate) < asOf` (strictly before) → `overdueCount += 1`, `overdueAmount += remaining`. Deals older than the range are included.
- Unreviewed: entries not tracked with `range.contains(entryDate)` (the same test the existing summary uses), counted and summed by direction.
- `cumulative`: bucket starts from `chartBucketStarts(range, unit)`, keep those with `start <= asOf`. Per bucket: records delta = Σ (income − expense) of **all** entries (unreviewed included) with `range.contains(entryDate)`, bucketed by `chartBucketIndex(entryDate.toLocal(), range, unit)`; money delta = Σ (receipts − payments) of in-range documents bucketed by `chartBucketIndex(reportDay(date), range, unit)`; both then running-summed from zero at the range start. Empty list when no in-range entry and no in-range document exists.
- `farmResults`: group in-range entries (all, unreviewed included) by the farm of their flock via `flockFarms`; only farms with at least one in-range entry; sorted by `resultRial` descending then `farmName`.

- [ ] **Step 1: Write the failing tests** in `report_financial_calculations_test.dart`, using helpers that build tracked/unreviewed `FinancialEntry` (`settlementState`, `dueDate`, `direction`, `flockId`) and `ReportAllocation`s. All dates via `DateTime.utc(y, m, d)` (day keys) except the instant test. Tests (names are the contract):
  - `receipts and payments count only documents dated inside the range`: income deal 1000 on 2026-01-05, receipt 400 on 2026-01-10, receipt 100 on 2026-02-02; range Jan → `receipts == 400`, `payments == 0`; `netFlowRial == 400`.
  - `net flow is negative when more was paid than received` → `netFlowRial == -250` (payments 250, receipts 0).
  - `balances are as of the balance date and include deals older than the range`: deal dated before the range, receipt after `asOf` is ignored (remaining = full amount), receipt on/before `asOf` reduces it.
  - `balance date is today for a range that ends in the future`: range = whole month, `today` mid-month ⇒ `reportAsOf` returns today's date-only and a deal dated after today is not in the balance.
  - `due on the balance date is not overdue`: due == asOf → `overdueCount == 0`; due the day before → `overdueCount == 1`, `overdueAmount == remaining`.
  - `a fully settled deal is not a balance and not overdue`.
  - `unreviewed deals are counted in the range but not in any balance or flow`: two unreviewed (one income, one expense) in range, one outside → counts/sums by direction; `receipts == 0`, `receivable.remaining == 0`.
  - `shared document is counted once for all farms and per share for one farm`: one document with allocations to entry A (farm 1) 300 and entry B (farm 2) 200; all entries given → `receipts == 500`; only entry A given (the allocations list still holds both) → `receipts == 300`.
  - `an instant-dated entry belongs to its local day`: entry date `DateTime(2026, 1, 12, 9).toUtc()` and a range that starts 2026-01-12 local → the entry is inside the range and `reportDay` returns local 2026-01-12.
  - `cumulative lines start from zero and accumulate per bucket`: records +1000 in bucket 1, −400 in bucket 3, money +600 in bucket 2 ⇒ `recordsRial` series `[0,1000,1000,600]`, `moneyRial` `[0,0,600,600]`; unreviewed entries count in the records line.
  - `cumulative drops buckets after the balance date`: month range, `asOf` in the second week ⇒ at most two weekly points.
  - `no entries and no documents in range gives no cumulative data`: `hasCumulativeData == false`; same for a range entirely after `asOf`.
  - `farm results rank farms by result and skip farms without entries`: three farms, one with no in-range entry, one loss → order and signed values; with `flockFarms == null` → empty list.
  - `reportAsOf picks the earlier of the range's last day and today` (past month → last day of that month).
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

### Task 2: Ledger source (interface, Drift implementation, fake)

**Files:**
- Create: `lib/features/reports/data/report_ledger_source.dart`
- Modify: `test/support/farm_fakes.dart`
- Test: `test/features/reports/data/report_ledger_source_test.dart` (plain `test()` over `newTestDatabase()`; read with `.first`)

**Interfaces:**
- Consumes: `db.AppDatabase`, tables `settlements`, `settlementAllocations`, `flocks`, `farms`; `ReportAllocation`, `ReportFlockFarm` (Task 1).
- Produces:

```dart
abstract interface class ReportLedgerSource {
  Stream<List<ReportAllocation>> watchAllocations(); // every document allocation of every flock
  Stream<List<ReportFlockFarm>> watchFlockFarms();   // every flock with its farm's name (archived farms included)
}
final class DriftReportLedgerSource implements ReportLedgerSource { DriftReportLedgerSource(this.database); final db.AppDatabase database; }
// test/support/farm_fakes.dart
final class FakeReportLedgerSource implements ReportLedgerSource {
  FakeReportLedgerSource({List<ReportAllocation> allocations = const [], List<ReportFlockFarm> flockFarms = const []});
  void setAllocations(List<ReportAllocation> allocations); // pushes to listeners, like FakeFarmRepository.setFarms
}
```

- [ ] **Step 1: Write the failing test** `report_ledger_source_test.dart`. Seed with the helpers in `test/support/` (`newTestDatabase()`, `seedActiveFlock()`; look at `test/integration_counterparty_settlement_test.dart` for how deals and documents are written — use the real `SettlementRepository`/`FinanceRepository` rather than raw inserts). Tests: `allocations carry the document date and the share`: a deal of 1000 paid 400 on a later day via a document → one `ReportAllocation(entryId, date == that day, amount == 400)` (compare `date.toUtc()`); `a document paying two deals yields one allocation per deal`; `flock farms list every flock with its farm name, archived farms included`.
- [ ] **Step 2: Run** `flutter test test/features/reports/data/report_ledger_source_test.dart` — Expected: FAIL (symbol missing).
- [ ] **Step 3: Implement** `DriftReportLedgerSource` with typed joins (`select(settlementAllocations).join([innerJoin(settlements, …)]).watch()` and `select(flocks).join([innerJoin(farms, …)]).watch()`); call `.toUtc()` on the document date (CLAUDE.md: Drift returns local-flagged dates). Add `FakeReportLedgerSource` (broadcast change stream; each `watch*` yields the current list first, then changes).
- [ ] **Step 4: Run** the test — Expected: PASS.
- [ ] **Step 5: Commit**

```powershell
dart format lib/features/reports/data/report_ledger_source.dart test/features/reports/data/report_ledger_source_test.dart test/support/farm_fakes.dart
git add lib/features/reports/data/report_ledger_source.dart test/features/reports/data/report_ledger_source_test.dart test/support/farm_fakes.dart
git commit -m "feat(reports): add a read-only ledger source for settlement allocations" -m "Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>"
```

---

### Task 3: Controller and state wiring

**Files:**
- Modify: `lib/features/reports/domain/report_models.dart`, `lib/features/reports/application/report_controller.dart`, `lib/app/app.dart:385`
- Modify (add `ledgerSource: FakeReportLedgerSource()` / `DriftReportLedgerSource(database)` to every `ReportController(` construction): `test/features/reports/application/report_controller_test.dart` (10 sites), `test/features/reports/presentation/reports_screen_test.dart` (the `_controller` helper at ~2307 gets an optional `FakeReportLedgerSource? ledgerSource`, and the inline one at ~150), `test/app/app_shell_test.dart:56`, `test/app/wiring/money_round_trip_test.dart:213`, `test/integration_full_v1_flow_test.dart:318`
- Test: `test/features/reports/application/report_controller_test.dart` (new tests appended)

**Interfaces:**
- Consumes: Task 1 (`buildReportFinancials`, `reportAsOf`, `bucketUnitFor`), Task 2 (`ReportLedgerSource`, `FakeReportLedgerSource`).
- Produces: `ReportController({…, required ReportLedgerSource ledgerSource})`; `ReportState.financials` — `final ReportFinancials? financials;` (null only for the empty "no flock" state), included in `==` and `hashCode`.

Behaviour: in `emit`, `financials = buildReportFinancials(entries: financeEntries /* unfiltered */, allocations: allocations, range: range, unit: bucketUnitFor(period), asOf: reportAsOf(range, today), flockFarms: isAllFarms ? flockFarms : null)` where `today = now ?? DateTime.now()` sampled once beside the range. The ledger streams are subscribed in `subscribeInner` (allocations only) and `subscribeAllFarms` (allocations + flock farms); they gate `emit` through `allocationsReady` / `flockFarmsReady` flags, and `flockFarmsReady` starts `true` for a farm-scope report. Reset the new cache/flags where the other per-flock caches are reset in `onActiveFlockChanged`.

- [ ] **Step 1: Write the failing tests** (append to `report_controller_test.dart`, same fake-repository style):
  - `farm report fills financials from the flock's deals and allocations`: tracked income deal 1000 (flock A), allocation 400 inside the range → `state.financials!.receipts == 400`, `receivable.remaining == 600`.
  - `farm report ignores another flock's allocations`: an allocation for an entry id not held by flock A does not change `receipts`.
  - `all-farms report counts a shared document once and lists every farm's result`: `FakeAllFarmsReportSource` with two farms' entries, `FakeReportLedgerSource` with matching `flockFarms` → `receipts` counted once, `farmResults.length == 2`.
  - `financials follow a new allocation without resubscribing`: `ledger.setAllocations(...)` after the first emission → next state has the new `receipts`.
  - `balance date is today for the current month`: `now` mid-month → `financials.asOf` equals that day.
  - `no active flock still emits an empty state with null financials`.
- [ ] **Step 2: Run** `flutter test test/features/reports/application/report_controller_test.dart` — Expected: FAIL (compile error: `ledgerSource` unknown).
- [ ] **Step 3: Implement** the constructor parameter, state field, subscriptions and `emit` change; update `app.dart` and every construction site listed above. Existing tests keep their expectations (they pass an empty fake ledger).
- [ ] **Step 4: Run** `flutter test test/features/reports/application/ test/app/wiring/money_round_trip_test.dart test/app/app_shell_test.dart test/integration_full_v1_flow_test.dart` — Expected: pass except the two known baseline failures in `app_shell_test.dart` (`mobile shell fits width 360.0/412.0 scale 1.5`, overflow by 4 px, identical on master). Then `flutter analyze` — no issues.
- [ ] **Step 5: Commit**

```powershell
dart format lib/features/reports/domain/report_models.dart lib/features/reports/application/report_controller.dart test/features/reports/application/report_controller_test.dart
git add lib/features/reports lib/app/app.dart test/features/reports test/app test/integration_full_v1_flow_test.dart
git commit -m "feat(reports): add financial position to the report state" -m "Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>"
```

(`git add lib/features/reports test/features/reports test/app` is allowed here because only files named above changed; check `git status` first and unstage anything else.)

---

### Task 4: Records / cash flow / balances sections on the screen

**Files:**
- Create: `lib/features/reports/presentation/report_financial_sections.dart` (`ReportCashFlowSection`, `ReportBalancesSection`; `ReportMoreChartsSection` arrives in Task 5)
- Modify: `lib/app/app_strings.dart`, `lib/features/reports/presentation/reports_screen.dart` (`_reportCards`)
- Test: `test/features/reports/presentation/report_financial_sections_test.dart` (widgets pumped directly with a hand-built `ReportFinancials`; no controller), plus one screen-level test appended to `reports_screen_test.dart`

**Interfaces:**
- Consumes: `ReportFinancials` (Task 1), `ReportState.financials` (Task 3), `formatMoney`, `MoneyValue`, `MetricRow`, `Section`, `formatJalali`.
- Produces: `ReportCashFlowSection({required ReportFinancials financials, required CurrencyUnit currencyUnit})`, `ReportBalancesSection({required ReportFinancials financials, required CurrencyUnit currencyUnit})` — both `Section`s; keys: `report-cash-flow`, `report-balances`, `report-unreviewed`.

Screen layout (`_reportCards`): the existing finance `Section` is **split**. Section 1 keeps the income / expense / profit lines and the daily transactions list, retitled «نتیجه بر اساس ثبت‌ها» with a muted subtitle line; then `ReportCashFlowSection`, then `ReportBalancesSection` (null-guarded on `report.financials`), then (Task 5) the more-charts section, then a new `Section` «روند مالی» holding the two existing charts (`_financeTrendChart`, `_expenseCategoryChart`, unchanged). Tests that find the old section by its literal title must be updated to the new constant value; those that use the constant need no change.

New `AppStrings` constants (names are the contract; the Persian copy may be polished but keeps its meaning):

| Constant | Value |
|---|---|
| `reportsFinanceSectionTitle` (value changed) | `نتیجه بر اساس ثبت‌ها` |
| `reportsRecordsSubtitle` | `بر اساس تاریخ هر معامله؛ شامل معاملات تسویه‌نشده و بررسی‌نشده` |
| `reportsTrendSectionTitle` | `روند مالی` |
| `reportsCashFlowSectionTitle` | `دریافت و پرداخت` |
| `reportsCashFlowSubtitle` | `بر اساس تاریخ سند دریافت یا پرداخت در این بازه؛ موجودی بانکی نیست` |
| `reportsReceivedLabelPrefix` / `reportsPaidLabelPrefix` | `دریافت‌شده: ` / `پرداخت‌شده: ` |
| `reportsNetReceivedLabelPrefix` / `reportsNetPaidLabelPrefix` / `reportsNetZeroLabelPrefix` | `خالص دریافتی: ` / `خالص پرداختی: ` / `گردش خالص: ` |
| `reportsBalancesTitlePrefix` (rendered with the Jalali balance date after it) | `طلب و بدهی تا ` |
| `reportsBalancesSubtitle` | `شامل معاملات پیش از این بازه که هنوز تسویه نشده‌اند` |
| `reportsReceivableLabelPrefix` / `reportsPayableLabelPrefix` | `طلب شما: ` / `بدهی شما: ` |
| `reportsOverdueLabelPrefix` / `reportsOverdueCountSuffix` | `سررسیدگذشته: ` / ` معامله، ` |
| `reportsNoBalanceMessage` | `طلب یا بدهی بازی نیست.` |
| `reportsUnreviewedTitle` | `معاملات بررسی‌نشده` |
| `reportsUnreviewedExplain` | `این معاملات در دریافت و پرداخت و در طلب و بدهی نیامده‌اند. وضعیتشان را در صفحهٔ مالی تعیین کنید.` |
| `reportsUnreviewedIncomeLabelPrefix` / `reportsUnreviewedExpenseLabelPrefix` / `reportsUnreviewedCountSuffix` | `درآمد: ` / `هزینه: ` / ` مورد، ` |

Rules: net flow shows `reportsNetReceived…` when `netFlowRial > 0`, `reportsNetPaid…` when `< 0`, `reportsNetZero…` at 0, always through `MoneyValue` of the absolute value. The balances section is titled with the Jalali `asOf`; when both balances are zero show `reportsNoBalanceMessage`; an overdue line appears under a balance only when its `overdueCount > 0`. The unreviewed block (key `report-unreviewed`, inside the balances section) appears only when either unreviewed count > 0.

- [ ] **Step 1: Write the failing tests** (`report_financial_sections_test.dart`, helper `pumpSection(tester, widget, {width = 360, scale = 1.0})` using `pumpUiPreview`-style RTL `MaterialApp` with `AppTheme.build()`):
  - `cash flow shows received, paid and a net-received line`; `net paid shows the net-paid label with the absolute amount` (no `-` in any `Text`).
  - `balances section shows receivable and payable with overdue lines only when overdue`.
  - `balances section says there is nothing open when both are zero`.
  - `unreviewed block lists counts and sums and is absent when there are none`.
  - `financial sections fit 360 at scale 1.5 and show no minus sign`: amounts of 9,999,999,999,999 rial, a negative net, overdue and unreviewed all present; `tester.takeException()` is null and `find.textContaining('-')` finds nothing (also check the Arabic minus `−`).
  - Screen-level (in `reports_screen_test.dart`): `report screen puts records, cash flow and balances before the trend charts`: build a screen with a fake ledger holding one allocation; the vertical order of `reportsFinanceSectionTitle`, `reportsCashFlowSectionTitle`, `reportsBalancesTitlePrefix…`, `reportsTrendSectionTitle` is increasing (compare `tester.getTopLeft(...).dy`; view size 800×3000).
- [ ] **Step 2: Run** `flutter test test/features/reports/presentation/report_financial_sections_test.dart` — Expected: FAIL (file/symbols missing).
- [ ] **Step 3: Implement** strings, the two section widgets and the `_reportCards` restructuring.
- [ ] **Step 4: Run** `flutter test test/features/reports/presentation/` and `grep -rnP "'[^']*[\x{0600}-\x{06FF}][^']*'" lib/features/*/presentation/` — Expected: tests pass (fix tests that referenced the old literal title), grep empty.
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
- Modify: `lib/features/reports/presentation/report_financial_sections.dart` (add `ReportMoreChartsSection`), `lib/features/reports/presentation/reports_screen.dart`, `lib/app/app_strings.dart`
- Test: `test/features/reports/presentation/report_more_charts_test.dart`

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
- `ReportMoreChartsSection` is a `Section` titled `reportsMoreChartsTitle` whose header row (key `report-more-charts-toggle`, min height `AppSpacing.targetMin`, chevron icon) toggles a bool; **closed by default**, children not built while closed. When open: a `ChartBlock` with `CumulativeResultChart`, then — only when `isAllFarms && financials.farmResults.length >= 2` — a `ChartBlock` with `FarmComparisonBars`.
- `CumulativeResultChart`: empty `points` → `Text(AppStrings.insufficientData)` (no chart). Otherwise an `fl_chart` `LineChart` (height 180, touch disabled, no grid, no left titles) with two `LineChartBarData`: records line solid `AppColors.pine`, money line **dashed** (`dashArray`) `AppColors.ink`; a zero baseline via `extraLinesData`; Y range padded and always containing 0 (span 0 → ±1); a single point pads X by one on each side like `_mortalityTrendChart`; bottom labels from `chartBucketAxisLabel` with `interval: 1`; wrapped in the same `Semantics(label, image: true)` + `ExcludeSemantics` pattern as the other charts. Under the chart, one row per line (swatch drawn solid/dashed + name + **final value**, so the line is labelled directly without colour alone): records → `profitOrLossLabelPrefix(isLoss)` + `MoneyValue(abs)`; money → `reportsNetReceivedLabelPrefix`/`reportsNetPaidLabelPrefix` + `MoneyValue(abs)`.
- `FarmComparisonBars`: one row per farm — name, a bar whose length is `|result| / max|result|` of the available width (`FractionallySizedBox`; pine for ≥ 0, rust for < 0), then `profitOrLossLabelPrefix(isLoss)` + `MoneyValue(abs)`. Name above the bar so a long Persian name wraps instead of overflowing.

New strings: `reportsMoreChartsTitle` = `نمودارهای مالی بیشتر`; `reportsCumulativeChartTitle` = `نتیجهٔ تجمعی`; `reportsCumulativeChartDescription` = `خط توپر: نتیجه بر اساس ثبت‌ها. خط‌چین: پول واقعی (دریافت منهای پرداخت). هر دو از ابتدای بازه از صفر شروع می‌شوند.`; `reportsCumulativeRecordsLegend` = `بر اساس ثبت‌ها`; `reportsCumulativeMoneyLegend` = `پول واقعی`; `reportsCumulativeChartSemanticsLabel` = `نمودار خطی نتیجهٔ تجمعی بر اساس ثبت‌ها و پول واقعی`; `reportsFarmComparisonTitle` = `مقایسهٔ مرغداری‌ها`; `reportsFarmComparisonDescription` = `نتیجهٔ هر مرغداری بر اساس ثبت‌ها در این بازه`.

- [ ] **Step 1: Write the failing tests** (`report_more_charts_test.dart`, widgets pumped directly):
  - `more charts are collapsed by default and open on tap`: before the tap `find.byType(LineChart)` is empty; after tapping the toggle one `LineChart` exists.
  - `cumulative chart without points says there is not enough data` (no `LineChart`, `AppStrings.insufficientData` shown).
  - `cumulative chart labels both lines with their final values and a loss reads as loss`: points ending records −400 / money +250 → texts `زیان: …` (`AppStrings.lossLabelPrefix`-based prefix) and `خالص دریافتی: …`; no `-`.
  - `cumulative chart draws the money line dashed`: the second `LineChartBarData.dashArray` is non-null and the first is null (read from the `LineChart`'s `data`).
  - `cumulative chart with a single point does not throw` (daily period).
  - `farm comparison is shown only for the all-farms report with two or more farms`: `isAllFarms: false` → absent; `true` with one result → absent; `true` with two → present.
  - `farm comparison bars scale to the largest magnitude and mark losses`: widths via `tester.getSize` of the bar boxes (keys `farm-bar-0`, `farm-bar-1`); the larger |result| fills its track, the other is proportional; the loss row shows `زیان`.
  - `more charts fit 360 at scale 1.5` with a long farm name and huge amounts: no exception.
- [ ] **Step 2: Run** `flutter test test/features/reports/presentation/report_more_charts_test.dart` — Expected: FAIL.
- [ ] **Step 3: Implement** the two widgets, `ReportMoreChartsSection`, the strings, and insert the section in `_reportCards` after `ReportBalancesSection` (null-guarded on `financials`; `isAllFarms: report.isAllFarms`).
- [ ] **Step 4: Run** `flutter test test/features/reports/presentation/` + the Persian-literal grep — Expected: pass / empty.
- [ ] **Step 5: Commit**

```powershell
dart format lib/features/reports/presentation/report_cumulative_chart.dart lib/features/reports/presentation/report_farm_comparison.dart lib/features/reports/presentation/report_financial_sections.dart test/features/reports/presentation/report_more_charts_test.dart
git add lib/app/app_strings.dart lib/features/reports/presentation test/features/reports/presentation
git commit -m "feat(reports): add cumulative result and farm comparison charts" -m "Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>"
```

---

### Task 6: End-to-end acceptance, docs, analyze

**Files:**
- Create: `test/integration_financial_report_test.dart` (plain `test()`, real in-memory Drift, `driftRuntimeOptions.dontWarnAboutMultipleDatabases = true`, as in `test/integration_counterparty_settlement_test.dart`)
- Modify: `CLAUDE.md` (Reports/settlement note + status: part 3 slice A implemented on `feat/financial-report`, slice B (summary, markers, help, PDF) not started), `docs/superpowers/specs/2026-12-02-sales-credit-settlement-reports-design.md` (status line for bands 3.1 + 3.3), `docs/superpowers/specs/2026-12-03-financial-report-design.md` (status line "implemented, device check pending")
- Memory: update `multi-farm-feature-state.md` with the slice-A state.

- [ ] **Step 1: Write the failing acceptance test** with the real repositories and `ReportController` over `DriftReportLedgerSource` / `DriftAllFarmsReportSource` (take the first `ReportState` with `.first`): scenario — farm 1 sells on credit 1,000 (counterparty X, due in the past), receives 400 later in the same month; farm 2 records an expense deal of 300 paid in cash plus an unreviewed income 200 (Excel-style entry); one receipt document pays deals of **both** farms. Assertions (farm-1 report; all-farms report):
  - farm 1: `receipts` = its share only, `receivable.remaining` = 600, `receivable.overdueCount == 1`.
  - all farms: the shared document's amount counted once; `farmResults` has two farms; `unreviewedIncomeCount == 1` and the unreviewed 200 is in neither `receipts` nor `receivable`.
  - the records summary (`financeSummary`) still includes the unreviewed entry (income/expense/profit unchanged by this feature).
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
