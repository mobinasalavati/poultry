# Counterparties, Credit Sales and Shared Settlement Implementation Plan (stage 2, part 2)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Let a farmer sell or buy on credit, see what each counterparty owes or is owed, and settle several deals from several farms with one receipt or payment, without ever counting money twice.

**Architecture:** Three new tables (`counterparties`, `settlements`, `settlement_allocations`) and two new columns on `financial_entries` (`counterparty_id`, `settlement_state`) in schema v5; the unused `payments` table is dropped. A *deal* is a `financial_entries` row; its balance is `amount − Σ allocations`. The money paid when a deal is created is a normal settlement document (its *origin document*, `settlements.origin_entry_id`) plus one allocation, written in the deal's transaction and kept in step with the deal when the deal is edited or deleted. One pure domain function (`findSettlementViolation`) states every invariant; one data-layer guard (`ensureSettlementsConsistent`, same idea as `ensureStockNotNegative`) runs it inside the transaction of every writer, and backup validation runs the same function. Entries of the old data model stay `'unreviewed'` and outside every balance until the user decides.

**Tech Stack:** Flutter, Drift 2.35.0 (sqlite3mc), manual DI in `_AppSession.open()` (`lib/app/app.dart`), `flutter_test`.

**Spec:** `docs/superpowers/specs/2026-12-02-sales-credit-settlement-reports-design.md` §2, the buyer / «paid today» / due-date items of §1 (cut from part 1), the architecture section, delivery step 2 of «مراحل اجرا». Builds on part 1 (`2026-12-03-staged-sales-closeout.md`, merged at `19dcdf9`).

**Review history:** revised after two independent Opus reviews (first: C1–C4, I1–I11, M1–M8; second: C1–C3, I1–I8 and 15 minor items, applied in D1–D4, D9, D10, Global Constraints and Tasks 1–12); every item is applied below except where the product owner decided otherwise (see D8, D11, D12). The owner stated that the data already on his phone is test data, so migration and backup effort for *old* rows is kept to "never crash, never corrupt".

## Scope (what this plan deliberately does not do)

- Reports, report PDF, event markers and the «more financial charts» (§3) are part 3. Existing reports keep reading `financial_entries` unchanged (income/expense by entry date); part 3 reads balances and allocations through the repositories built here.
- Due-date reminders for receivables/payables, netting of receivable against payable, prepayments, over-payment, merging or deleting counterparties (spec non-goals).
- A bulk «settle all old entries» action; the aggregate «count and amount of unreviewed entries» is a report item (part 3). This plan only shows a count line on the counterparty list (D9).

## Planning decisions (rulings the spec leaves open)

- **D1 Deal and state.** A deal is a `financial_entries` row. `settlement_state` is `'unreviewed'` (column default, so existing rows and any code path that forgets to set it are safe) or `'tracked'`. Only tracked deals have a balance. The old `payment_method` column stays informational: never read for balances and **never maintained afterwards**. `FinancialEntryDraft.paymentMethod` becomes an optional `PaymentMethod?` (no longer `required`): it is used only when `settlement == null` (default `PaymentMethod.cash`, as today); for a tracked deal it is written **once, at creation**: `credit` while a balance remains, otherwise the document's method (`transfer` is stored as `other`). Later receipts, edits and decisions leave it alone (`update` does not rewrite it for a tracked entry).
- **D2 Settlement document.** `settlements`: `direction` `'receipt' | 'payment'` (income deal → receipt, expense deal → payment), nullable `counterparty_id`, `settled_on` (UTC day key), `amount_rial`, `method` `'cash' | 'transfer' | 'check' | 'other'`, `note`, nullable `origin_entry_id` (→ `financial_entries`; set on the document created together with a deal or by `settleLegacyEntry`). A document with `origin_entry_id` has exactly one allocation and it goes to that entry (D3); the moment a counterparty-screen edit gives it any other allocation set, `origin_entry_id` is cleared and it is an ordinary document from then on. A document with a counterparty allocates only to tracked deals of that counterparty and direction; a document without one has exactly one allocation, to a deal that has no counterparty. The method «چک» exists for documents recorded later from the counterparty screen; it is **not offered** for the paid part at deal creation (a cheque is not final until cashed, spec §2), whose methods are cash / transfer / other.
- **D3 Invariants** (`findSettlementViolation`, pure Dart, used by the guard *and* by backup validation): every share > 0; Σ shares of a document = its amount > 0; Σ shares of a deal ≤ its amount; document day ≥ the deal's day; direction and counterparty agree (both null allowed only for a one-allocation document); the deal is tracked; a tracked deal with remaining > 0 has a counterparty; method/direction/state values are known; no duplicate (document, deal) pair; a document that carries `originEntryId` has exactly one allocation and it goes to that entry. `findSettlementViolation` returns a `SettlementViolation` enum code (the guard maps it to a `CoreMessages` text, backup validation to a fixed English message). "Not after today" is checked at write time only (`validateSettlementDraft` and the repositories), never by the guard or backup (a restored document may be old but never "future" relative to its own backup, and the clock may differ).
- **D4 Deals that have settlements** (the answer to "how is a cash deal corrected?"): the owner confirmed that only the **total** is edited on the deal; the paid part follows.
  - *Amount edit.* If the deal's origin document paid the whole deal (share = old amount) and nothing else is allocated, the origin document and its share are rewritten to the new amount (a new total of 0 deletes the origin document instead: a document of amount 0 is invalid, and the deal stays tracked with nothing allocated). Otherwise the origin document is untouched and the new amount must stay ≥ Σ allocations (the guard rejects it).
  - *Date edit.* The origin document's day moves with the deal when it equalled the old deal day; every other document keeps its date and the guard rejects a deal day after it.
  - *Counterparty edit.* Allowed when every allocation of the deal belongs to its origin document (that document moves to the new counterparty, or to none); otherwise rejected (`errorSettlementPartyMismatch`). Clearing the counterparty of a deal that still has a balance is rejected (`errorCounterpartyRequiredForBalance`).
  - *Delete.* Deleting a deal deletes its origin document with it when that is its only allocation; any other allocation → `errorEntryHasSettlements`. Every `origin_entry_id` that points at the deleted deal is cleared, and no other deal's share is ever touched.
  - *Direction.* The direction of a tracked deal cannot change (a receipt cannot become a payment): the finance form shows the direction selector **disabled with a hint** while a tracked entry is edited, and the repository rejects the change with `errorEntryDirectionLocked`. An unreviewed entry may still change direction.
  - Deleting or editing a settlement document from the counterparty screen is always allowed and atomic with its allocations, including after the cycle is closed. Editing an *origin* document so that its allocations are anything other than one share to its origin entry clears its `origin_entry_id` (D2): it is then an ordinary document, and the deal-edit rules above no longer follow it. Deleting the first deal afterwards is refused (`errorEntryHasSettlements`) and the other deal's share stays.
