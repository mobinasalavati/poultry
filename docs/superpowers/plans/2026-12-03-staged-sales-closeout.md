# Staged Sales and Cycle Close-out Implementation Plan (stage 2, part 1)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Let a farmer record several sales per cycle, keep live-bird stock correct everywhere, and end a cycle from its sales without double-counting income.

**Architecture:** One new table `flock_sales` (schema v4). A sale owns one linked income `financial_entries` row; both are written, edited and deleted in one transaction. A single data-layer guard (`ensureStockNotNegative`) is called by every write that can lower stock (sale, daily log, initial-bird correction), so the end-of-day rule lives in one place. Close-out derives its numbers from the sales and creates no income. The v1–v3 migration steps are first rewritten as frozen SQL (the prerequisite recorded in CLAUDE.md), then the v4 step is added.

**Tech Stack:** Flutter, Drift 2.35.0 (sqlite3mc), manual DI in `_AppSession.open()` (`lib/app/app.dart`), `flutter_test`.

**Spec:** `docs/superpowers/specs/2026-12-02-sales-credit-settlement-reports-design.md` §1 and the architecture section, delivery step 1 of «مراحل اجرا». Depends on stage 1 (`2026-12-02-multi-farm-design.md`, merged at `02b81c7`).

**Review history:** revised after an independent Opus review (`2026-12-03-staged-sales-closeout-review.md`); every item there is applied below. The user chose «link an existing income entry» for flocks already partly sold through manual income entries.

## Scope (what this plan deliberately does not do)

Stage 2 is three sub-projects (spec «مراحل اجرا»). This plan is sub-project 1 only. Left to the next plans, because they need the counterparty ledger / settlement documents:
- buyer, «amount received today», due date on a sale (spec §1 first bullet, §2);
- the `payments` table removal, counterparties, settlement documents, «تسویه بررسی نشده» (§2);
- report redesign, the sale marker «ف», the activity summary line, PDF changes (§3).

Consequence: a sale has date, birds, optional total weight, total amount, optional note. Its income entry uses the existing category `فروش مرغ`, payment method `cash`, no due date, so it reads exactly like today's manual income. Plan 2.2 adds settlement semantics on top.

Out of scope, noted: pending schedules/notifications of a closed flock keep firing (as today).

## Planning decisions (rulings the spec leaves open)

- **D1** Sales are created only for an *active* flock. On a *completed* flock a sale's **amount and note** can still be corrected (the spec allows late financial corrections after close-out); birds, date, weight, create and delete are rejected (`errorSaleFlockNotActive`). The close-out snapshot is therefore never stale.
- **D2** A sale's birds must be > 0, total amount > 0, weight null or > 0, date not before the flock's arrival day and not after today.
- **D3** Stock rule unit is the calendar day: for every day, `initialBirds − Σ mortality(≤day) − Σ sold(≤day) ≥ 0`. Mortality and sales of one day are summed (spec §1). Day keys are computed in Dart from rows, never by SQL `GROUP BY` on stored seconds.
- **D4** Close-out requires 0 live birds. A flock whose birds all died (no sales) may close. `closedAt` must be on or after the latest of: arrival day, last daily log, last sale; not after today.
- **D5** Close-out writes the existing `flock_closeouts` row as a snapshot: `soldBirds = Σ sale.birds`, `soldKg = Σ weights` only when *every* sale has a weight (else null → existing "insufficient data" states), `incomeRial = null`. It never writes income.
- **D6** A financial entry linked to a sale cannot be edited or deleted from the finance screen (`errorEntryOwnedBySale`). `FinancialEntry.saleId` (nullable) lets the finance screen hide edit/delete for it and point to the sales screen.
- **D7** Backup document becomes `formatVersion` 3 (adds `flockSales`); v1 and v2 documents must still restore. Plan 2.2 bumps it again.
- **D8** Legacy data keeps working: completed flocks without sales and their `flock_closeouts` rows stay as they are; for such a flock, reports use `closeout.soldBirds` as the sold count when it has no sale rows.
- **D9 (time zones)** The Jalali picker returns *local* midnight, and `utcDayKey` converts to UTC first, so on a UTC+3:30 phone a picked day lands on the previous day. All dates picked by the user for sales and close-out go through one new helper `DateTime calendarDay(DateTime picked) => DateTime.utc(picked.year, picked.month, picked.day)` in `lib/core/date/day_key.dart`, applied at the controller boundary (never in widgets and never inside the guard). Daily-log keys keep using `utcDayKey(DateTime.now())` (existing behaviour; known quirk between 00:00 and 03:30 local, out of scope).
- **D10 (already sold through manual income)** Because sales used to be recorded as plain income entries, a flock that is mid-cycle at upgrade may already have income for birds that never left the count. A sale can therefore **adopt** an existing, unlinked income entry of the same flock instead of creating a new one (`SaleDraft.adoptEntryId`); the sale amount then equals that entry's amount. `flock_sales.entry_adopted` records this; deleting such a sale keeps the entry (it becomes ordinary again), deleting an ordinary sale deletes its entry. Farmers typically sell at the *end* of a cycle over several days, so this path is rare and stays small.
- **D11** Foreign keys are not enabled in this database (no `PRAGMA foreign_keys`); repositories and the backup validation alone prevent orphans. Table rebuilds use create-new → copy → drop-old → rename-new; never rename the old table first.

## Global Constraints

