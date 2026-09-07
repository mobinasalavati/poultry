# Plan 012: Let the farmer record income and see the entries they've made

> phased-delivery: stage=phase-plan planning_baseline=415973db23be16fcb7dac03f4f035dd2c4ddbc93 roadmap=unknown status=complete

> **Executor instructions**: Follow this plan step by step. Run every
> verification command and confirm the expected result before moving to the
> next step. If anything in the "STOP conditions" section occurs, stop and
> report — do not improvise. When done, update the status row for this plan
> in `plans/README.md`.
>
> **Drift check (run first)**: `git diff --stat <baseline SHA from plans/README.md>..HEAD -- lib/features/finance`
> If any file changed since the baseline, compare the "Current state" excerpts
> against the live code before proceeding; on a mismatch, treat it as a STOP
> condition.

## Status

- **Priority**: P2
- **Effort**: M
- **Risk**: LOW
- **Depends on**: `plans/008-money-and-jalali-display.md` (money formatting),
  `plans/010-design-system.md` (components)
- **Category**: gap
- **Planned at**: commit `bceae8d`, 2026-08-26

## Why this matters

The dashboard and the reports screen both display **سود** (profit). Profit is
`totalIncome - totalExpenses`. There is no way to record income.

`FinanceScreen` hardcodes `direction: FinanceDirection.expense` on every entry
it saves. `FinanceDirection.income` exists in the domain, the database column
stores it, `watchSummary` sums it — and no UI ever produces it. So `totalIncome`
is always zero and every profit figure the app has ever shown is the negative
of total expenses.

The screen has a second gap: it is write-only. There is no list of entries, no
way to see what was recorded, no way to correct a typo. A farmer who fat-fingers
`۵۰۰۰۰۰۰` instead of `۵۰۰۰۰۰` has no recourse inside the app.

The product spec (§2, must-have) requires both: "Record broiler income" and
the entry categories for expenses.

## Current state

**The whole finance screen** —
`lib/features/finance/presentation/finance_screen.dart:32-70`:

```dart
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('مالی')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          TextField(controller: _itemController, decoration: const InputDecoration(labelText: 'چه چیزی خریداری شد؟')),
          const SizedBox(height: 12),
          TextField(controller: _categoryController, decoration: const InputDecoration(labelText: 'دسته‌بندی هزینه')),
          const SizedBox(height: 12),
          TextField(controller: _amountController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'مبلغ (تومان)')),
          if (_error != null) Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Text(_error!)),
          const SizedBox(height: 12),
          FilledButton(onPressed: _save, child: const Text(AppStrings.save)),
        ]),
      );

  Future<void> _save() async {
    final amount = _parseDigits(_amountController.text);
    if (amount == null || _itemController.text.trim().isEmpty || _categoryController.text.trim().isEmpty) {
      setState(() => _error = 'نام خرید، دسته‌بندی و مبلغ را وارد کنید');
      return;
    }
    try {
      await widget.controller.saveFinancialEntry(FinancialEntryDraft(
        flockId: widget.flockId,
        item: _itemController.text,
        category: _categoryController.text,
        amount: displayToRial(amount: amount, unit: CurrencyUnit.toman),
        direction: FinanceDirection.expense,      // ← always an expense
        entryDate: widget.date,
        paymentMethod: PaymentMethod.cash,        // ← always cash
      ));
```

**The domain already models both directions** —
`lib/features/finance/domain/finance_models.dart:4-6`:

```dart
enum FinanceDirection { expense, income }

enum PaymentMethod { cash, check, credit, other }
```

**The repository already sums both** —
`lib/features/finance/data/finance_repository.dart:69-86`:

```dart
      for (final row in rows) {
        switch (row.direction) {
          case 'expense':
            expenses += row.amountRial;
          case 'income':
            income += row.amountRial;
          default:
            throw StateError('Unknown finance direction: ${row.direction}');
        }
      }
```

**But the repository has no read method for individual entries.** Its interface
is only:

```dart
// lib/features/finance/data/finance_repository.dart:9-17
abstract interface class FinanceRepository {
  Future<void> save(FinancialEntryDraft draft);

  Stream<FinanceSummary> watchSummary(
    FlockId flockId, {
    DateTime? start,
    DateTime? end,
  });
}
```

So this plan **does** add repository methods — unlike plan 010, that is in
scope here.