- **D5 Suggested split.** Oldest due date first (no due date last), then deal date, then id; fill each deal to its remaining; leftover (amount above total remaining) is reported, not allocated. Shares are editable, saved exactly as typed, and prefilled shares stay exact rial (never re-parsed from a rounded toman text).
- **D6 Paid part at creation.** `DealSettlement(counterpartyId, paid, method)` on a draft: `paid > 0` writes the origin document dated at the deal's stored day key, one allocation; `paid > total` rejected; `paid < total` requires a counterparty; `paid == total == 0` writes no document. A draft with `settlement == null` writes an *unreviewed* deal (used by Excel import and by every existing caller).
- **D7 Sales.** The sale form always passes a `DealSettlement` and a due date. A sale that *adopts* an existing entry (part 1 D10) ignores `settlement`: the entry keeps its state; its decision is made later through «تعیین وضعیت». On sale **update** the buyer, due date, amount, date and note follow the sale per D4 (an adopted entry keeps its own date and note, as in part 1); `paid` is ignored; buyer and due date stay editable on a completed flock (they are financial, not operational); `errorCounterpartyArchived` applies only when the counterparty *changes*. `settlement == null` on an update keeps the current counterparty. Deleting a sale deletes its entry and origin document (D4); an adopted sale may be deleted whatever the entry's allocations (the entry stays).
- **D8 Unreviewed entries** (rows from before this schema and rows from Excel import by default). `SettlementRepository.settleLegacyEntry` turns one into a tracked deal (sale-owned ones included): the user states paid-in-full on a date, unpaid, or partial, with a counterparty when a balance remains. The decision is **final** (owner). No bulk action. The finance list shows each row's state as text and the action «تعیین وضعیت»; entries of closed cycles are reached through a new «مالی» action in the flock history (mirrors part 1's «فروش‌ها»).
- **D9 Counterparties.** Name required, phone/note optional, status `active | archived`; no delete, no merge, duplicate names allowed (matching is never by name). Archiving is always allowed; an archived counterparty disappears from pickers but keeps its history, still shows in lists and rows (names are looked up with archived included) and in the balance list while it has a balance. The list screen alone (a global count would mislead on one person's page) shows one labelled line «n معاملهٔ بررسی‌نشده در این ارقام نیامده‌اند» when unreviewed deals exist (`watchUnreviewedDealCount`).
- **D10 Excel import.** Rows stay «unreviewed» by default. One switch «همه نقدی و تسویه‌شده در تاریخ هر ردیف» attaches `DealSettlement(paid: total, method: cash)` per row; while it is on the method selector is hidden (documents are cash). A row dated in the future (parse has no future check) is reported as that row's `skipReason` instead of failing the import. With the switch off the old method selector stays (informational only). The switch is applied by re-running the parser on the kept file whenever it toggles, so the preview and the skipped rows always match it.
- **D11 Migration.** v4 → v5 is frozen raw SQL guarded `from < 5 && to >= 5`. `payments` is dropped **unconditionally**: nothing in the app writes it, and the owner stated that old data is test data (this overrides the spec's "check and report" sentence; ledger it as a ruling when executing).
- **D12 Backup** becomes `formatVersion` 4 (adds the three tables, the two entry fields and `origin_entry_id`; drops `payments`). v1–v3 documents still restore; any `payments` list in them is dropped on upgrade (same owner statement). A restore failure never touches live data.
- **D13 Dates.** Every date the user picks is a calendar day: the controllers (`FinanceController` for `entryDate` and `dueDate`, `SalesController` for `dueDate`, `SettlementController` for the document date and `paidOn`) apply `calendarDay`; "today" is the local calendar day. One pure `DateTime dealDay(DateTime stored)` (= `utcDayKey`) in the domain is the only way the guard, the validators and backup validation compare days (never strings, never raw instants), because entries saved before this plan hold instants. The origin document's day is `dealDay(entry.entryDate)`.
- **D14 Entry points.** The counterparty ledger opens from a new action in the dashboard app bar (app-global, reachable even with no active flock); settlement screens open from a counterparty's detail screen; the finance form for a closed cycle opens from the flock history. If the app bar overflows at 360 dp, move the entry to the settings screen instead. The deal fields (settlement choice, counterparty, due date) are one shared widget used by the finance form, the sales form and the status sheet.

## Global Constraints

- Money is integer rial (`MoneyRial`); display unsigned via `formatMoney` / `MoneyValue`; the unit conversion (`displayToRial`) happens once, at the controller; shares and balances are never rounded.
- All Persian UI text is an `AppStrings` constant (`grep -rnP "'[^']*[\x{0600}-\x{06FF}][^']*'" lib/features/*/presentation/` must return nothing). Data-layer messages live in `CoreMessages` (`lib/core/messages.dart`, re-exported by `AppStrings`).
- Dates stored UTC; a repository reading a date back calls `.toUtc()`. Drift `DateTimeColumn` is unix seconds (no `build.yaml`), so raw SQL uses seconds.
- Every `onUpgrade` body stays inside `transaction(...)`; migration steps are raw SQL only and guarded `from < n && to >= n`. Foreign keys are off in this database: repositories and backup validation alone prevent orphans.
- Design tokens only from `lib/app/design/tokens.dart`; reuse `NumberField`, `PrimaryAction`, `MetricRow`, `LedgerRow`, `Section`, `EmptyState`, `EntryHeader`, `EntryFooter`, `jalali_date_picker.dart` before building anything new. Meaning is never carried by colour alone (every state has a text label).
- Layering: domain pure Dart; widgets call controllers; controllers call repository interfaces; wiring only in `_AppSession.open()`.
- Number input is parsed with `tryParsePersianInt` / `tryParsePersianDouble`.
- Drift generates data classes `Counterparty`, `Settlement` and `SettlementAllocation` that share their names with the domain classes: every file (including tests and seeds) that uses both imports the database as `db` and writes `db.Counterparty` etc.
- Day-key tests that need a +3:30 host clock skip unless the host is ahead of UTC (`test/core/date/day_key_test.dart:44-52`), so they may not fail first on a UTC machine. Every such rule therefore also has a pure test on explicit UTC instants (`dealDay`, `findSettlementViolation`) that fails first anywhere.
- Never `dart format` a whole directory; never `git add -A` (untracked `AGENTS.md` stays untouched); commits are Conventional Commits ending with the attribution trailer the harness gives.
- Tests: never combine `testWidgets` with a real Drift `.watch()` (fakes or plain `test()`); write edit scripts with the Write tool, not bash heredocs. **Run only the tests a task names, plus `flutter analyze` at the end of every task** (it catches test files that no longer compile but are not run). The full suite runs only if the user asks. Two `test/app/app_shell_test.dart` overflow failures ('mobile shell fits width 360/412 scale 1.5') are pre-existing.
- No APK is built or installed before Task 7 (until then the backup export is incomplete).

## Review Focus

Inputs the spec implies but a straightforward implementation misses, most likely first. Each has a pinning test in the task named.

1. A mistyped cash deal must stay correctable: change its total, add a buyer later, delete it — the paid part follows or goes away; and the shared-receipt case: one receipt settling deals of two farms, stored once, never counted twice (Tasks 4, 5, 6, 12).
2. A deal edited after it has settlements from other documents: amount below the allocated sum, date after a settlement, counterparty changed or cleared while a balance remains, direction changed, delete, and an origin document edited on the counterparty screen to also pay another deal followed by deleting the first deal (Tasks 4, 5, 6).
3. Editing a settlement document: its own old share counts as available again; lowering it, dropping a deal from it, deleting it; a failure halfway leaves the old allocations intact (Task 4).
4. Day keys: an entry or settlement picked at local midnight on a +3:30 clock lands on the picked day; a backup containing an instant-dated entry and a same-day document restores; a due date compares as a day (Tasks 4, 5, 7, 9).
5. Amounts typed in toman with Persian digits: partial payment strictly between 0 and the total after conversion; a 15-rial remaining settled in toman mode; a sale with a balance but no buyer; a settlement dated in the future or before its deal; a closed cycle's entries reachable and decidable (Tasks 6, 9, 10, 11).

---

### Task 1: Schema v5 — counterparties, settlements, allocations, deal columns, drop `payments`

**Files:**
- Modify: `lib/core/database/tables.dart`, `lib/core/database/app_database.dart`
- Generated: `lib/core/database/app_database.g.dart`, `drift_schemas/drift_schema_v5.json`, `test/generated_migrations/schema_v5.dart`, `test/generated_migrations/schema.dart`
- Create: `test/core/database/migration_v4_to_v5_test.dart`
- Compile fixes (remove `payments` only; Task 7 owns the document format): `lib/core/backup/database_backup_data.dart`, `test/core/backup/database_backup_data_test.dart` (lines that read `database.payments`; its corruption test must now corrupt a table that is inserted late — retarget it to `flockSales` until Task 7 retargets it again), `test/integration_full_v1_flow_test.dart` (its own export/replace copy), and any other `payments` reference `grep -rn "payments\|Payments" lib test` finds.

**Interfaces:**
- Produces (Drift tables, accessors `database.counterparties`, `database.settlements`, `database.settlementAllocations`): `Counterparties(id, name, phone?, note?, status, createdAt, updatedAt)`; `Settlements(id, direction, counterpartyId? → Counterparties, settledOn, amountRial, method, note?, originEntryId? → FinancialEntries, createdAt, updatedAt)`; `SettlementAllocations(id, settlementId → Settlements, financialEntryId → FinancialEntries, amountRial)` with unique key `{settlementId, financialEntryId}` and index `settlement_allocations_entry` on `financialEntryId`; `FinancialEntries` gains **at the end of the class** `counterpartyId` (text, nullable, → Counterparties) and `settlementState` (text, default `'unreviewed'`). `Payments` is removed. `schemaVersion` = 5.

- [ ] **Step 1: Write the failing migration tests** in `migration_v4_to_v5_test.dart` (same `SchemaVerifier` pattern as `migration_v3_to_v4_test.dart`):
  - `'a v4 database keeps every row; its entries become unreviewed with no counterparty'`: seed a v4 farm, flock, daily log, income entry, a sale linked to it, a closeout; open at 5; counts unchanged; `settlement_state`/`counterparty_id` are `unreviewed`/null; the three new tables exist and are empty; `migrateAndValidate(db, 5)` passes for 4 → 5.
  - `'a v2 database upgrades straight to v5 with its data'`.
  - `'the payments table is gone, even when it held a row'`.

- [ ] **Step 2: Run to verify failure**

Run: `flutter test test/core/database/migration_v4_to_v5_test.dart`
Expected: FAIL (no v5 snapshot).

- [ ] **Step 3: Edit `tables.dart` and `app_database.dart`**: add the three tables (a `Counterparties` status is `'active' | 'archived'`, validated above the schema like `Farms.status`), append the two `FinancialEntries` columns, delete `Payments`, register tables, `schemaVersion` 5.

- [ ] **Step 4: Regenerate**

Run: `dart run build_runner build`, then `dart run drift_dev schema dump lib/core/database/app_database.dart drift_schemas/`, then `dart run drift_dev schema generate drift_schemas/ test/generated_migrations/`
Expected: `drift_schema_v5.json` and `schema_v5.dart` exist; `schema.dart` knows v5.

- [ ] **Step 5: Add `if (from < 5 && to >= 5) await _migrateToV5()`** in `app_database.dart`: raw `CREATE TABLE` ×3 and `CREATE INDEX` with exactly the DDL of the generated `schema_v5.dart`; `ALTER TABLE financial_entries ADD COLUMN counterparty_id TEXT NULL REFERENCES counterparties (id)` and `... settlement_state TEXT NOT NULL DEFAULT 'unreviewed'`; `DROP TABLE payments`. `onCreate` stays `createAll()`.

- [ ] **Step 6: Run the database and backup tests, then analyze**

Run: `flutter test test/core/database/ test/core/backup/`, then `flutter analyze`
Expected: PASS; analyze clean (this proves no test file still names `payments`).

- [ ] **Step 7: Commit**

```bash
git add lib/core test/core test/integration_full_v1_flow_test.dart drift_schemas test/generated_migrations
git commit -m "feat(db): add counterparties and settlements in schema v5"
```

---

### Task 2: Settlement domain, shared invariants, deal model fields, messages

**Files:**
- Create: `lib/features/finance/domain/settlement_models.dart`, `lib/features/finance/domain/settlement_calculations.dart`, `lib/features/finance/domain/settlement_invariants.dart`
- Modify: `lib/features/finance/domain/finance_models.dart`, `lib/core/money/money.dart`, `lib/core/messages.dart`, `lib/app/app_strings.dart` (re-export the new messages), `lib/features/finance/data/finance_repository.dart` (only its three `draft.paymentMethod.name` reads at lines 59, 92 and 126 become `(draft.paymentMethod ?? PaymentMethod.cash).name`, so the build stays green until Task 5 rewrites them)
- Test: `test/features/finance/domain/settlement_calculations_test.dart`, `settlement_invariants_test.dart`, `finance_models_test.dart` (create if absent), `test/core/money/money_test.dart` (create/extend)

**Interfaces:**
- Produces (`money.dart`): `MoneyRial` gains `operator ==` and `hashCode` on `value` (check with `grep -rn "identical(" lib` that nothing relied on identity); `FinancialEntry.==` keeps comparing `amount` but now works.
- Produces (`finance_models.dart`, so `settlement_models.dart` can import it, never the reverse): `enum EntrySettlementState { unreviewed, tracked }` (stored as `name`); `enum SettlementMethod { cash, transfer, check, other }` (here too, because `DealSettlement` uses it and `settlement_models.dart` imports this file); `final class DealSettlement { const DealSettlement({String? counterpartyId, required MoneyRial paid, SettlementMethod method = SettlementMethod.cash}); }`; `FinancialEntry` gains optional `dueDate` (DateTime?), `counterpartyId` (String?), `settlementState` (default unreviewed), `settled` (`MoneyRial`, default `MoneyRial(0)`), getter `MoneyRial? get remaining` (null unless tracked; `amount − settled`), `==`/`hashCode` updated; `FinancialEntryDraft` gains optional `DealSettlement? settlement` (null = unreviewed) and its `paymentMethod` becomes an optional `PaymentMethod?` (no longer `required`; D1).
- Produces (`settlement_models.dart`): `enum SettlementDirection { receipt, payment }` with `static SettlementDirection forEntry(FinanceDirection)` and `FinanceDirection get entryDirection`; `final class Counterparty { String id; String name; String? phone; String? note; bool archived; }`; `CounterpartyDraft { String name; String? phone; String? note }`; `SettlementAllocationDraft { String entryId; MoneyRial amount }`; `SettlementDraft { SettlementDirection direction; String? counterpartyId; DateTime date; MoneyRial amount; SettlementMethod method; String? note; List<SettlementAllocationDraft> allocations }` (`amount` is the document's own amount, held apart from the shares so a mismatch can be detected); `SettlementAllocation { String entryId; MoneyRial amount }`; `Settlement { String id; SettlementDirection direction; String? counterpartyId; DateTime date; MoneyRial amount; SettlementMethod method; String? note; String? originEntryId; List<SettlementAllocation> allocations }`; `OpenDeal { FinancialEntry entry; String farmName; String flockName; MoneyRial remaining }`; `CounterpartyBalance { Counterparty counterparty; MoneyRial receivable; MoneyRial payable }`. All value classes get `==`/`hashCode`.
- Produces (`settlement_invariants.dart`): `DateTime dealDay(DateTime stored)` (= `utcDayKey`); plain data classes `LedgerDeal { String id; int amountRial; String direction; String? counterpartyId; DateTime day; bool tracked }`, `LedgerDocument { String id; String direction; String? counterpartyId; DateTime day; int amountRial; String method; String? originEntryId; List<({String entryId, int amountRial})> allocations }`; `enum SettlementViolation { nonPositiveAmount, sharesDoNotAddUp, dealOverAllocated, documentBeforeDeal, directionMismatch, partyMismatch, untrackedDeal, balanceWithoutCounterparty, unknownValue, duplicatePair, badOriginShape }`; `SettlementViolation? findSettlementViolation({required List<LedgerDeal> deals, required List<LedgerDocument> documents})` returning the first violated rule of D3 (everything except "not after today") or null. It is pure so the guard (Task 4) and backup validation (Task 7) feed it from rows / JSON.
- Produces (`settlement_calculations.dart`): `AllocationSuggestion suggestAllocations({required MoneyRial amount, required List<OpenDeal> deals})` returning `AllocationSuggestion { List<SettlementAllocationDraft> allocations; MoneyRial unallocated }` ordered per D5 (a deal that would get a zero share is **omitted**, since D3 forbids zero shares); `String? validateSettlementDraft(SettlementDraft draft, {required Map<String, OpenDeal> deals, required DateTime today})` returning the first `CoreMessages` error or null (checks in order: shares add up to `draft.amount` → `errorSettlementSharesMismatch`; every share > 0; every share ≤ its deal's remaining; dates).
- Produces (`CoreMessages`, Persian text exactly): `errorCounterpartyNameRequired` 'نام طرف حساب را وارد کنید'; `errorCounterpartyNotFound` 'طرف حساب یافت نشد'; `errorCounterpartyArchived` 'این طرف حساب بایگانی شده است'; `errorCounterpartyRequiredForBalance` 'برای مبلغ باقی‌مانده، طرف حساب را انتخاب کنید'; `errorInitialPaymentExceedsTotal` 'مبلغ پرداخت‌شده نمی‌تواند از مبلغ کل بیشتر باشد'; `errorSettlementAmountInvalid` 'مبلغ سند و سهم هر معامله باید بیشتر از صفر باشد'; `errorSettlementOverRemaining` 'سهم یک معامله از مانده‌اش بیشتر است'; `errorSettlementBeforeDeal` 'تاریخ تسویه نمی‌تواند پیش از تاریخ معامله باشد'; `errorSettlementInFuture` 'تاریخ تسویه نمی‌تواند در آینده باشد'; `errorSettlementPartyMismatch` 'این معامله متعلق به طرف حساب دیگری است'; `errorSettlementDirectionMismatch` 'جهت معامله با نوع سند نمی‌خواند'; `errorSettlementNotTracked` 'تسویهٔ این معامله هنوز بررسی نشده است'; `errorSettlementNotFound` 'سند یافت نشد'; `errorEntryHasSettlements` 'این معامله تسویه دارد؛ ابتدا تسویه‌ها را اصلاح یا حذف کنید'; `errorEntryAlreadyTracked` 'وضعیت تسویهٔ این معامله قبلاً تعیین شده است'; `errorSettlementSharesMismatch` 'جمع سهم‌ها با مبلغ سند برابر نیست'; `errorEntryDirectionLocked` 'جهت معامله پس از تعیین وضعیت تسویه قابل تغییر نیست'; `errorDealDueBeforeEntry` 'سررسید نمی‌تواند پیش از تاریخ معامله باشد'; `errorInitialPaymentNegative` 'مبلغ پرداخت‌شده نمی‌تواند منفی باشد'; `errorSettlementInvalidData` 'اطلاعات تسویه نامعتبر است'.

- [ ] **Step 1: Write the failing tests.**
  - `money_test.dart`: `'two MoneyRial with the same value are equal'`.
  - `settlement_calculations_test.dart`: `'suggests the oldest due date first and fills each deal to its remaining'` (deals A due 10th remaining 40, B due 5th remaining 50, C no due date remaining 30; amount 100 → B 50, A 40, C 10, unallocated 0); `'deals without a due date come after deals with one, then by deal date, then by id'`; `'an amount above the total remaining leaves the rest unallocated'`; `'every share is a whole rial, the shares add up exactly and a deal that would get zero gets no share'` (amount 1, three deals → one share of 1, two deals omitted); `'validate rejects shares that do not add up to the amount, a zero share, a share above its remaining, a future date, a date before the deal'`; `'validate accepts shares that add up and respect every remaining'`.
  - `settlement_invariants_test.dart`: one case per rule of D3 (over-allocated deal, document sum ≠ amount, zero share, document before the deal **by day** while the instants are in the other order, direction mismatch, party mismatch, null-counterparty document with two allocations, untracked deal, tracked deal with remaining > 0 and no counterparty, duplicate pair, unknown method) `'an origin document with two allocations, or whose one allocation is on another entry, is a violation'`, plus `'a consistent ledger returns null'` and `'an entry stored as 11th 20:30Z and a document on the 11th compare as the same day'`.
  - `finance_models_test.dart`: `'remaining is null for an unreviewed entry and amount minus settled for a tracked one'`; `'equality includes the new fields'`.

- [ ] **Step 2: Run to verify failure**

Run: `flutter test test/core/money/ test/features/finance/domain/`
Expected: FAIL (types missing).

- [ ] **Step 3: Implement** the models, functions and messages as specified (pure Dart).

- [ ] **Step 4: Run the domain tests plus the suites that construct `FinancialEntry` / `FinancialEntryDraft`, then analyze**

Run: `flutter test test/core/money/ test/features/finance/ test/features/sales/ test/features/reports/`, then `flutter analyze`
Expected: PASS (every new field has a default; the draft's `paymentMethod` stays accepted by existing callers; the repository's three `.name` reads were adapted in this task, so `analyze` is clean).

- [ ] **Step 5: Commit**

```bash
git add lib/core lib/features/finance/domain lib/app/app_strings.dart test/core/money test/features/finance/domain
git commit -m "feat(finance): add counterparty and settlement domain"
```

---

### Task 3: Counterparty repository and controller, balances, unreviewed count

**Files:**
- Create: `lib/features/finance/data/counterparty_repository.dart`, `lib/features/finance/application/counterparty_controller.dart`, `test/support/ledger_seed.dart`
- Test: `test/features/finance/data/counterparty_repository_test.dart`, `test/features/finance/application/counterparty_controller_test.dart`

**Interfaces:**
- Consumes: Task 1 tables, Task 2 models.
- Produces: `abstract interface class CounterpartyRepository { Stream<List<Counterparty>> watchAll({bool includeArchived = false}); Future<Counterparty> create(CounterpartyDraft draft); Future<void> update(String id, CounterpartyDraft draft); Future<void> setArchived(String id, bool archived); Stream<List<CounterpartyBalance>> watchBalances(); Stream<int> watchUnreviewedDealCount(); }`, `DriftCounterpartyRepository(db.AppDatabase database, {Uuid? uuid, DateTime Function()? now})`; `CounterpartyController(CounterpartyRepository)` forwarding the same six operations (trim text, empty phone/note → null).
- `watchBalances` lists every active counterparty and every archived one with a non-zero balance; `receivable` = Σ remaining of tracked **income** deals, `payable` = Σ remaining of tracked **expense** deals; unreviewed deals never count; ordered by name. `watchUnreviewedDealCount` counts `unreviewed` entries of any flock.
- Produces (`test/support/ledger_seed.dart`, used by Tasks 3–6 and 12): `Future<String> seedDeal(db.AppDatabase, {required String flockId, int amountRial = 1000, FinanceDirection direction = FinanceDirection.income, DateTime? entryDate, DateTime? dueDate, String? counterpartyId, EntrySettlementState state = EntrySettlementState.tracked})` inserting a bare `financial_entries` row and returning its id; `Future<void> seedAllocation(db.AppDatabase, {required String entryId, required int amountRial, String? counterpartyId, DateTime? date, bool origin = false})` inserting a document (direction from the entry) plus one allocation straight into the tables (no guard).

- [ ] **Step 1: Write the failing tests** (plain `test()` against `newTestDatabase()`):
  - repository: `'creates, renames and archives a counterparty and keeps the row'`; `'a blank name is rejected'`; `'two counterparties may share a name'`; `'archived counterparties leave the default list but stay with includeArchived'`; `'watchBalances sums only tracked deals: 100 sale, 30 received → receivable 70'`; `'an unreviewed deal never appears in a balance'`; `'receivable and payable are kept apart for one person'`; `'an archived counterparty with a balance stays in the balance list'`; `'the unreviewed count counts unreviewed entries and drops when one is set to tracked directly in the table'`.
  - controller: `'trims the name and turns a blank phone into null'`.

- [ ] **Step 2: Run to verify failure**

Run: `flutter test test/features/finance/data/counterparty_repository_test.dart test/features/finance/application/counterparty_controller_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement** the repository (balances computed in Dart from one query over tracked entries joined to allocation sums) and the controller.

- [ ] **Step 4: Run the same tests, then analyze**

Expected: PASS; analyze clean.

- [ ] **Step 5: Commit**

```bash
git add lib/features/finance test/features/finance test/support/ledger_seed.dart
git commit -m "feat(finance): add counterparty ledger and balances"
```

---

### Task 4: Settlement guard, origin-document helpers and repository

**Files:**
- Create: `lib/features/finance/data/settlement_ledger.dart`, `lib/features/finance/data/settlement_repository.dart`, `lib/features/finance/application/settlement_controller.dart`
- Test: `test/features/finance/data/settlement_repository_test.dart`, `test/features/finance/data/settlement_ledger_test.dart`, `test/features/finance/application/settlement_controller_test.dart`

**Interfaces:**
- Consumes: Tasks 1–3.
- Produces (`settlement_ledger.dart`):
  - `Future<void> ensureSettlementsConsistent(db.AppDatabase database, {Iterable<String> entryIds = const [], Iterable<String> settlementIds = const []})` — loads the closure of what the writer touched: touched deals ∪ every document that allocates to them ∪ the given documents; then **all** allocations of those documents and **all** deals they reference (one hop); then, for each loaded deal, **all** its allocations (needed for Σ ≤ amount). It builds `LedgerDeal`/`LedgerDocument` (days through `dealDay`, `originEntryId` from the column) and throws `StateError(settlementViolationMessage(code))` when `findSettlementViolation` returns a code; `String settlementViolationMessage(SettlementViolation)` (data layer, maps each code to its `CoreMessages` text) lives in the same file.
  - `Future<String> insertSettlementDocument(db.AppDatabase database, {required Uuid uuid, required DateTime now, required SettlementDirection direction, String? counterpartyId, required DateTime date, required SettlementMethod method, String? note, String? originEntryId, required List<SettlementAllocationDraft> allocations})` (no guard call; the caller runs the guard in the same transaction).
  - `Future<void> syncOriginDocument(db.AppDatabase database, {required String entryId, required int oldAmountRial, required int newAmountRial, required DateTime oldDay, required DateTime newDay, required String? newCounterpartyId})` implementing D4 amount/date/counterparty following (a new amount of 0 deletes the origin document); throws `errorSettlementPartyMismatch` when other documents are allocated and the counterparty changes.
  - `Future<void> removeDealSettlements(db.AppDatabase database, String entryId)` — deletes the origin document (and its allocation) when it is the deal's only allocation; throws `errorEntryHasSettlements` otherwise; it also clears every `origin_entry_id` that points at the entry.
- Produces (`settlement_repository.dart`): `abstract interface class SettlementRepository { Future<Settlement> create(SettlementDraft draft); Future<void> update(String settlementId, SettlementDraft draft); Future<void> delete(String settlementId); Stream<List<Settlement>> watchFor(String counterpartyId); Future<List<OpenDeal>> openDealsFor(String counterpartyId, SettlementDirection direction, {String? includingSettlementId}); Future<void> settleLegacyEntry(String entryId, DealSettlement settlement, {DateTime? paidOn, DateTime? dueDate}); }` and `DriftSettlementRepository(db.AppDatabase, {Uuid? uuid, DateTime Function()? now})`. `openDealsFor` returns tracked deals of that counterparty and direction with remaining > 0, each with farm and flock name; with `includingSettlementId` the remaining of the deals that document allocates to is computed as if the document did not exist. `update` replaces date, method, note and the whole allocation set atomically; the document's counterparty and direction never change, and `origin_entry_id` is cleared unless the new set is exactly one share to the origin entry (D2). `create` and `update` require the counterparty to exist (`errorCounterpartyNotFound`); an *archived* counterparty is allowed (a receipt from someone archived who still owes must be recordable). `settleLegacyEntry` requires an `unreviewed` entry (`errorEntryAlreadyTracked` otherwise), sets `tracked`, the counterparty (`settlement.counterpartyId`) and, when `settlement.paid > 0`, writes an origin document dated `paidOn` (required then, not after today, not before the deal's day); `paid < 0`, `paid > total` and `paid < total` without a counterparty are rejected as in D6; `dueDate` is stored on the entry and may not be before the deal's day (`errorDealDueBeforeEntry`).
- Produces (`SettlementController(SettlementRepository)`): the same operations; `create`/`update` apply `calendarDay` to `draft.date`, `settleLegacyEntry` applies it to `paidOn` and `dueDate`, and `create`/`update` run `validateSettlementDraft` against the open deals first so the user gets the message before the data layer does.

- [ ] **Step 1: Write the failing tests** (plain `test()`; use `seedDeal`/`seedAllocation` plus the repository):
  - acceptance: `'a 100 million deal with a 30 million receipt leaves 70 million; the next receipt only reduces that'`; `'one receipt settles deals of two farms; the document is stored once and its shares add up'` (two farms, two flocks, one counterparty); `'a payment (expense deal) obeys the same rules'`.
  - rejections, each leaving the tables unchanged: `'a share above the deal remaining'`; `'a share of zero'`; `'a date before the deal'`; `'a date after today'`; `'a deal of another counterparty'`; `'an income deal on a payment document'`; `'an unreviewed deal'`; `'a counterparty-less document with two allocations'`.
  - edit/delete: `'editing a document counts its own old share as available again'`; `'lowering a share frees remaining'`; `'dropping a deal from the document frees that deal'`; `'deleting a document restores the balances and removes its allocations'`; `'an update that fails halfway keeps the old allocations'`; `'an origin document edited to also pay another deal stops being an origin; deleting the first deal is then refused'`; `'deleting a deal never removes another deal's share'`; `'a document whose shares do not add up to its amount is rejected'`; `'a document for an unknown counterparty is rejected, one for an archived counterparty is accepted'`.
  - decisions: `'settleLegacyEntry marks an unreviewed deal paid in full on a date and the document has that entry as origin'`; `'… unpaid with a counterparty'`; `'… partial needs a counterparty'`; `'… refuses a deal that is already tracked'`; `'… works for a sale-owned entry'`; `'… stores the due date and refuses one before the deal'`; `'settleLegacyEntry lowers the unreviewed count'` (moved here from Task 3).
  - ledger helpers (`settlement_ledger_test.dart`): `'syncOriginDocument follows a new total only when the origin paid the whole deal and nothing else is allocated'`; `'… leaves the origin document alone for a partial payment'`; `'… moves the origin document day with the deal'`; `'… moves the origin counterparty (including to none) when only the origin is allocated'`; `'… refuses a counterparty change when another document is allocated'`; `'removeDealSettlements deletes only a lone origin document and clears origin ids that point at the deleted deal'`; `'syncOriginDocument with a new total of 0 deletes the origin document'`; `'… refuses when another document is allocated'`.
  - `openDealsFor`: `'lists only tracked deals of that person and direction with farm and flock names, none fully settled'`.
  - controller: `'a picked local-midnight date lands on the picked calendar day'` (same non-UTC pattern as part 1's day-key tests; it skips on a UTC host, where the pure `dealDay` tests of Task 2 carry the RED); `'paidOn goes through calendarDay too'`; `'validation runs before the repository is called'` (fake repository).

- [ ] **Step 2: Run to verify failure**

Run: `flutter test test/features/finance/data/ test/features/finance/application/settlement_controller_test.dart`
Expected: FAIL (new cases only).

- [ ] **Step 3: Implement** guard, helpers, repository and controller (days always through `dealDay`).

- [ ] **Step 4: Run the same tests, then analyze**

Expected: PASS; analyze clean.

- [ ] **Step 5: Commit**

```bash
git add lib/features/finance test/features/finance
git commit -m "feat(finance): record receipts and payments across deals"
```

---

### Task 5: Finance repository and controller — counterparty, paid part, edit and delete rules

**Files:**
- Modify: `lib/features/finance/data/finance_repository.dart`, `lib/features/finance/application/finance_controller.dart`
- Test: `test/features/finance/data/finance_repository_test.dart` (extend), `test/features/finance/application/finance_controller_test.dart` (extend)

**Interfaces:**
- Consumes: Tasks 2–4.
- Produces: `FinanceRepository.save/saveAll/update/delete/watchSummary/watchEntries` keep their signatures.
  - `save`/`saveAll`: `settlement == null` → *unreviewed* entry exactly as today; with a `DealSettlement` → `tracked` entry with `counterpartyId`, `dueDate`, and (D6) an origin document dated `dealDay(entryDate)` with one allocation, all in one transaction, guard last. `paid < 0` → `errorInitialPaymentNegative`; `paid > total` → `errorInitialPaymentExceedsTotal`; a due date before the entry's day → `errorDealDueBeforeEntry`; `paid < total` without a counterparty → `errorCounterpartyRequiredForBalance`; unknown / archived counterparty → `errorCounterpartyNotFound` / `errorCounterpartyArchived`; `payment_method` written once per D1.
  - `update(id, draft)` (D4/D7): reads the old row, writes the new fields, calls `syncOriginDocument`, then the guard. For a tracked entry `draft.settlement == null` keeps the counterparty, a non-null one sets it (`paid`/`method` ignored); `errorCounterpartyArchived` only when the counterparty changes; `dueDate` follows the draft. For an unreviewed entry `settlement` and counterparty are ignored. Changing `direction` of a *tracked* entry → `errorEntryDirectionLocked` with nothing written (an unreviewed entry may still change it); a tracked entry's `payment_method` is not rewritten; a due date before the entry's day → `errorDealDueBeforeEntry`.
  - `delete`: sale-owned check first (`errorEntryOwnedBySale`), then `removeDealSettlements`.
  - `watchEntries` fills `dueDate`, `counterpartyId`, `settlementState` and `settled` (Σ allocations) and refreshes when allocations change. `financialEntryFromRow(row, {String? saleId, MoneyRial settled = const MoneyRial(0)})` maps the new columns (and is what `all_farms_report_source.dart` keeps using).
- `FinanceController` applies `calendarDay` to `draft.entryDate` and `draft.dueDate` in `save`, `update` **and `saveAll` (every draft)** before calling the repository (D13) and passes drafts through otherwise.

- [ ] **Step 1: Write the failing tests** (plain `test()`):
  - creation: `'a cash-in-full draft writes a tracked entry, one origin document and one allocation of the whole amount'`; `'a credit draft with a counterparty writes a tracked entry and no document'`; `'a partial draft writes a document for the paid part and the entry shows the remaining'`; `'a draft without settlement is saved unreviewed with no document, as before'`; `'a zero-amount cash deal writes no document'`; `'paid above total is rejected and nothing is written'`; `'a balance without a counterparty is rejected'`; `'an archived counterparty is rejected'`; `'saveAll with settlement writes one document per row, all or nothing'`.
  - corrections (Review Focus 1–2): `'changing the total of a cash expense changes its paid part with it'`; `'changing the total of a partial deal keeps the paid part and refuses a total below it'`; `'adding a counterparty later to a cash deal moves its document to that counterparty'`; `'clearing the counterparty of a deal that still has a balance is rejected'`; `'update with settlement null keeps the counterparty'`; `'an unchanged archived counterparty does not block an update'`; `'update refuses a date after another settlement and moves the origin document day with the deal'`; `'update refuses changing the counterparty when another document is allocated'`; `'delete removes a cash deal together with its origin document'`; `'delete refuses a deal that another document settles'`; `'a negative paid amount is rejected'`; `'changing the total of a cash deal to zero removes its origin document'`; `'changing the direction of a tracked entry is rejected and nothing changes, an unreviewed entry may change it'`; `'a due date before the entry day is rejected'`.
  - days: `'an entry picked at local midnight on a +3:30 clock produces a document on the same calendar day'` (controller + repository); `'saveAll applies calendarDay to every draft'` (both skip on a UTC host, see Global Constraints).
  - `'watchEntries reports settled and remaining and refreshes when a settlement is added'` (plain `test()` with `.first` / `expectLater`, never `testWidgets`).

- [ ] **Step 2: Run to verify failure**

Run: `flutter test test/features/finance/data/finance_repository_test.dart test/features/finance/application/finance_controller_test.dart`
Expected: FAIL (new cases only).

- [ ] **Step 3: Implement.** Pull the repeated draft→companion mapping of `save`/`saveAll` into one private method taking the optional settlement; for `watchEntries` replace the join query with a `customSelect(... readsFrom: {financialEntries, flockSales, settlementAllocations})` whose rows go through `database.financialEntries.map(row.data)`.

- [ ] **Step 4: Run the finance, reports and sales tests, then analyze** (the all-farms source and the report controller read entries)

Run: `flutter test test/features/finance/ test/features/reports/ test/features/sales/`, then `flutter analyze`
Expected: PASS; analyze clean.

- [ ] **Step 5: Commit**

```bash
git add lib/features/finance test/features/finance
git commit -m "feat(finance): tie deals to counterparties and settlements"
```

---

### Task 6: Sales repository — buyer, paid today, due date

**Files:**
- Modify: `lib/features/sales/domain/sale_models.dart`, `lib/features/sales/domain/sale_validators.dart`, `lib/features/sales/data/sales_repository.dart`, `lib/features/sales/application/sales_controller.dart`, `lib/core/messages.dart`, `lib/app/app_strings.dart`
- Test: `test/features/sales/data/sales_repository_test.dart`, `test/features/sales/domain/sale_validators_test.dart`, `test/features/sales/application/sales_controller_test.dart` (extend)

**Interfaces:**
- Consumes: Tasks 2, 4, 5.
- Produces: `SaleDraft` gains optional `DealSettlement? settlement` and `DateTime? dueDate`; `Sale` gains `counterpartyId` (String?), `dueDate` (DateTime?), `settlementState` (default unreviewed), `settled` (`MoneyRial`, default 0) and `MoneyRial? get remaining`; `Sale ==`/`hashCode` include every new field. `CoreMessages.errorSaleDueBeforeSale` = 'سررسید نمی‌تواند پیش از تاریخ فروش باشد'. `SalesController` applies `calendarDay` to `dueDate` as it already does to `date`.
- Behaviour per D6/D7: `create` with `settlement` → tracked entry (category `saleIncomeCategory`, `dueDate`, `counterpartyId`) and, when `paid > 0`, an origin receipt document dated at the sale day, method from `settlement.method`, one allocation; guard last. `paid < 0`, `paid > total`, balance without buyer, missing/archived buyer, due date before the sale date reject with the Task 2 / Task 6 messages. `settlement == null` or `adoptEntryId != null` → unchanged part-1 behaviour (an adopting sale ignores `dueDate` too: `sales_repository.dart:62-69` rebuilds the draft without the new fields). `update`: `syncOriginDocument` + buyer/due date per D4/D7 (also on a completed flock), guard last. `delete`: non-adopted → `removeDealSettlements` then the existing deletes; adopted → unchanged. `watchFor`/`listFor` fill the new `Sale` fields (join to the entry and allocation sums).

- [ ] **Step 1: Write the failing tests** (plain `test()`):
  - `'a credit sale with a buyer and 30 of 100 received leaves 70 receivable and one origin receipt document'`; `'a fully paid sale without a buyer writes a document with no counterparty'`; `'a sale with a balance and no buyer is rejected and writes nothing'`; `'paid above the sale total is rejected'`; `'a sale without settlement stays unreviewed as before'`; `'an adopting sale ignores settlement and due date and keeps the entry state'`; `'a negative paid amount is rejected'`; `'sales with different buyers are not equal'`.
  - `'correcting the amount of a fully paid sale changes the receipt with it'`; `'editing the amount of a part-paid sale below what was received is rejected'`; `'moving the sale date after another receipt is rejected, and moves the origin receipt otherwise'`; `'adding a buyer later to a cash sale moves its receipt to the buyer'`; `'changing the buyer of a sale that another receipt settles is rejected'`; `'the buyer and due date can be edited on a completed flock'`; `'deleting a fully paid sale removes its receipt; deleting a sale another receipt settles is rejected; an adopted sale can still be deleted'`.
  - validator: `'a due date before the sale date is rejected'`; controller: `'applies calendarDay to the due date'`.

- [ ] **Step 2: Run to verify failure**

Run: `flutter test test/features/sales/`
Expected: FAIL (new cases only).

- [ ] **Step 3: Implement.** Reuse `insertSettlementDocument`, `syncOriginDocument`, `removeDealSettlements`, `ensureSettlementsConsistent`; one transaction per operation; `create` returns the `Sale` with the new fields filled.

- [ ] **Step 4: Run the sales and flocks suites, then analyze** (close-out and stock use sales)

Run: `flutter test test/features/sales/ test/features/flocks/`, then `flutter analyze`
Expected: PASS; analyze clean.

- [ ] **Step 5: Commit**

```bash
git add lib/features/sales lib/core/messages.dart lib/app/app_strings.dart test/features/sales
git commit -m "feat(sales): record buyer, amount received and due date"
```

---

### Task 7: Backup document v4

**Files:**
- Modify: `lib/core/backup/backup_migration.dart` (`currentBackupDocumentVersion = 4`, `_v3ToV4`, shape and data validation), `lib/core/backup/database_backup_data.dart` (export/replace the new tables and fields), `lib/core/backup/backup_service.dart` only if a version check names 3
- Test: `test/core/backup/backup_migration_test.dart`, `test/core/backup/database_backup_data_test.dart`, `test/core/backup/backup_service_test.dart` (extend), `test/integration_full_v1_flow_test.dart` (its export/replace copy must cover the three new tables and the new fields). Existing assertions that name version 3 change: `backup_migration_test.dart:147` ('a v3 document is left as it is' becomes the v4 case), `backup_service_test.dart:104` and `integration_full_v1_flow_test.dart:349` (`formatVersion` 3 → 4)

**Interfaces:**
- Consumes: Tasks 1–2 (`findSettlementViolation`, `dealDay`).
- Produces: document keys `counterparties` (`id,name,phone,note,status,createdAt,updatedAt`), `settlements` (`id,direction,counterpartyId,settledOn,amountRial,method,note,originEntryId,createdAt,updatedAt`), `settlementAllocations` (`id,settlementId,financialEntryId,amountRial`); entries gain `counterpartyId` and `settlementState`. `_v3ToV4`: adds three empty lists; every entry gets `counterpartyId: null`, `settlementState: 'unreviewed'`; removes the `payments` key whatever it holds (D12). `validateBackupShape` requires the three lists at version ≥ 4; `validateBackupData` adds `_validateSettlements`: rows are well-typed (ints, known enum values, non-null ids) → builds `LedgerDeal`/`LedgerDocument` (days through `dealDay` on the parsed ISO dates) → `findSettlementViolation`, plus: every `counterpartyId` (entries and documents) and every non-null `originEntryId` names an existing row, every allocation's `settlementId` names a document in the backup (an allocation whose document is missing would otherwise vanish while documents are built and be inserted as an orphan), a document with `originEntryId` has its single allocation on that entry (through `LedgerDocument.originEntryId`), and an `unreviewed` entry has no allocations. Row-level type errors (an unparsable `entryDate`/`settledOn`, a missing id) are caught while parsing and rethrown as `BackupRestoreException`, never a raw `FormatException`, because `BackupService.inspectBackup` also runs this validation (`backup_service.dart:68`). A violation is a `BackupRestoreException` with one fixed English message per `SettlementViolation` code (like the existing ones) raised before `replaceData`. Restore order: delete allocations → settlements → entries → counterparties…, insert counterparties → entries → settlements → allocations.

- [ ] **Step 1: Write the failing tests:** `'a v3 document upgrades to v4 with empty ledgers and unreviewed entries'`; `'v1, v2 and v3 documents all restore through BackupService'`; `'a v3 document that still carries a payments list restores and drops it'`; `'a v4 round trip keeps counterparties, documents, origin ids, shares and entry fields exactly'` (two farms, one shared receipt, one cash deal with its origin document); `'a backup whose entry is an instant at 20:30Z on the 11th and whose document is on the 11th restores'`; `'allocations that do not add up to their document are refused before replaceData'`; `'a duplicate (document, deal) pair is refused'`; `'an allocation to an unknown or unreviewed entry is refused'`; `'an allocation whose document is missing is refused'`; `'an origin document with two allocations, or whose allocation is on another entry, is refused'`; `'an unparsable settledOn is a BackupRestoreException, not a FormatException'`; `'a document that disagrees with its entry on direction or counterparty is refused'`; `'a tracked deal with a balance and no counterparty is refused'`; `'an unknown method or status value is refused'`; `'a failed restore keeps the current data'` (corrupt the last table inserted: `settlementAllocations`).

- [ ] **Step 2: Run to verify failure**

Run: `flutter test test/core/backup/`
Expected: FAIL.

- [ ] **Step 3: Implement** the format change and validation.

- [ ] **Step 4: Run the backup tests, the backup feature tests and the integration flow, then analyze**

Run: `flutter test test/core/backup/ test/features/backup/ test/integration_full_v1_flow_test.dart`, then `flutter analyze`
Expected: PASS; analyze clean.

- [ ] **Step 5: Commit**

```bash
git add lib/core/backup test/core/backup test/integration_full_v1_flow_test.dart
git commit -m "feat(backup): add document v4 with counterparties and settlements"
```

---

### Task 8: Counterparty screens, picker, wiring

**Files:**
- Create: `lib/features/finance/presentation/counterparty_list_screen.dart`, `lib/features/finance/presentation/counterparty_edit_sheet.dart`, `lib/features/finance/presentation/counterparty_picker.dart`
- Modify: `lib/app/app_strings.dart`, `lib/app/app.dart` (`_AppSession.open()`: `DriftCounterpartyRepository`, `DriftSettlementRepository`), `lib/features/dashboard/application/dashboard_controller.dart` (new required `counterpartyRepository`, `settlementRepository`), `lib/features/dashboard/presentation/dashboard_screen.dart` (app-bar action)
- Compile fixes for the new required parameters (construction sites): `test/app/app_shell_test.dart`, `test/app/design/scaling_test.dart`, `test/app/record_entry_test.dart`, `test/app/wiring/money_round_trip_test.dart`, `test/integration_full_v1_flow_test.dart`, the dashboard tests
- Test: `test/features/finance/presentation/counterparty_list_screen_test.dart`, `counterparty_picker_test.dart`, `test/features/dashboard/dashboard_screen_test.dart` (extend; there is no `presentation/` folder under `test/features/dashboard/`)

**Interfaces:**
- Consumes: Task 3 controller, Task 4 controller (for the detail route added in Task 9).
- Produces: `CounterpartyListScreen({required CounterpartyController controller, required CurrencyUnit currencyUnit, required Future<void> Function(Counterparty) onOpen})` — rows show name, phone, and a balance line with the **labels** «طلب» (receivable) / «بدهی» (payable) and `MoneyValue`; an add button; an archived toggle; tap → `onOpen`; one line «n معاملهٔ بررسی‌نشده در این ارقام نیامده‌اند» while `watchUnreviewedDealCount` > 0. `showCounterpartyEditSheet(BuildContext, {required CounterpartyController, Counterparty? existing})` → `Future<Counterparty?>` (name, phone, note; archive/unarchive action when editing). `showCounterpartyPicker(BuildContext, {required CounterpartyController controller, String? selectedId})` → `Future<Counterparty?>` (active counterparties only; «طرف حساب جدید» at the top opens the edit sheet and returns the new one).
- AppStrings (names are yours, Persian text for the pinned ones): `counterpartyListTitle` 'طرف‌های حساب'; `counterpartyAddAction` 'طرف حساب جدید'; `counterpartyNameLabel` 'نام'; `counterpartyPhoneLabel` 'تلفن (اختیاری)'; `counterpartyNoteLabel` 'یادداشت (اختیاری)'; `counterpartyReceivableLabel` 'طلب'; `counterpartyPayableLabel` 'بدهی'; `counterpartyArchiveAction` 'بایگانی'; `counterpartyUnarchiveAction` 'بازگردانی'; `counterpartyShowArchived` 'نمایش بایگانی‌شده‌ها'; `counterpartyEmpty` 'هنوز طرف حسابی ثبت نشده است'; `dashboardCounterpartiesTooltip` 'طرف‌های حساب'; `counterpartyUnreviewedNotePrefix`/`Suffix` building the unreviewed line around the Persian digits.

- [ ] **Step 1: Record the baseline, then write the failing widget tests with fake repositories.** First run `flutter test test/app/app_shell_test.dart` once and copy the overflow messages (widget, pixels) of the two known failing cases into the ledger: the 1.5-scale cases would otherwise hide a new overflow. Tests (no real Drift `.watch()`): `'the dashboard app bar still fits at width 360, scale 1.5 with the new action'` (asserts `tester.takeException()` is null);  `'the list shows each name with a labelled receivable or payable'`; `'a person with zero balance shows no balance line'`; `'the unreviewed line appears only when the count is above zero'`; `'adding a counterparty through the sheet calls create and shows it'`; `'a blank name keeps the sheet open with the message'`; `'archived people are hidden until the toggle'`; `'the picker lists only active people and creating one returns it'`; `'the dashboard app bar offers the counterparties screen'`.

- [ ] **Step 2: Run to verify failure**

Run: `flutter test test/features/finance/presentation/counterparty_list_screen_test.dart test/features/finance/presentation/counterparty_picker_test.dart test/features/dashboard/dashboard_screen_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement** the screens (design-system components only), strings, the app-bar action (opens the list; its `onOpen` is a stub route until Task 9 replaces it), `_AppSession` wiring and `DashboardController` fields.

- [ ] **Step 4: Run the tests, the app tests and the string-literal check, then analyze**

Run: `flutter test test/features/finance/presentation/ test/features/dashboard/ test/app/`, then `grep -rnP "'[^']*[\x{0600}-\x{06FF}][^']*'" lib/features/*/presentation/`, then `flutter analyze`
Expected: PASS apart from the two known `app_shell_test` overflow cases, whose overflow messages equal the baseline recorded in Step 1 (a different or additional message is a new overflow: apply D14's fallback); grep prints nothing; analyze clean.

- [ ] **Step 5: Commit**

```bash
git add lib test
git commit -m "feat(finance): add the counterparty ledger screens"
```

---

### Task 9: Counterparty detail and the settlement screen

**Files:**
- Create: `lib/features/finance/presentation/counterparty_detail_screen.dart`, `lib/features/finance/presentation/settlement_screen.dart`
- Modify: `lib/app/app_strings.dart`, `lib/features/dashboard/presentation/dashboard_screen.dart` (replace the stub `onOpen`)
- Test: `test/features/finance/presentation/counterparty_detail_screen_test.dart`, `settlement_screen_test.dart`

**Interfaces:**
- Consumes: Tasks 3, 4, 8.
- Produces: `CounterpartyDetailScreen({required Counterparty counterparty, required CounterpartyController counterparties, required SettlementController settlements, required CurrencyUnit currencyUnit})` — header with name/phone (re-read from `watchAll(includeArchived: true)`, so a rename shows at once), receivable and payable `MetricRow`s (labelled), open deals list (amount, remaining, farm · flock, due date; a text badge «سررسیدگذشته» when the due **day** is before today), settlement documents list (date, direction label «دریافت»/«پرداخت», method, amount; tap → edit), actions «ثبت دریافت» (only when receivable > 0) and «ثبت پرداخت» (only when payable > 0), edit/archive. Open deals are re-queried (`openDealsFor`) after every save, edit or delete returns.
- `SettlementScreen({required SettlementController controller, required Counterparty counterparty, required SettlementDirection direction, required CurrencyUnit currencyUnit, Settlement? editing})` — date (Jalali picker, default today), amount (`NumberField` with the unit), method selector (نقدی / کارت‌به‌کارت / چک / سایر) with the one-line hint «چک تا وصول، تسویهٔ قطعی نیست؛ پس از وصول با تاریخ وصول ثبت کنید», note, then the open deals each with an editable share field prefilled by `suggestAllocations` (re-suggested when the amount changes until the user edits a share). Prefilled shares are held as exact rial and shown in the display unit; only a field the user edits is parsed (D5), The document amount is held as exact rial too (a `MoneyRial` state, not re-parsed): a «کل مانده» action sets it to the total remaining exactly, and the amount text is parsed only when the user types in it, so a 15-rial remaining can be settled in toman mode (shares must equal the amount exactly; the draft carries `amount` explicitly and the controller's `errorSettlementSharesMismatch` blocks a mismatch). A summary line «جمع سهم‌ها / مبلغ سند» must match; when the amount exceeds the total remaining the allowed maximum is shown. Save is blocked with the controller's message otherwise. Editing loads `openDealsFor(..., includingSettlementId:)` and offers delete (confirmation dialog).
- AppStrings pinned: `settlementReceiptTitle` 'ثبت دریافت'; `settlementPaymentTitle` 'ثبت پرداخت'; `settlementMethodHintCheck` the check hint above; `dealOverdueBadge` 'سررسیدگذشته'; `settlementSharesSummaryPrefix` 'جمع سهم‌ها: '; `settlementMaxAllowedPrefix` 'حداکثر مبلغ قابل ثبت: '.

- [ ] **Step 1: Write the failing widget tests with fake controllers/repositories:** `'shows receivable and payable with labels and hides the action that has no balance'`; `'an overdue deal carries the text badge and a deal due today does not'`; `'saving a receipt posts the suggested shares in due-date order'`; `'typing toman digits in Persian converts to rial once'` (amount 70,000,000 toman → 700,000,000 rial); `'a 15-rial remaining can be settled in toman mode with the exact share'`; `'the whole-remaining action sets the amount to the exact total remaining'`; `'an amount above the total remaining shows the allowed maximum and blocks saving'`; `'editing a share so the sum differs from the amount blocks saving with the difference'`; `'a picked date is passed as a calendar day'`; `'editing opens with the document's own shares available and delete asks for confirmation'`; `'the open deals refresh after a saved receipt'`.

- [ ] **Step 2: Run to verify failure**

Run: `flutter test test/features/finance/presentation/counterparty_detail_screen_test.dart test/features/finance/presentation/settlement_screen_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement** both screens; navigate list → detail → settlement with `MaterialPageRoute` as the other screens do.

- [ ] **Step 4: Run the tests, the string-literal check and analyze** (as Task 8 step 4, finance presentation and dashboard directories)

Expected: PASS; grep prints nothing; analyze clean.

- [ ] **Step 5: Commit**

```bash
git add lib test
git commit -m "feat(finance): add counterparty detail and settlement entry"
```

---

### Task 10: Finance form, deal fields, status sheet, flock-history finance action, import switch

**Files:**
- Create: `lib/features/finance/presentation/deal_settlement_fields.dart`, `lib/features/finance/presentation/legacy_settlement_sheet.dart`
- Modify: `lib/features/finance/presentation/finance_screen.dart`, `lib/features/finance/presentation/finance_import_screen.dart`, `lib/features/finance/application/finance_import_parser.dart`, `lib/features/flocks/presentation/flock_history_screen.dart`, `lib/app/app_strings.dart`, `lib/app/record_entry.dart`, `lib/features/dashboard/presentation/dashboard_screen.dart` (pass counterparty and settlement controllers into `FinanceScreen`; wire the flock-history finance action)
- Compile fixes: `test/app/wiring/money_round_trip_test.dart` (builds `FinanceScreen`), `test/features/flocks/flock_history_screen_test.dart`
- Test: `test/features/finance/presentation/deal_settlement_fields_test.dart`, `legacy_settlement_sheet_test.dart`, `finance_screen_test.dart` and `finance_import_screen_test.dart` (update), `test/features/finance/application/finance_import_parser_test.dart` (extend), `test/features/flocks/flock_history_screen_test.dart` (extend)

**Interfaces:**
- Consumes: Tasks 2, 5, 8.
- Produces (`deal_settlement_fields.dart`): `enum DealSettlementMode { cashInFull, credit, partial }` (labels «نقدی کامل» / «نسیه» / «پرداخت بخشی»); `final class DealSettlementFieldsController extends ChangeNotifier` (constructor `({required CurrencyUnit currencyUnit, bool editing = false})`) holding mode, counterparty, partial amount text, method (نقدی / کارت‌به‌کارت / سایر — **no check**, D2), due date, with `String? validate({required MoneyRial total})` returning a `CoreMessages` text (balance without counterparty, partial not strictly between 0 and total, paid above total) and `DealSettlement? build({required MoneyRial total})` (cash in full → `paid: total`; credit → `paid: 0`; partial → the typed text converted once with `displayToRial` using the constructor's unit). In `editing` mode (the mode selector and paid fields are hidden because the remaining is unknown to the form) `validate` checks nothing, leaving the balance rules to the repository, and `build` returns a `DealSettlement` that carries only the counterparty (paid and method are ignored on update) plus `DateTime? get dueDate` (already `calendarDay`'d); `DealSettlementFields({required DealSettlementFieldsController controller, required CounterpartyController counterparties, required CurrencyUnit currencyUnit, bool showDueDate = true})` widget: mode segmented control, counterparty row (opens the picker; labelled optional in cash-in-full), partial amount field, method selector when paid > 0, due-date row when a balance remains, one-line helpers (spec §3.4: «مبلغ کل معامله جدا از مبلغ پرداخت‌شده است»; «سررسید یعنی موعد تسویه»; «چک را پس از وصول از صفحهٔ طرف حساب ثبت کنید»).
- Produces (`legacy_settlement_sheet.dart`): `showLegacySettlementSheet(BuildContext, {required FinancialEntry entry, required SettlementController settlements, required CounterpartyController counterparties, required CurrencyUnit currencyUnit})` → `Future<bool>` using the same fields plus a paid-on date (default the entry's day) and calling `settleLegacyEntry(entryId, settlement, paidOn:, dueDate:)` — the due-date row stays and its value is passed on; the decision is final, so the sheet says so in one line.
- `FinanceScreen` gains required `counterparties` and `settlements` controllers; its old payment-method section becomes `DealSettlementFields`; new entries are saved with `settlement: fields.build(...)` (never null from the form) and `due date` from the fields. **Editing** a tracked entry offers total, category/item, counterparty and due date only — no paid amount (owner: only the total is edited, the paid part follows); `_startEdit` prefills `dueDate` and the counterparty (it used to rewrite `dueDate` from a draft the form never filled), and prefills the date as local midnight of the shown day (`DateTime(d.year, d.month, d.day)` with `d = dealDay(entry.entryDate)`) so `calendarDay` on save returns the same day even for older entries stored as instants. For a tracked entry the direction selector is shown **disabled with the hint** «جهت معامله پس از تعیین وضعیت تسویه قابل تغییر نیست» (`AppStrings.financeDirectionLockedHint`), never enabled-then-rejected (D4). In the list the state label, the remaining and the «تعیین وضعیت» action sit in a line **under** the row (like `financeSaleOwnedNote`), not in its trailing `Row` (`finance_screen.dart:359`), so a 360-dp row cannot overflow. Each list row shows a text state: «تسویه بررسی نشده» (with the action «تعیین وضعیت» for unreviewed rows, sale-owned ones included), «تسویه‌شده», or «مانده» + amount; sale-owned rows still hide edit/delete.
- `FlockHistoryScreen` gains `onOpenFinance(Flock)` (a «مالی» button on completed rows next to «فروش‌ها», same `_completedTrailing` column); the dashboard opens `FinanceScreen` for that flock.
- Import: `parseFinanceImportWorkbook(..., {bool settleAll = false, DateTime? today})` (keep its other parameters; the defaults keep existing callers and tests compiling, and `today` makes the future-date check testable) attaches `DealSettlement(paid: amount, method: cash)` to each draft when true, and reports a row dated in the future as that row's `skipReason`; false → `settlement: null` (unreviewed), exactly as before. The import screen gets the switch (default off), keeps the picked file's bytes and re-parses them whenever the switch toggles (the parser runs when the file is picked, so a later toggle would otherwise change nothing), hides the method selector while it is on, and says the rows are recorded as cash.

- [ ] **Step 1: Write the failing tests:**
  - fields: `'cash in full builds paid equal to the total and needs no counterparty'`; `'credit without a counterparty fails validation'`; `'partial must be above zero and below the total after toman conversion'`; `'a due date row appears only while a balance remains'`; `'in editing mode validate checks nothing and build carries only the counterparty'`; `'the method selector offers no check and shows the cheque hint'`.
  - finance screen (fake controller): `'saving a credit expense passes the counterparty, due date and paid zero'`; `'an unreviewed row shows the unreviewed label and the status action'`; `'a tracked row shows its remaining as text'`; `'a sale-owned row has the status action but no edit or delete'`; `'editing a tracked entry prefills its due date and counterparty and offers no paid amount'`; `'editing a tracked entry shows the direction selector disabled with its hint'`; `'saving an unchanged edit of an entry stored as an instant at 20:30Z on the 11th keeps the 11th'`; `'a tracked row with its status line fits at width 360, scale 1.5'` (`takeException()` is null).
  - sheet: `'paid in full on a date calls settleLegacyEntry with that date'`; `'unpaid requires a counterparty'`; `'the chosen due date is passed to settleLegacyEntry'`.
  - flock history: `'a completed flock offers its finance and an active row does not'`.
  - import: `'by default rows are saved unreviewed and the method selector shows'`; `'the switch saves every row paid in full and hides the selector'`; parser: `'settleAll attaches a full payment to each draft'`; `'with settleAll a future-dated row is skipped with its reason and the others import'` (via the injectable `today`); screen: `'toggling the switch re-parses so the preview and skipped rows match it'`.

- [ ] **Step 2: Run to verify failure**

Run: `flutter test test/features/finance/presentation/ test/features/finance/application/finance_import_parser_test.dart test/features/flocks/flock_history_screen_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement.** Update the existing finance screen/import tests for the replaced section rather than weakening them; keep their pinned Persian strings that still exist.

- [ ] **Step 4: Run the finance, flocks, dashboard and app suites, the string-literal check, then analyze**

Run: `flutter test test/features/finance/ test/features/flocks/ test/features/dashboard/ test/app/`, then the grep, then `flutter analyze`
Expected: PASS apart from the two known overflow cases (same messages as the baseline recorded in Task 8); grep prints nothing; analyze clean.

- [ ] **Step 5: Commit**

```bash
git add lib test
git commit -m "feat(finance): choose payment terms when recording a deal"
```

---

### Task 11: Sales form — buyer, amount received today, due date

**Files:**
- Modify: `lib/features/sales/presentation/sales_screen.dart`, `lib/features/sales/application/sales_controller.dart`, `lib/app/app_strings.dart`, `lib/app/record_entry.dart`, `lib/features/dashboard/presentation/dashboard_screen.dart` (pass `CounterpartyController` and `SettlementController` into `SalesScreen`)
- Test: `test/features/sales/presentation/sales_screen_test.dart`, `test/features/sales/application/sales_controller_test.dart` (extend)

**Interfaces:**
- Consumes: Tasks 6, 8, 10 (`DealSettlementFields`, `DealSettlementFieldsController`, `showLegacySettlementSheet`).
- Produces: `SalesScreen` gains required `counterparties` and `settlements` controllers. The form reuses `DealSettlementFields` (modes «نقدی کامل» default / «نسیه» / «پرداخت بخشی»; counterparty labelled «خریدار»; the due date row) and passes `settlement` and `dueDate` into `SaleDraft`; the fields are hidden while a sale adopts an existing income entry (D7) with a one-line note «وضعیت تسویه را از صفحهٔ مالی تعیین کنید». Editing a sale shows total, buyer and due date, no payment fields (D4); for a sale whose entry is still *unreviewed* the buyer and due date are hidden (the repository ignores them there) and the «تعیین وضعیت» action is offered instead. Each list row shows the buyer's name (looked up through `watchAll(includeArchived: true)` so an archived buyer still shows), then «تسویه بررسی نشده» (with the status action `showLegacySettlementSheet`, which is why `settlements` is needed) or the remaining as text; delete keeps its confirmation and surfaces `errorEntryHasSettlements`.

- [ ] **Step 1: Write the failing widget/controller tests** (fakes): `'a new sale defaults to cash in full and saves paid equal to the total'`; `'credit without a buyer shows the message and does not save'`; `'partial with the amount typed in Persian toman converts to rial'`; `'adopting an income entry hides the settlement fields'`; `'the row shows the buyer (archived too) and the remaining as text'`; `'an unreviewed sale row says so and offers the status action'`; `'editing a sale offers no payment fields'`; `'editing a sale whose entry is unreviewed hides buyer and due date and offers the status action'`; `'deleting a sale another receipt settles shows the settlement message'`; controller: `'passes the due date and settlement into the draft'`.

- [ ] **Step 2: Run to verify failure**

Run: `flutter test test/features/sales/presentation/ test/features/sales/application/`
Expected: FAIL.

- [ ] **Step 3: Implement.**

- [ ] **Step 4: Run the sales, dashboard and app suites, the string-literal check, then analyze**

Run: `flutter test test/features/sales/ test/features/dashboard/ test/app/`, then the grep, then `flutter analyze`
Expected: PASS apart from the two known overflow cases (same messages as the baseline recorded in Task 8); grep prints nothing; analyze clean.

- [ ] **Step 5: Commit**

```bash
git add lib test
git commit -m "feat(sales): record the buyer and what was received today"
```

---

### Task 12: Acceptance test, docs, analyze, APK

**Files:**
- Create: `test/integration_counterparty_settlement_test.dart`
- Modify: `CLAUDE.md` (schema v5, backup v4, new invariants), `docs/superpowers/specs/2026-12-02-sales-credit-settlement-reports-design.md` (status line: part 2 implemented, device check pending)

**Interfaces:**
- Consumes: everything above (real Drift repositories, plain `test()`).

- [ ] **Step 1: Write the end-to-end tests** (real in-memory database, plain `test()`, real repositories and controllers):
  - `'spec scenario: sale 100M, receive 30M, owe 70M; the next receipt only lowers that'`.
  - `'one receipt of 50M settles a deal of farm A and a deal of farm B; the document exists once; the counterparty balance drops by exactly 50M'`.
  - `'a payment settles an expense deal and the payable falls'`.
  - `'a cash deal creates one document and one allocation; correcting its total and deleting it leave no orphan document'`.
  - `'an unreviewed sale stays out of the balance until settleLegacyEntry, then enters it'`.
  - `'backup round trip: export, wipe, restore keeps balances identical'` (through `BackupService` with a password).
  - `'closing the cycle does not block a late receipt, a late total correction or a late buyer change'`.
  - `'a cash deal's origin document edited on the counterparty screen to also pay a second deal stops being an origin; both balances stay right, the first deal cannot be deleted, and a backup of that state restores'`.
  - `'a v4 database (entries, a sale, a closed flock) opens at v5 and keeps its data'` (reuse the generated v4 schema helper from Task 1).

- [ ] **Step 2: Run them; a failure is a defect to fix in the task that built it**

Run: `flutter test test/integration_counterparty_settlement_test.dart`
Expected: PASS (these tests exercise code built in Tasks 1–11, so any failure is a real defect in the task that built it: fix it there with its own RED test).

- [ ] **Step 3: Update `CLAUDE.md`** — schema v5 and the `payments` removal; backup document v4; a bullet «Settlement» next to «Sales» (deal = entry, `settlement_state`, origin document, the pure `findSettlementViolation` + guard `ensureSettlementsConsistent`, unreviewed entries never in balances, documents editable after close-out, calendarDay/dealDay); the status line for part 2 (and the spec note «اجراشده؛ منتظر بررسی روی گوشی»).

- [ ] **Step 4: Verify everything this plan touched**

Run: `flutter analyze`, then `flutter test test/core/ test/features/finance/ test/features/sales/ test/features/flocks/ test/features/dashboard/ test/features/reports/ test/app/ test/integration_counterparty_settlement_test.dart test/integration_full_v1_flow_test.dart`, then the string-literal grep.
Expected: analyze clean; tests PASS except the two known `app_shell_test` overflow failures; grep prints nothing.

- [ ] **Step 5: Build the APK (do not install)**

Run: `flutter build apk --debug`
Expected: builds `build/app/outputs/flutter-apk/app-debug.apk`. Install only when the user asks.

- [ ] **Step 6: Commit**

```bash
git add test/integration_counterparty_settlement_test.dart CLAUDE.md docs/superpowers/specs/2026-12-02-sales-credit-settlement-reports-design.md
git commit -m "test(finance): cover credit, shared settlement and backup end to end"
```