- Money is integer rial (`MoneyRial`); display unsigned via `formatMoney` / `MoneyValue`; never store toman.
- All Persian UI text is an `AppStrings` constant (`grep -rnP "'[^']*[\x{0600}-\x{06FF}][^']*'" lib/features/*/presentation/` must return nothing). Messages thrown by the data layer live in `CoreMessages` (`lib/core/messages.dart`) and are re-exported by `AppStrings`.
- Dates stored UTC; a repository reading a date back calls `.toUtc()`. Drift `DateTimeColumn` is unix seconds (no `build.yaml`), so raw SQL uses seconds.
- Every `onUpgrade` body stays inside `transaction(...)`; migration steps use raw SQL only (never the typed table accessors) and each is guarded `from < n && to >= n` so `SchemaVerifier.migrateAndValidate(db, n)` for an older target stops there.
- Design tokens only from `lib/app/design/tokens.dart`; reuse `NumberField`, `PrimaryAction`, `MetricRow`, `LedgerRow`, `EmptyState`, `jalali_date_picker.dart` before building anything new.
- Layering: domain pure Dart; widgets call controllers; controllers call repository interfaces; wiring only in `_AppSession.open()`.
- Number input is parsed with `tryParsePersianInt` / `tryParsePersianDouble` (`lib/core/format/persian_numerals.dart`), so Persian/Arabic digits and the decimal separator work.
- Never `dart format` a whole directory; never `git add -A` (untracked `AGENTS.md` must stay untouched); commits are Conventional Commits ending with the attribution trailer the harness gives.
- Tests: never combine `testWidgets` with a real Drift `.watch()` (use fakes or plain `test()`); write edit scripts with the Write tool, not bash heredocs. **Run only the tests a task names.** The full suite runs only if the user asks (spec: «اجرای کامل آزمون‌های کل پروژه فقط با درخواست کاربر است»). Two `test/app/app_shell_test.dart` overflow failures ('mobile shell fits width 360/412 scale 1.5') are pre-existing.

## Review Focus

Inputs the spec implies but a straightforward implementation misses, most likely first. Each has a pinning test in the task named.

1. Time-zone / day boundary: a picked local-midnight date on a non-UTC offset must land on the picked calendar day, and a close date picked "today" must be allowed after today's log (Tasks 3, 7, 8).
2. Same-day mortality + sale that together exceed stock although each fits alone; a sale on the arrival day; ending stock exactly 0 (Tasks 3, 4).
3. Changing something *earlier* so a *later* day goes negative: raising an earlier sale's birds, adding mortality to an earlier day, lowering `initialBirds`, moving the arrival date past existing records (Tasks 4, 5).
4. A flock already partly sold through manual income entries: reaching 0 birds without a second income (Task 4, 7).
5. A v2 backup restoring through `BackupService` after the version bump; a failed second write rolling back the first; a post-close typo in a sale amount (Tasks 4, 10, 8).
6. A sale note containing `' | '` round-trips unchanged; Persian digits in birds/weight/amount fields (Tasks 4, 7).

---

### Task 1: Freeze the v1–v3 migration steps as raw SQL

**Files:**
- Modify: `lib/core/database/app_database.dart` (`onUpgrade`, `_migrateToV3`)
- Test: `test/core/database/migration_v2_to_v3_test.dart` (existing, must stay green; extend only if a gap shows)

**Interfaces:**
- Produces: `onUpgrade` whose steps are `if (from < 2 && to >= 2)` and `if (from < 3 && to >= 3)` and use only `customStatement`/`customSelect` with literal DDL, so later tasks can change the Dart table classes without altering what these steps build.

- [ ] **Step 1: Run the existing migration tests as the safety net**

Run: `flutter test test/core/database/migration_v2_to_v3_test.dart test/core/database/database_schema_test.dart`
Expected: PASS (baseline).

- [ ] **Step 2: Rewrite `from < 2` and `_migrateToV3` with literal SQL and the `to >= n` guards**

`from < 2`: two `ALTER TABLE app_profiles ADD COLUMN feed_unit TEXT NOT NULL DEFAULT 'kilogram'` / `water_unit … DEFAULT 'liter'` statements (exact DDL from `drift_schemas/drift_schema_v2.json` / `test/generated_migrations/schema_v2.dart`). `_migrateToV3`: `ALTER TABLE app_profiles ADD COLUMN last_selected_farm_id TEXT`; literal `CREATE TABLE farms (...)`; the flocks rebuild per D11 (create `flocks_new` with `farm_id`, copy rows filling the default farm id, drop `flocks`, rename `flocks_new`, recreate the indexes — exact DDL including the `one_active_flock_per_farm` partial unique index from the v3 snapshot). Keep the default-farm creation, the duplicate-active-flock check (`errorMigrationMultipleActiveFlocks`) and the `last_selected_farm_id` update.

- [ ] **Step 3: Run the same tests**

Run: `flutter test test/core/database/migration_v2_to_v3_test.dart test/core/database/database_schema_test.dart`
Expected: PASS, including `migrateAndValidate(db, 3)` (Drift compares the parsed schema with the v3 snapshot).

- [ ] **Step 4: Commit**

```bash
git add lib/core/database/app_database.dart test/core/database
git commit -m "refactor(db): freeze the v1-v3 upgrade steps as raw SQL"
```

---

### Task 2: Schema v4 — `flock_sales`

**Files:**
- Modify: `lib/core/database/tables.dart`, `lib/core/database/app_database.dart`
- Generated: `lib/core/database/app_database.g.dart`, `drift_schemas/drift_schema_v4.json`, `test/generated_migrations/schema_v4.dart`, `test/generated_migrations/schema.dart`
- Create: `test/core/database/migration_v3_to_v4_test.dart`

**Interfaces:**
- Produces: table `FlockSales` with columns `id` (text pk), `flockId` (→ `Flocks.id`), `saleDate` (dateTime), `birds` (int), `totalWeightKg` (real, nullable), `totalAmountRial` (int), `financialEntryId` (text, → `FinancialEntries.id`, unique), `entryAdopted` (bool, default false), `note` (text, nullable), `createdAt`, `updatedAt` (dateTime); an index `flock_sales_flock` on `flockId`. Generated row class `FlockSale` (Drift) and companion `FlockSalesCompanion`, accessor `database.flockSales`. `schemaVersion` = 4.