**The `item` field is stored inside `note`** —
`finance_repository.dart:44-48`:

```dart
            note: Value(
              [if (draft.item?.trim().isNotEmpty ?? false) 'خرید: ${draft.item!.trim()}', draft.note]
                  .whereType<String>()
                  .join(' | '),
            ),
```

Note the hardcoded Persian prefix `'خرید: '` ("purchase:") — which will read
wrong on an income entry. Step 3 addresses it.

**The controller** — `lib/features/finance/application/finance_controller.dart:6-15`,
a thin pass-through with `saveFinancialEntry` and `watchFinanceSummary`.

**Repo conventions to match**: repository interface + `Drift…` implementation
in the same `data/` file; UUID primary keys via `const Uuid()`; `.toUtc()` on
every stored `DateTime`; validation throws `ArgumentError` with a Persian
message from `AppStrings` (plan 009).

## Commands you will need

| Purpose      | Command                                                     | Expected on success |
|--------------|-------------------------------------------------------------|---------------------|
| Analyze      | `flutter analyze`                                           | `No issues found!`  |
| Tests        | `flutter test`                                              | `All tests passed!` |
| Focused      | `flutter test test/features/finance`                        | all pass            |
| Acceptance   | `flutter test test/integration_full_v1_flow_test.dart`      | passes              |

**Toolchain note**: if `flutter` fails with
`shared.sh: line 5: $'\r': command not found`, use the Windows toolchain:
`cmd.exe /c "cd /d C:\Users\Mobina\Desktop\Projects\Flutter\Poultryfarm && flutter test"`.

**Do NOT run `dart run build_runner build`** — no table changes.

## Scope

**In scope**:
- `lib/features/finance/data/finance_repository.dart` (add read + delete)
- `lib/features/finance/domain/finance_models.dart` (add a `FinancialEntry` read model)
- `lib/features/finance/application/finance_controller.dart`
- `lib/features/finance/presentation/finance_screen.dart` (rebuild)
- `lib/app/app_strings.dart`
- `test/features/finance/**`

**Out of scope** (do NOT touch, even though they look related):
- `lib/core/database/tables.dart`. The `FinancialEntries` table already has
  everything needed (`direction`, `paymentMethod`, `dueDate`, `note`). **No
  schema change, no migration, no `build_runner`.**
- The `Payments` table and payment-status tracking (pending / partially paid /
  paid / overdue). The spec wants it; it is a larger feature with its own
  repository and UI, and bolting it onto this plan would double the diff.
  Deferred deliberately.
- Flock closeout, sold birds/kg, cost-per-kg, cost-per-bird — plan 013.
- The dashboard and reports screens. They already display `FinanceSummary` and
  will simply start showing a non-zero income once entries exist.

## Git workflow

- Branch: `advisor/012-finance-income-and-entries`
- Commit per step; e.g. `feat(finance): record income entries`,
  `feat(finance): list and delete entries`
- Do NOT push or open a PR.

## Steps

### Step 1: A read model for entries

In `lib/features/finance/domain/finance_models.dart`, add a `FinancialEntry`
class alongside the existing `FinancialEntryDraft` — the draft is the write
shape, this is the read shape:

```dart
final class FinancialEntry {
  const FinancialEntry({
    required this.id,
    required this.flockId,
    required this.category,
    required this.amount,
    required this.direction,
    required this.entryDate,
    required this.paymentMethod,
    this.item,
    this.note,
  });

  final String id;
  final FlockId flockId;
  final String category;
  final MoneyRial amount;
  final FinanceDirection direction;
  final DateTime entryDate;
  final PaymentMethod paymentMethod;
  final String? item;
  final String? note;
}
```

Give it `==`/`hashCode` — `Flock` (`flock_models.dart:59-76`) and `ReportState`
both do, and a list of entries in a stream needs value equality to avoid
spurious rebuilds.

**Verify**: `flutter analyze` → `No issues found!`

### Step 2: Repository read and delete

Add to the `FinanceRepository` interface and its Drift implementation:

```dart
  /// Entries for a flock, newest first.
  Stream<List<FinancialEntry>> watchEntries(FlockId flockId);

  /// Removes one entry. Used to correct a mistaken record.
  Future<void> delete(String id);
```

