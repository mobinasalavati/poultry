# Review of `2026-12-03-staged-sales-closeout.md` (Opus, independent reviewer)

Status: review only. The plan itself has **not** been changed yet. Verdict: ready after the fixes below; B1–B4 and I1–I3 must change before execution; B3 needs a product decision.
Spot-checked by the author of the plan: B1 (`backup_service.dart:32,109`), B2 (`jalali_date_picker.dart:162` returns `cell.toDateTime()`), B4 (`migration_v2_to_v3_test.dart:108` calls `migrateAndValidate(db, 3)`).

## Blocking

- **B1 (Task 10) v2 backups stop restoring.** `_supportedVersions = {1, currentBackupDocumentVersion}` would become {1, 3}. Add `backup_service.dart` to Task 10, accept `1..current`, add a service-level test that `restoreBackup` of a v2 document works.
- **B2 (Tasks 7–9) day off-by-one on Iranian devices (UTC+3:30).** The Jalali picker returns local midnight; `utcDayKey` converts to UTC first, so a picked day is stored as the day before. Daily logs use `DateTime.now()`. Add decision D9: picker dates become calendar days via `DateTime.utc(y, m, d)` in one helper in `core/date`; add a Review Focus item and tests using a local-midnight value with a non-UTC offset.
- **B3 Mid-cycle flocks already sold through manual income entries (needs a user decision).** Today partial sales are manual income entries (suggestion «فروش مرغ»); birds only leave the count at close-out. After upgrade D4 demands 0 live birds, and the only routes are a new sale (second income, violating the spec's anti-goal) or fake mortality. Proposed fix: a sale option that links an existing unlinked income entry of the same flock («درآمد قبلاً ثبت شده») instead of inserting one. Weaker alternative: a no-income «birds sold before this version» removal.
- **B4 (Task 2) breaks an existing test.** `migrateAndValidate(db, 3)` runs `onUpgrade(from: 2, to: 3)`; a plain `if (from < 4)` still creates `flock_sales`. Guard steps with `from < n && to >= n` (or use `stepByStep`). Also reorder Step 3/4 (DDL comes from the dump).

## Important

- **I1 (Task 7)** The `complete(FlockCloseout)` signature change breaks ~12 test files with fakes: `test/app/app_shell_test.dart:618`, `test/app/design/scaling_test.dart:179`, `test/app/record_entry_test.dart:185`, `test/features/dashboard/dashboard_controller_test.dart:336,542`, `dashboard_screen_test.dart:471`, `test/features/flocks/flock_create_screen_test.dart:189`, `test/features/reports/application/report_controller_test.dart:535,773`, `reports_screen_test.dart:2359`, `test/integration_full_v1_flow_test.dart`. List them, add a shared fake in `test/support/fakes.dart`, widen the run/commit paths; better, merge Tasks 7 and 9.
- **I2 (Task 6)** Widget tests need a fake `StockRepository` (a real `.watch()` in `testWidgets` hangs, `KNOWN_ISSUES.md`) or an optional parameter.
- **I3 (Task 6)** The logs listener rebuilds `metrics` on each emission (`dashboard_controller.dart:128`), overwriting a `copyWith`. Expose `watchSoldBirds(flockId)` (reads only `flock_sales`), cache the total and apply it inside `emit()`. State what `feedPerLiveBirdKg` means after sales (likely keep the pre-sale basis).
- **I4 (Task 6)** `watchOverviews` `readsFrom` (`farm_repository.dart:115`) lacks `flockSales`, so the farm selector never refreshes after a sale. Add it plus a two-farm test.
- **I5 (Task 6)** `report.totalMortality` is period-scoped; subtracting a cycle-wide sold total mixes bases. Use cycle-wide `StockRepository.liveBirds`; for legacy closed flocks without sales use `closeout.soldBirds`.
- **I6 (Task 5)** New `StateError`s are invisible in UI: `daily_log_screen.dart:284-296`, `finance_screen.dart:500-503` and the finance delete snackbar (l.425) show generic text; `_editInitialBirds` (`dashboard_screen.dart:553-566`) has no try/catch. Add presentation steps + widget tests. Better for D6: add `isSaleOwned` to `FinancialEntry` so finance hides edit/delete and points to the sales screen.
- **I7 (D1/D6)** After close-out a sale's amount/note can never be corrected (finance is blocked too), although the spec allows late financial corrections. Allow amount and note edits on a completed flock; reject birds/date/weight changes (or re-snapshot `soldKg` in the same transaction).
- **I8** `updateArrivalDate` (`flock_repository.dart:140`) can move arrival past existing sales/logs. Guard it in Task 5.
- **I9 (Task 10)** `integration_full_v1_flow_test.dart:341` asserts `formatVersion` 2 and its hand-written `_exportDatabase`/`_clearDatabase` (l.402, l.540) lack `flockSales`. Fix in Task 10, not 11. Make `validateBackupData` check each linked entry is an income entry of the same flock with the same amount.
- **I10 (Task 11)** The spec says the full suite runs only on user request. Make the targeted run the default; full suite opt-in.
- **I11 (Task 9/8)** No way to open the sales screen from the close-out screen (`flock_history_screen.dart:163` builds its own `FlockController`). Add an `onOpenSales` callback / pass the controller; `openRecordEntry` (callers `app_shell.dart:212`, `dashboard_screen.dart:643`) needs a `SalesController` parameter.

## Suggestions

- Foreign keys are off (no `PRAGMA foreign_keys` anywhere): note it, drop `defer_foreign_keys`, and say "create new, copy, drop old, rename; never rename the old `flocks`". Repositories alone prevent orphans.
- Use a shared constant equal to the existing `'فروش مرغ'` category instead of a `'فروش'` literal.
- Domain `FlockSale` collides with the Drift row class; rename (e.g. `Sale`) or mandate `as db`.
- Compute stock day keys in Dart from rows, not SQL `GROUP BY` on stored seconds; add an index on `flock_sales(flock_id)`.
- Reject future sale/close dates.
- Review Focus additions: timezone/day boundary, legacy manual-income flocks, Persian digits and `٫` in weight (use `persian_numerals.dart:41-47`), sale on arrival day, `initialBirds`/arrival edits, post-close typo, v2 backup via `BackupService`. Fold the current #4 into #2.
- Sale note containing `' | '` must round-trip through `_splitNote`.
- Pending schedules/notifications of a closed flock keep firing: mark out of scope.
- Small: path `test/features/dashboard/dashboard_controller_test.dart` (not `.../application/`); Drift validates parsed schemas, not bytes; don't hardcode the co-author trailer text.

## What the plan gets right

One stock guard for every writer with the day-end rule as pure domain code; atomic sale + income entry with a trigger-based rollback test; freezing v3 before adding v4 plus a v2→v4 test; close-out derived from sales with no income and null weight → «اطلاعات ناکافی»; justified scope cuts; task shape follows the multi-farm plan.