- [ ] **Step 1: Write the failing migration tests** in `migration_v3_to_v4_test.dart` (same `SchemaVerifier` pattern as `migration_v2_to_v3_test.dart`):
  - `'a v3 database keeps every row and gains an empty flock_sales table'`: seed a v3 flock, daily log, financial entry; open at 4; counts unchanged; `SELECT COUNT(*) FROM flock_sales` = 0; `verifier.migrateAndValidate(db, 4)` passes for 3 → 4.
  - `'a v2 database upgrades straight to v4 with its data'`: seed v2 (profile, flock, log, entry); upgrade to 4; one default farm, flock has `farmId`, `flock_sales` exists, row counts preserved (proves Task 1's freezing).
  - `'a failed v4 step leaves the v3 database untouched'`: pre-create a table named `flock_sales` in the v3 raw DB; the open throws; `PRAGMA user_version` stays 3 and rows are intact.

- [ ] **Step 2: Run to verify failure**

Run: `flutter test test/core/database/migration_v3_to_v4_test.dart`
Expected: FAIL (no v4 snapshot / table).

- [ ] **Step 3: Add `FlockSales` to `tables.dart`** (unique key on `financialEntryId`, `@TableIndex` on `flockId`), register it in `@DriftDatabase`, bump `schemaVersion` to 4.

- [ ] **Step 4: Regenerate**

Run: `dart run build_runner build`, then `dart run drift_dev schema dump lib/core/database/app_database.dart drift_schemas/`, then `dart run drift_dev schema generate drift_schemas/ test/generated_migrations/`
Expected: `drift_schema_v4.json` and `schema_v4.dart` exist; `schema.dart` knows v4.

- [ ] **Step 5: Add `if (from < 4 && to >= 4) await _migrateToV4()`** — raw `CREATE TABLE flock_sales (...)` + `CREATE INDEX` with exactly the DDL found in the generated `schema_v4.dart`. `onCreate` stays `createAll()`.

- [ ] **Step 6: Run migration tests and the schema test**

Run: `flutter test test/core/database/`
Expected: PASS (including the existing `migrateAndValidate(db, 3)` test, which must not create `flock_sales`).

- [ ] **Step 7: Commit**

```bash
git add lib/core/database drift_schemas test/generated_migrations test/core/database
git commit -m "feat(db): add flock_sales table in schema v4"
```

---

### Task 3: Sale and stock domain, calendar-day helper

**Files:**
- Create: `lib/features/sales/domain/sale_models.dart`, `lib/features/sales/domain/stock_timeline.dart`, `lib/features/sales/domain/sale_validators.dart`
- Modify: `lib/core/date/day_key.dart` (`calendarDay`), `lib/core/messages.dart`, `lib/app/app_strings.dart` (re-exports), `lib/features/finance/domain/finance_category_suggestions.dart` (use the shared category constant)
- Test: `test/core/date/day_key_test.dart`, `test/features/sales/domain/stock_timeline_test.dart`, `test/features/sales/domain/sale_validators_test.dart`

**Interfaces:**
- Produces (`day_key.dart`): `DateTime calendarDay(DateTime picked)` per D9.
- Produces (`sale_models.dart`): `const saleIncomeCategory = 'فروش مرغ'` (the finance suggestion list uses it too); `final class SaleDraft { const SaleDraft({required FlockId flockId, required DateTime date, required int birds, double? totalWeightKg, required MoneyRial totalAmount, String? note, String? adoptEntryId}); }`; `final class Sale { id (String), flockId, date (UTC day), birds, totalWeightKg, totalAmount, financialEntryId (String), entryAdopted (bool), note }` with `==`/`hashCode` and `MoneyRial? get pricePerKg` (`totalAmount / totalWeightKg` rounded to whole rial; null when weight is null or ≤ 0). (Named `Sale`, not `FlockSale`, to avoid the Drift row class.)
- Produces (`stock_timeline.dart`): `DateTime? firstNegativeStockDay({required int initialBirds, required Map<DateTime, int> mortalityByDay, required Map<DateTime, int> soldByDay})` — keys are day keys; returns the earliest day whose end-of-day stock is below 0, else null.
- Produces (`sale_validators.dart`): `ValidationResult validateSaleDraft(SaleDraft draft, {required DateTime arrivalDate, required DateTime today})` using `lib/core/validation.dart`.
- Produces `CoreMessages` (re-exported by `AppStrings`): `errorSaleBirdsInvalid`, `errorSaleAmountInvalid`, `errorSaleWeightInvalid`, `errorSaleBeforeArrival`, `errorSaleInFuture`, `errorStockNegative` («تعداد پرندهٔ زنده در پایان یکی از روزها منفی می‌شود؛ تعداد یا تاریخ را بررسی کنید»), `errorSaleFlockNotActive`, `errorSaleNotFound`, `errorSaleAdoptInvalid`, `errorEntryOwnedBySale`, `errorSaleCompletedEditLimited`, `errorArrivalAfterRecords`, `errorCloseoutBirdsRemain`, `errorCloseoutBeforeLastRecord`, `errorCloseoutInFuture`.

- [ ] **Step 1: Write the failing tests**
  - `day_key_test.dart`: `'a local-midnight pick keeps its calendar day'` — `calendarDay(DateTime(2026, 12, 3))` equals `DateTime.utc(2026, 12, 3)` regardless of the host zone; also build a value with a fixed non-UTC offset (`DateTime(2026,12,3).toUtc()` shifted back by 3h30 and reinterpreted as local) and show `utcDayKey` of a local-midnight value is *not* the picked day on a UTC+ host while `calendarDay` is (skip the failing half with a clear `skip` reason on a UTC CI host).
  - `stock_timeline_test.dart`: `'a day on which mortality plus sales exceed stock is reported even when each fits alone'` (initial 100; day 5 mortality 5 and sale 96); `'ending exactly at zero is allowed'`; `'an early change makes a later day negative'` (initial 100; mortality day1 50, sale day3 60); `'no events is fine'`; `'a sale on the arrival day is allowed'`.
  - `sale_validators_test.dart`: zero/negative birds, zero amount, zero/negative weight, a date before arrival, a date after `today` are each invalid; a minimal valid draft (no weight, no note) is valid.

- [ ] **Step 2: Run to verify failure**

Run: `flutter test test/core/date/ test/features/sales/domain/`
Expected: FAIL (files missing).

- [ ] **Step 3: Implement** the helper, the three domain files, the messages and the shared category constant per the Interfaces block. `firstNegativeStockDay` walks the union of days ascending with a running total.

- [ ] **Step 4: Run to verify pass**

Run: `flutter test test/core/date/ test/features/sales/domain/ test/features/finance/domain/`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib/core lib/app/app_strings.dart lib/features/sales lib/features/finance/domain test/core/date test/features/sales
git commit -m "feat(sales): add sale models, stock timeline rule and calendar-day helper"
```

---

### Task 4: Sales repository, stock guard and live-bird queries

**Files:**
- Create: `lib/features/sales/data/stock_ledger.dart`, `lib/features/sales/data/sales_repository.dart`, `lib/features/sales/data/stock_repository.dart`
- Test: `test/features/sales/data/sales_repository_test.dart`, `test/features/sales/data/stock_repository_test.dart`; shared fakes added to `test/support/fakes.dart` (`FakeStockRepository`, `FakeSalesRepository`)

**Interfaces:**
- Consumes: Task 2 tables, Task 3 models/validators/`firstNegativeStockDay`, `seedActiveFlock` from `test/support/database.dart`.
- Produces (`stock_ledger.dart`): `Future<void> ensureStockNotNegative(db.AppDatabase database, String flockId)` — **must run inside a transaction**; reads the flock's `initialBirds`, all daily-log rows and all sale rows, builds the per-day maps in Dart, calls `firstNegativeStockDay`, throws `StateError(CoreMessages.errorStockNegative)`.
- Produces (`sales_repository.dart`):
  ```dart
  abstract interface class SalesRepository {
    Future<Sale> create(SaleDraft draft);
    Future<void> update(String saleId, SaleDraft draft);   // flock of a sale never changes
    Future<void> delete(String saleId);
    Stream<List<Sale>> watchFor(FlockId flockId);          // newest first (date, then createdAt)
    Future<List<Sale>> listFor(FlockId flockId);
    Future<List<FinancialEntry>> adoptableIncomeFor(FlockId flockId); // income entries of the flock not linked to any sale
  }
  final class DriftSalesRepository implements SalesRepository { DriftSalesRepository(db.AppDatabase database, {Uuid? uuid}); }
  ```
  `create`/`update`/`delete` each run one `database.transaction`: validate (Task 3; `today` = `calendarDay(DateTime.now())`, injectable `now`), check the flock exists (`errorFlockNotFound`); `create` requires it active (`errorSaleFlockNotActive`); then write the sale row and its income row (`category: saleIncomeCategory`, `direction: 'income'`, `paymentMethod: 'cash'`, `entryDate` = sale date, `amountRial` = total amount, `note` = draft note) and call `ensureStockNotNegative`. With `adoptEntryId`: the entry must be an unlinked income entry of the same flock (`errorSaleAdoptInvalid`); no row is inserted, the sale's amount is taken from the entry, `entry_adopted = true`. `update` rewrites sale and entry together (an adopted entry's amount too); on a **completed** flock `update` may change only amount and note, anything else throws `errorSaleCompletedEditLimited`. `delete` requires an active flock, removes the entry unless adopted. Unknown id → `StateError(errorSaleNotFound)`. A sale note is stored through the same `item | note` convention as other entries, so it must round-trip when it contains `' | '`.
- Produces (`stock_repository.dart`): `abstract interface class StockRepository { Future<int> liveBirds(FlockId id); Future<int> soldBirds(FlockId id); Stream<int> watchSoldBirds(FlockId id); }` and `DriftStockRepository(db.AppDatabase)`. `liveBirds` = `initial − Σ mortality − Σ sold` clamped at 0 (all cycle-wide). `watchSoldBirds` reads only `flock_sales` (`customSelect(..., readsFrom: {flockSales})`, `.distinct()`).

- [ ] **Step 1: Write the failing tests** (plain `test()` + `newTestDatabase()`; flock initial 100):
  - `'create stores the sale and one linked income entry'` (30 birds, 12,000,000 rial → one `flock_sales`, one income row, same amount/date, category `فروش مرغ`, ids linked).
  - `'two sales reduce live birds'` (30 then 40 → `liveBirds` 30).
  - `'a sale larger than the stock is rejected and writes nothing'` (101 birds).
  - `'mortality and a sale on the same day are summed'` (5 dead + 96 sold on day D → rejected).
  - `'raising an earlier sale breaks a later day'` (sales 40 on day 1 and 55 on day 3; update the first to 60 → rejected, rows unchanged).
  - `'a failing income insert rolls the sale back'` (a `BEFORE INSERT ON financial_entries … RAISE(ABORT, 'x')` trigger created with `customStatement`).
  - `'update rewrites sale and income entry together'`; `'delete removes both rows and restores live birds'`.
  - `'a completed flock rejects create and delete, allows amount and note edits, rejects date/birds/weight edits'`.
  - `'a date before arrival or after today is rejected'`; `'a sale on the arrival day is allowed'`.
  - `'adopting an existing income entry creates no second income'` (income total unchanged, sale amount = entry amount); `'an entry already linked, of another flock, or an expense cannot be adopted'`; `'deleting an adopted sale keeps the entry'`.
  - `'a note containing the item separator round-trips'`.
  - `stock_repository_test.dart`: `'watchSoldBirds re-emits after a sale and after a delete'` (collect with `firstWhere` + timeout); `'liveBirds counts mortality and sales cycle-wide'`.

- [ ] **Step 2: Run to verify failure**

Run: `flutter test test/features/sales/data/`
Expected: FAIL (files missing).

- [ ] **Step 3: Implement** the three files per the Interfaces block (row → `Sale` with `.toUtc()` on dates) and the shared fakes.

- [ ] **Step 4: Run to verify pass**

Run: `flutter test test/features/sales/`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib/features/sales test/features/sales test/support/fakes.dart
git commit -m "feat(sales): add atomic sales repository with end-of-day stock guard"
```

---

### Task 5: Apply the guard to the other writers; protect sale-owned entries

**Files:**
- Modify: `lib/features/daily_logs/data/daily_log_repository.dart` (`upsert`), `lib/features/flocks/data/flock_repository.dart` (`updateInitialBirds`, `updateArrivalDate`), `lib/features/finance/data/finance_repository.dart` (`update`, `delete`, `watchEntries`), `lib/features/finance/domain/finance_models.dart` (`FinancialEntry.saleId`)
- Test: `test/features/daily_logs/data/daily_log_repository_test.dart`, `test/features/flocks/data/flock_repository_test.dart`, `test/features/finance/data/finance_repository_test.dart` (extend; keep existing tests green)

**Interfaces:**
- Consumes: `ensureStockNotNegative` (Task 4), `errorEntryOwnedBySale`, `errorArrivalAfterRecords`.
- Produces: `DailyLogRepository.upsert` and `FlockRepository.updateInitialBirds` run in a transaction and call `ensureStockNotNegative` after writing (a throw rolls the write back). `updateArrivalDate` throws `errorArrivalAfterRecords` when the new arrival *day* is after the earliest daily log or sale of the flock. `FinanceRepository.update(id, …)` / `delete(id)` throw `StateError(errorEntryOwnedBySale)` when a sale links the entry. `FinancialEntry` gains an optional `String? saleId` (default null, included in `==`/`hashCode`); `watchEntries` fills it by left-joining `flock_sales` on `financial_entry_id` (the stream also reads `flock_sales`); `financialEntryFromRow` is unchanged so the all-farms report source keeps compiling.

- [ ] **Step 1: Write the failing tests**
  - daily log: `'a mortality entry that makes a later sale day negative is rejected and not stored'` (initial 100, sale 60 on day 5 via `DriftSalesRepository`, 50 dead on day 3 → throws `errorStockNegative`, no row for day 3).
  - flock: `'initial birds cannot be corrected below birds already sold and dead'` (initial 100, sold 60, dead 10; correct to 65 → throws; to 70 → ok); `'the arrival date cannot move past existing logs or sales'` (and moving earlier is fine).
  - finance: `'an income entry created by a sale cannot be deleted or edited here'` (both throw; entry and sale remain); `'ordinary entries can still be edited and deleted'`; `'watchEntries marks sale-owned entries with the sale id'`.

- [ ] **Step 2: Run to verify failure**

Run: `flutter test test/features/daily_logs/data/ test/features/flocks/data/flock_repository_test.dart test/features/finance/data/`
Expected: the new tests FAIL, existing ones PASS.

- [ ] **Step 3: Implement** the behaviours under Produces.

- [ ] **Step 4: Run to verify pass**

Run: the same command. Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib/features test/features
git commit -m "feat(sales): guard daily logs, birds and arrival edits; protect sale-owned entries"
```

---

### Task 6: Live birds count sales everywhere

**Files:**
- Modify: `lib/features/dashboard/application/dashboard_controller.dart`, `lib/features/farms/data/farm_repository.dart` (`_loadOverviews`, `watchOverviews` `readsFrom`), `lib/features/flocks/domain/flock_models.dart` (`FlockMetrics.copyWith`), `lib/app/record_entry.dart`, `lib/features/reports/application/report_pdf_service.dart`, `lib/features/reports/presentation/reports_screen.dart` (live-birds line, ~l.642), `lib/app/app.dart` (wiring)
- Test: `test/features/dashboard/dashboard_controller_test.dart`, `test/features/farms/data/farm_repository_test.dart`, `test/features/reports/` (pure function test), existing tests that construct `DashboardController` (they pass `FakeStockRepository` from `test/support/fakes.dart`)

**Interfaces:**
- Consumes: `StockRepository` (Task 4).
- Produces: `DashboardController` gains `StockRepository stockRepository`; `watchDashboard` adds one more inner subscription to `stockRepository.watchSoldBirds(flock.id)`, caches the total, and `emit()` (not the logs listener) applies it: `metrics.copyWith(liveBirds: max(0, metrics.liveBirds − sold))`; emission waits for it like the others. `feedPerLiveBirdKg` deliberately stays on the pre-sale basis (it is a cycle feed-per-bird figure, not a current-stock one). `FlockMetrics.copyWith({int? liveBirds})`. `_loadOverviews` also subtracts per-flock `SUM(birds)` from `flock_sales`, and `watchOverviews` `readsFrom` includes `flockSales`. `openRecordEntry` takes `currentLiveBirds` from `stockRepository.liveBirds(flock.id)`. Reports: a pure function `int cycleSoldBirds({required int salesBirds, required int? closeoutSoldBirds}) => salesBirds > 0 ? salesBirds : (closeoutSoldBirds ?? 0)` (in `lib/features/sales/domain/stock_timeline.dart`) and the «پرندگان زنده» lines use `initialBirds − cycle-wide mortality − cycleSoldBirds` (cycle-wide, *not* the period-scoped `report.totalMortality`; read cycle mortality the same way the screen already reads other cycle-wide inputs).

- [ ] **Step 1: Write the failing tests**
  - dashboard (plain `test()`, real DB, `firstWhere` + timeout): `'live birds drop after a sale'` (initial 100, sale 30 → 70) and `'live birds rise again after the sale is deleted'`; `'a log edit after a sale keeps the sale subtracted'` (guards the overwrite bug).
  - farms: `'the overview live-bird count subtracts sold birds'`; `'the overview stream re-emits after a sale'` with two farms (only the sold farm changes).
  - reports: `cycleSoldBirds` cases (sales win; legacy closeout fallback; none → 0) and a test that the report line for a legacy closed flock shows `initial − dead − closeout.soldBirds`.

- [ ] **Step 2: Run to verify failure**

Run: `flutter test test/features/dashboard/dashboard_controller_test.dart test/features/farms/data/ test/features/reports/`
Expected: new tests FAIL; compile errors in existing tests that build `DashboardController` are expected — fix in Step 3 by passing `FakeStockRepository` (widget tests) or `DriftStockRepository(database)` (plain tests).

- [ ] **Step 3: Implement** per the Interfaces block; wire `DriftStockRepository` and `DriftSalesRepository` in `_AppSession.open()`.

- [ ] **Step 4: Run to verify pass**

Run: `flutter test test/features/dashboard/ test/features/farms/ test/features/reports/ test/app/`
Expected: PASS apart from the two pre-existing `app_shell_test` overflow failures.

- [ ] **Step 5: Commit**

```bash
git add lib test
git commit -m "feat(sales): count sold birds in live-bird figures everywhere"
```

---

### Task 7: Sales screen and entry point

**Files:**
- Create: `lib/features/sales/application/sales_controller.dart`, `lib/features/sales/presentation/sales_screen.dart`
- Modify: `lib/app/app_strings.dart`, `lib/app/record_entry.dart` (`RecordEntryKind.sale`; `openRecordEntry` gains a required `SalesController salesController`), its callers (`lib/app/app_shell.dart` ~l.212, `lib/features/dashboard/presentation/dashboard_screen.dart` ~l.643) and `lib/app/app.dart` (create `SalesController` in `_AppSession` and pass it down like the other controllers)
- Test: `test/features/sales/application/sales_controller_test.dart`, `test/features/sales/presentation/sales_screen_test.dart`, `test/app/record_entry_test.dart` (+ any test that calls `openRecordEntry`)

**Interfaces:**
- Consumes: `SalesRepository`, `StockRepository` (Task 4), `calendarDay` (Task 3).
- Produces:
  ```dart
  final class SalesController {
    const SalesController(SalesRepository repository, StockRepository stock);
    Stream<List<Sale>> watchSales(FlockId flockId);
    Stream<int> watchSoldBirds(FlockId flockId);
    Future<int> liveBirds(FlockId flockId);
    Future<List<FinancialEntry>> adoptableIncome(FlockId flockId);
    Future<void> save(SaleDraft draft, {String? editingId});   // applies calendarDay to draft.date; rethrows ArgumentError/StateError
    Future<void> delete(String saleId);
  }
  final class SalesScreen extends StatefulWidget {
    const SalesScreen({required SalesController controller, required FlockId flockId, required String contextLabel, required CurrencyUnit currencyUnit, required int initialBirds, DateTime? date, super.key});
  }
  ```
  `SalesScreen` follows `finance_screen.dart`: context label on top, remaining birds shown, the sales list (`LedgerRow`: date, birds, amount, per-kg price only with a valid weight), a form (Jalali date, `NumberField` birds, optional weight in kg, total amount with the currency unit beside it, note), tap a row to edit, delete with confirm dialog, inline errors in `AppColors.rust` for both `ArgumentError` and `StateError`. A secondary action «درآمد قبلاً ثبت شده» opens a list of `adoptableIncome` entries; choosing one fills the amount (read-only) and sets `adoptEntryId` (D10). One-line helpers (spec §3.4): total weight is the whole load not an average; the amount is the total sale price. «ثبت فروش» is a third option in the record-entry sheet.

- [ ] **Step 1: Write the failing tests**
  - controller (`FakeSalesRepository`): `save` without `editingId` calls `create`, with it calls `update`; the draft date reaching the repository is `calendarDay` of the picked local midnight; errors propagate unchanged.
  - screen (`testWidgets`, fakes only): `'saving a valid sale calls the controller and clears the form'`; `'Persian digits in birds, weight and amount are accepted'`; `'a sale above the remaining birds shows the stock error and keeps the form'`; `'the per-kg price appears only when a weight is entered'`; `'tapping a row edits it'`; `'delete asks for confirmation'`; `'choosing an adoptable income entry fixes the amount and sends adoptEntryId'`; `'the record-entry sheet lists the sale option'`.

- [ ] **Step 2: Run to verify failure**

Run: `flutter test test/features/sales/ test/app/record_entry_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement** the controller, screen, strings (a «فروش» block in `app_strings.dart`), the `RecordEntryKind.sale` branch (resolves the active flock like the finance branch; a farm with no active flock keeps the empty-state redirect) and the wiring.

- [ ] **Step 4: Run to verify pass**

Run: `flutter test test/features/sales/ test/app/ test/features/dashboard/`
Expected: PASS (minus the two known overflow failures). Persian-literal grep from Global Constraints: no output.

- [ ] **Step 5: Commit**

```bash
git add lib test
git commit -m "feat(sales): add the sales screen and record-entry option"
```

---

### Task 8: Close-out derived from sales (domain, data, controller, screen)

Tasks that used to be separate (data and screen) are one task so the app never compiles with a half-migrated close-out.

**Files:**
- Modify: `lib/features/flocks/domain/flock_models.dart` (add `CloseoutPreview`), `lib/features/flocks/data/flock_repository.dart` (`complete`, new `closeoutPreview`), `lib/features/flocks/application/flock_controller.dart`, `lib/features/flocks/presentation/flock_closeout_screen.dart` (rewrite), `lib/features/flocks/presentation/flock_history_screen.dart` (`_openCloseout`, ~l.163), `lib/features/dashboard/presentation/dashboard_screen.dart` (home flock card action, `_openFlockHistory`), `lib/app/app_strings.dart`
- Modify (fakes of `FlockRepository` that implement `complete`): `test/app/app_shell_test.dart:618`, `test/app/design/scaling_test.dart:179`, `test/app/record_entry_test.dart:185`, `test/features/dashboard/dashboard_controller_test.dart:336,542`, `test/features/dashboard/dashboard_screen_test.dart:471`, `test/features/flocks/flock_create_screen_test.dart:189`, `test/features/reports/application/report_controller_test.dart:535,773`, `test/features/reports/reports_screen_test.dart:2359`, `test/integration_full_v1_flow_test.dart` — replace each hand-written fake with one shared `FakeFlockRepository` in `test/support/fakes.dart` (re-grep `implements FlockRepository` to catch any other).
- Test: `test/features/flocks/data/flock_repository_test.dart`, `test/features/flocks/application/flock_controller_test.dart`, `test/features/flocks/presentation/flock_closeout_screen_test.dart` (rewrite), `test/features/flocks/flock_history_screen_test.dart`, dashboard screen test

**Interfaces:**
- Consumes: Tasks 2–7, `calendarDay`.
- Produces:
  ```dart
  final class CloseoutPreview {
    const CloseoutPreview({required int liveBirds, required int soldBirds, required double? soldKg,
      required int salesCount, required MoneyRial salesTotal, required MoneyRial totalExpenses,
      required MoneyRial totalIncome, required DateTime earliestCloseDate});
  }
  // FlockRepository (replaces complete(FlockCloseout)):
  Future<CloseoutPreview> closeoutPreview(FlockId flockId);
  Future<void> complete(FlockId flockId, DateTime closedAt);
  // FlockController:
  Future<CloseoutPreview> closeoutPreview(FlockId flockId);
  Future<void> completeActiveFlock(FlockId flockId, DateTime pickedDate);   // applies calendarDay
  // Screen:
  FlockCloseoutScreen({required FlockController controller, required Flock flock, required Future<void> Function() onOpenSales, DateTime? now, super.key})
  ```
  `soldKg` is null unless there is ≥ 1 sale and every sale has a weight. `earliestCloseDate` = max(arrival day, last daily-log day, last sale day). `complete` (one transaction): flock exists/active (existing errors); live birds 0 (`errorCloseoutBirdsRemain`); close day ≥ `earliestCloseDate` (`errorCloseoutBeforeLastRecord`) and not after today (`errorCloseoutInFuture`); set `completed`; insert the `flock_closeouts` snapshot per D5; **no `financial_entries` write**. `FlockCloseout` (model) and `closeoutFor` are unchanged so reports and history keep working. The screen loads the preview itself (the old `liveBirds` parameter goes away) and shows: sales count, birds sold, weight (or «اطلاعات ناکافی»), remaining live birds, expenses, income and net as unsigned amounts with the «سود»/«زیان» label, a close-date picker defaulting to today and not earlier than `earliestCloseDate`, a confirm dialog before the call. With remaining birds the action is disabled with the explanation and a button calling `onOpenSales`. The home flock card gains a «پایان دوره» action; the dashboard and history screens pass an `onOpenSales` that pushes `SalesScreen` (the history screen receives the `SalesController` from `_openFlockHistory`).

- [ ] **Step 1: Write the failing tests**
  - repository (real DB): `'closing derives sold birds and weight from the sales'` (weights 1,000 and 800 kg → `soldKg` 1,800); `'weight stays unknown when any sale lacks it'`; `'closing creates no income'` (`financial_entries` count and income sum identical before/after); `'a flock with live birds cannot close'` (stays active); `'closing before the last log or sale is rejected'`; `'closing on the day of the last record is allowed'`; `'a flock whose birds all died can close with no sales'` (`soldBirds` 0); `'a completed flock cannot close twice'`; `'a flock reaching zero birds through an adopted entry closes with no second income'`; `closeoutPreview` equals what `complete` stores plus expense/income totals.
  - controller: `completeActiveFlock` applies `calendarDay` to a local-midnight pick (a close date picked "today" on a non-UTC offset is accepted after today's log) and surfaces the repository's `StateError`.
  - screen (fake repository, `testWidgets`): `'shows totals and enables closing when no birds remain'`; `'disables closing and explains when birds remain, with a button to the sales screen'`; `'weight shows insufficient data when the preview has no weight'`; `'the date picker cannot go before the earliest close date'`; `'confirming calls completeActiveFlock with the chosen date and pops'`; `'a StateError is shown inline'`; dashboard: `'the home card offers ending the cycle'`.

- [ ] **Step 2: Run to verify failure**

Run: `flutter test test/features/flocks/`
Expected: FAIL.

- [ ] **Step 3: Implement** per the Interfaces block; remove strings used only by the old sold-birds/sold-kg fields (grep first).

- [ ] **Step 4: Run to verify pass**

Run: `flutter test test/features/flocks/ test/features/dashboard/ test/features/reports/ test/app/`
Expected: PASS (minus the two known overflow failures). Persian-literal grep: no output.

- [ ] **Step 5: Commit**

```bash
git add lib test
git commit -m "feat(flocks): close a cycle from its sales without creating income"
```

---

### Task 9: Show the new errors and hide sale-owned entries in the UI

**Files:**
- Modify: `lib/features/daily_logs/presentation/daily_log_screen.dart` (~l.284–296), `lib/features/finance/presentation/finance_screen.dart` (~l.425, ~l.500–503 and the entry rows), `lib/features/dashboard/presentation/dashboard_screen.dart` (`_editInitialBirds`, ~l.553–566), `lib/features/flocks/presentation/flock_history_screen.dart` or wherever the arrival-date edit lives, `lib/app/app_strings.dart`
- Test: the matching presentation tests (fake repositories, `testWidgets`)

**Interfaces:**
- Consumes: Task 5 errors and `FinancialEntry.saleId`.
- Produces: the screens above show a `StateError`'s message inline (or in the snackbar they already use) instead of a generic text; `_editInitialBirds` and the arrival-date edit catch `StateError`/`ArgumentError` and show the message instead of crashing; finance rows with `saleId != null` hide edit/delete and show a one-line note «این ورودی از صفحهٔ فروش ثبت شده است» (`AppStrings`).

- [ ] **Step 1: Write the failing tests**
  - daily log screen: `'a stock error from the repository is shown'`.
  - finance screen: `'a sale-owned entry has no edit or delete action and points to the sales screen'`; `'a failed delete shows its message'`.
  - dashboard: `'a rejected initial-birds correction shows the message and does not crash'`.

- [ ] **Step 2: Run to verify failure**

Run: `flutter test test/features/daily_logs/presentation/ test/features/finance/ test/features/dashboard/`
Expected: new tests FAIL.

- [ ] **Step 3: Implement.**

- [ ] **Step 4: Run to verify pass** (same command, plus the Persian-literal grep: no output).

- [ ] **Step 5: Commit**

```bash
git add lib test
git commit -m "feat(sales): surface stock and ownership errors in the UI"
```

---

### Task 10: Backup document v3

**Files:**
- Modify: `lib/core/backup/backup_migration.dart`, `lib/core/backup/database_backup_data.dart`, `lib/core/backup/backup_service.dart` (`_supportedVersions`, ~l.32 and the check ~l.109)
- Modify: `test/integration_full_v1_flow_test.dart` (its `formatVersion` assertion ~l.341 and its hand-written `_exportDatabase` / `_clearDatabase` ~l.402, l.540 gain `flockSales`)
- Test: `test/core/backup/backup_migration_test.dart`, `test/core/backup/database_backup_data_test.dart`, `test/core/backup/backup_service_test.dart`

**Interfaces:**
- Produces: `currentBackupDocumentVersion = 3`; **`BackupService` accepts every version from 1 to current** (not the set `{1, current}`); `_steps[2] = _v2ToV3` adds `flockSales: []` when absent; `validateBackupShape` requires `flockSales` rows for `formatVersion >= 3`; `validateBackupData` additionally rejects a sale whose `flockId` is not a flock of the document, whose `financialEntryId` is not an *income* entry of the same flock with the same amount as the sale, or a financial entry linked by two sales. `exportDatabaseData` writes `flockSales` (ISO-UTC dates, `entryAdopted`); `replaceDatabaseData` deletes `flock_sales` before `financial_entries`/`flocks` and inserts it after both (order is for tidiness only; foreign keys are off, D11).

- [ ] **Step 1: Write the failing tests**
  - service: `'a v2 document still restores after the version bump'` (build a v2 document, `restoreBackup` through `BackupService`); `'a v1 document restores'`; `'inspectBackup of a fresh export reports formatVersion 3'`.
  - migration: `'a v2 document gains an empty flockSales list'`; `'a v1 document upgrades through v2 to v3'`; `'a sale pointing to a missing flock or entry is rejected before anything is replaced'`; `'a sale whose entry is an expense, of another flock, or of a different amount is rejected'`; `'two sales sharing one entry are rejected'`.
  - data: `'export then replace round-trips sales with their income entries and adopted flag'`; `'a failing restore leaves existing sales intact'` (rollback).

- [ ] **Step 2: Run to verify failure**

Run: `flutter test test/core/backup/`
Expected: FAIL.

- [ ] **Step 3: Implement** per the Interfaces block; update the existing expectations of version 2 to 3 only where they assert the *current* version (fixtures that deliberately build v1/v2 documents stay).

- [ ] **Step 4: Run to verify pass**

Run: `flutter test test/core/backup/ test/features/backup/ test/integration_full_v1_flow_test.dart`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib/core/backup test/core/backup test/features/backup test/integration_full_v1_flow_test.dart
git commit -m "feat(backup): add document v3 with staged sales"
```

---

### Task 11: Integration test, docs and final verification

**Files:**
- Modify: `test/integration_full_v1_flow_test.dart`, `CLAUDE.md`, `docs/superpowers/specs/2026-12-02-sales-credit-settlement-reports-design.md`

**Interfaces:**
- Consumes: everything above.

- [ ] **Step 1: Write the integration test** `'sells a cycle in stages, closes it without extra income and survives a backup'` (same harness as `'manages two farms…'`): onboarding → one flock of 200 birds → daily log with 5 dead → sale 1 (90 birds, 1,600 kg, 400,000,000 rial) → sale 2 (105 birds, 1,900 kg, 470,000,000 rial) → live birds 0; an extra sale is rejected; close on a valid date; assert income total equals the two sale amounts exactly (no second income), closeout `soldBirds` 195 and `soldKg` 3,500; export a v3 backup, restore into a fresh database, assert sales, linked entries, closeout and zero live birds survive; deleting a linked entry through `FinanceRepository` is refused.

- [ ] **Step 2: Run it**

Run: `flutter test test/integration_full_v1_flow_test.dart`
Expected: PASS. A failure now is a real integration bug: fix it at its source with a test.

- [ ] **Step 3: Update docs.** `CLAUDE.md`: schema is v4; steps v1–v3 are frozen raw SQL and the "rewrite before a later change" warning becomes "keep every step raw SQL, guard `from < n && to >= n`"; add the invariants (`flock_sales` + linked income entry written atomically; stock never negative at day end via `ensureStockNotNegative`; sale-owned entries not editable from finance; close-out derives from sales and creates no income; pickers pass through `calendarDay`); backup `formatVersion` is 3 and v1/v2 still restore. Spec: under «مراحل اجرا» mark sub-project 1 as implemented on its branch pending the on-device check, and note the scope cut (buyer / paid-today deferred to sub-project 2).

- [ ] **Step 4: Final verification (targeted)**

Run: `flutter analyze` — Expected: no issues.
Run: `flutter test test/core test/features test/app test/integration_full_v1_flow_test.dart` — Expected: pass except the two pre-existing `app_shell_test` overflow failures. (The whole `flutter test` only if the user asks.)
Run: `flutter build apk --debug` — Expected: builds.
Do **not** install on the phone; that is the user's call after the set of plans completes.

- [ ] **Step 5: Commit**

```bash
git add test/integration_full_v1_flow_test.dart CLAUDE.md docs
git commit -m "test(sales): cover staged sales, close-out and backup end to end"
```