Implementation notes:
- `watchEntries` mirrors `watchSummary`'s query shape, ordered
  `OrderingTerm.desc(entry.entryDate)`, mapped through a private `_toDomain`
  like the other repositories have (`flock_repository.dart:105-117` is the
  pattern).
- `_toDomain` parses `direction` and `paymentMethod` with
  `FinanceDirection.values.byName(row.direction)` —
  `schedule_repository.dart:100-103` uses `byName` for exactly this and is the
  convention. Note `watchSummary` instead uses a string `switch` with a
  `default: throw StateError`; do not copy that — `byName` throws on unknown
  values on its own.
- `delete` is a hard delete. The spec says "Important records are retained
  rather than destructively deleted" (§4) — but that is about flock history,
  not a mistyped expense. Still: **the UI must confirm before deleting**
  (spec §7: "Confirm destructive actions"), which step 5 handles.

**Verify**: write the tests in step 3 first if you prefer; otherwise
`flutter analyze` → clean.

### Step 3: Fix the `item` prefix, and test the repository

The hardcoded `'خرید: '` prefix in `finance_repository.dart:45` reads wrong on
income ("purchase: bird sale"). Make the prefix depend on the direction —
`'خرید: '` for expense, `'فروش: '` for income — or, better, drop the prefix and
store the item verbatim, since `FinancialEntry.item` now surfaces it as its own
field. **Prefer dropping the prefix**: prefixing a value inside a free-text
column is the kind of thing that becomes unparseable later.

If you drop it, `_toDomain` must still read older rows that have the prefix.
Handle it by stripping a leading `'خرید: '` when parsing, with a comment saying
it is backward compatibility for entries written before this change.

Add to `test/features/finance/data/finance_repository_test.dart` (real
in-memory Drift, matching the file's existing setup):
- saving an income entry and reading it back with `direction == income`
- `watchEntries` returns newest first
- `watchSummary` totals income and expenses separately from a mixed set
- `delete` removes one entry and the summary updates
- an entry saved with an `item` round-trips through `FinancialEntry.item`

**Verify**: `flutter test test/features/finance/data` → all pass.

### Step 4: Controller methods

Add pass-throughs to `FinanceController`, matching its existing thin style:

```dart
  Stream<List<FinancialEntry>> watchEntries(FlockId flockId) =>
      repository.watchEntries(flockId);

  Future<void> deleteEntry(String id) => repository.delete(id);
```

**Verify**: `flutter analyze` → clean.

### Step 5: Rebuild the finance screen

The screen becomes two parts: an entry form and a list.

```
┌──────────────────────────────────────────┐
│ مالی                                      │  ← AppBar
├──────────────────────────────────────────┤
│  [ هزینه ]  [ درآمد ]                     │  ← SegmentedButton, 56dp
│                                           │
│  شرح                                      │  ← item
│  دسته‌بندی                                 │  ← category
│  مبلغ (تومان)                             │  ← amount, unit from settings
│  روش پرداخت: [نقدی][چک][نسیه]             │  ← PaymentMethod
│                                           │
│  [ + ذخیره ]                              │  ← PrimaryAction, 64dp
├──────────────────────────────────────────┤
│ ثبت‌های اخیر                               │  ← Section
│  ۱۴۰۵/۰۱/۲۳  دان        −۱٬۲۰۰٬۰۰۰ تومان │  ← LedgerRow, rust
│  ۱۴۰۵/۰۱/۲۰  فروش مرغ  +۸٬۵۰۰٬۰۰۰ تومان │  ← LedgerRow, pine
└──────────────────────────────────────────┘
```

Requirements:

- **Direction selector** at the top, defaulting to `هزینه` (expense) since that
  is the common case. Selecting `درآمد` changes: the item label (`شرح فروش`),
  the category label, and the sign/colour in the list.
- **Payment method** — `PaymentMethod` has four values; expose `نقدی` (cash),
  `چک` (check), `نسیه` (credit) and default to cash. `other` need not be
  exposed. This replaces the hardcoded `PaymentMethod.cash`.
- **Amount unit** from `widget.currencyUnit` (plan 008 added the parameter),
  used for both the label and `displayToRial`.
- **The list** below, from `watchEntries`, using `LedgerRow` (plan 010) with a
  Jalali date (plan 008's `formatJalali`), the category, and the signed amount
  in `pine` for income / `rust` for expense.
- **Delete** — long-press is forbidden by the spec ("Do not require swipe-only,
  drag, long-press"). Put a visible delete icon button at `targetMin` on each
  row, and show an `AlertDialog` confirming with the entry's description and
  amount before deleting.
- **Busy state** on save — use plan 010's `PrimaryAction` busy state so a
  double-tap cannot write two entries. The current screen has no such guard.
- Clear the form fields after a successful save and keep the user on the
  screen (the current screen pops immediately, which makes recording three
  expenses in a row needlessly slow). Show the existing `ثبت شد` snackbar.

**Verify**: `flutter test test/features/finance/presentation` → passes; update
the existing test's expectations for the new layout, preserving its assertion
that a Persian-digit amount saves correctly.

### Step 6: Widget tests for the new behaviour

Add to `test/features/finance/presentation/finance_screen_test.dart`:
- selecting `درآمد` and saving produces a draft with
  `direction == FinanceDirection.income`
- the saved amount converts using the screen's currency unit, not a hardcoded
  one (run the same input through both units and assert different rial values)
- a saved entry appears in the list
- tapping delete shows a confirmation dialog, and dismissing it deletes nothing
- confirming the dialog removes the entry
- double-tapping save produces exactly one entry

**Verify**: `flutter test test/features/finance` → all pass.

### Step 7: Full suite

```bash
flutter analyze
flutter test
flutter test test/integration_full_v1_flow_test.dart
```

**Verify**: `No issues found!`, `All tests passed!`.

## Test plan

- `test/features/finance/data/finance_repository_test.dart` — the five
  repository cases in step 3.
- `test/features/finance/presentation/finance_screen_test.dart` — the six
  widget cases in step 6, plus the existing Persian-digit case preserved.
- Structural pattern: the existing files in `test/features/finance/` — real
  in-memory Drift for the repository, `testWidgets` + `MaterialApp` for the
  screen.
- Verification: `flutter test` → all pass.

## Done criteria

ALL must hold:

- [ ] `flutter analyze` exits 0 with `No issues found!`
- [ ] `flutter test` exits 0 with `All tests passed!`
- [ ] `grep -n "FinanceDirection.expense" lib/features/finance/presentation/finance_screen.dart`
      shows it only as a default selection, never as a hardcoded save value
- [ ] `grep -n "PaymentMethod.cash" lib/features/finance/presentation/finance_screen.dart`
      shows it only as a default selection
- [ ] A test proves an income entry raises `FinanceSummary.totalIncome`
- [ ] A test proves double-tapping save writes one entry
- [ ] `git diff --stat -- lib/core/database/` is empty — no schema change
- [ ] `flutter test test/integration_full_v1_flow_test.dart` passes
- [ ] `plans/README.md` status row updated

## STOP conditions

Stop and report back (do not improvise) if:

- Any "Current state" excerpt does not match the live code.
- You conclude a schema change is needed. It is not — every column this plan
  uses already exists.
- Plans 008 and 010 have not landed — check
  `ls lib/core/money/money_format.dart lib/app/design/`.
- `watchSummary`'s `default: throw StateError('Unknown finance direction: …')`
  fires during your tests. That means a row was written with a direction string
  outside `expense`/`income`; report the value.
- Deleting an entry leaves `watchSummary` stale in a test — that would indicate
  the summary stream is not reactive, which is plan 006's territory. Report it.
- You want to add payment-status tracking. It is explicitly deferred.

## Maintenance notes

- **Payments are still not tracked.** The `Payments` table
  (`tables.dart:129-143`) has no repository and the spec's cash/check/credit
  status, due dates and paid dates are unimplemented. This plan records the
  *method* on the entry but not the *obligation*. That is the largest remaining
  finance gap after this lands.
- `delete` is a hard delete by design, guarded by a confirmation dialog. If
  audit history ever matters for finance, this becomes a soft delete with a
  `deletedAt` column — a schema change, deliberately not made now.
- The `'خرید: '` prefix stripping in `_toDomain` is backward compatibility for
  rows written before this plan. It can be removed once no device holds such
  rows — which for an unreleased app is now, if the team agrees.
- A reviewer should check: the amount's label unit and its conversion unit come
  from the same variable, the delete confirmation cannot be bypassed, and no
  long-press interaction was introduced.
