# Report slice B — plan B0 (feed hint, category tap-through) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add the one new one-line help hint (daily feed) and make each expense-category row in the report open a read-only sheet of that category's expense entries for the report range.

**Architecture:** `NumberField` gains an optional `helper` (small, backward-compatible); the daily-log feed field uses it. A pure function filters `ReportState.financeEntries` by category; a new sheet widget renders them with `LedgerRow`; the category rows in `reports_screen.dart` become tappable (≥ 48 dp, button semantics). No new data source, no schema/backup change.

**Tech Stack:** Flutter 3.47, existing design system (`lib/app/design/`), `flutter_test`.

**Spec:** `docs/superpowers/specs/2026-12-03-report-karnameh-design.md` — sections «راهنمای یک‌خطی» and «لمس دسته‌بندی هزینه» (parent: `2026-12-02-sales-credit-settlement-reports-design.md`, bands 3.1 tap-through + 3.4 hints). Branch: `feat/report-karnameh` (already created; never work on master). This is plan B0 of three (B1: karnameh summary + event markers + sheet; B2: PDF) — B1/B2 are not part of this plan.

## Global Constraints

- Money is displayed **unsigned**: always through `formatMoney` / `MoneyValue`; never a visible `-` or `−`. A loss/direction is conveyed by words.
- Every user-facing Persian string under `lib/features/*/presentation/` is a named constant in `lib/app/app_strings.dart`; **no inline Persian literal**. Gate (run with the Grep tool, not `grep -P`, which fails in Git Bash): pattern `'[^']*[\x{0600}-\x{06FF}][^']*'` over `lib/features/*/presentation/` must return no matches.
- Design tokens only (`AppColors`, `AppSpacing`, `AppTypography` from `lib/app/design/tokens.dart`); no new hex colour, spacing value or font size. Touch targets ≥ `AppSpacing.targetMin` (48).
- RTL stays; Persian digits through the existing formatters; layouts must not overflow at width 360 with text scale 1.5.
- A component gaining a small backward-compatible optional parameter is fine; changing what an existing caller renders is not (`NumberField` callers that pass no `helper` must render exactly as before).
- Tests: run only the targeted test files named in each task (never the whole suite); no `testWidgets` wired to a real Drift `.watch()`; known baseline failure elsewhere: only `app_shell_test.dart` 'mobile shell fits width 360.0/412.0 scale 1.5'.
- `dart format` only the files you changed (never a directory). Stage explicit paths (never `git add -A`). Conventional Commits; every commit message ends with the line `Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>`. Do not install any APK.

## Review Focus

Failure modes the tests below do not otherwise exercise but a reviewer should check deliberately:

1. A user category literally named «سایر» (the pie's folded-tail label): tapping its row must open *that category's* entries, not an "other" bucket (Task 3 pins it).
2. Income entries that happen to share a category name with an expense category must never appear in that category's sheet or total (Task 2 pins it).
3. Categories are free text: «دان» and «دان » (trailing space) are two groups in the chart and must stay two groups in the sheet — the sheet filters by the exact string the chart groups by (Task 2 pins it).
4. The sheet total and rows at 360 dp / text scale 1.5 with a huge amount (9999999999999) must not overflow and must show no minus sign (Task 2 pins it).
5. The new helper line on the feed field at 360 dp / scale 1.5 must not overflow the form or change the other four fields (Task 1 pins it).

---

### Task 1: «مصرف دان همان روز» hint (`NumberField.helper`)

**Files:**
- Modify: `lib/app/design/number_field.dart`
- Modify: `lib/app/app_strings.dart` (add `dailyLogFeedHelper` next to `dailyLogFeedLabel`)
- Modify: `lib/features/daily_logs/presentation/daily_log_screen.dart` (the feed `NumberField`, around line 159)
- Test: `test/app/design/number_field_test.dart`, `test/features/daily_logs/presentation/daily_log_screen_test.dart`

**Interfaces:**
- Consumes: `AppTypography.label`, `AppColors.inkMuted` (tokens).
- Produces: `NumberField({..., String? helper})` — when non-null, shown as `InputDecoration.helperText` styled `AppTypography.label.copyWith(color: AppColors.inkMuted)` with `helperMaxLines: 3`; when null the decoration is exactly as before. `AppStrings.dailyLogFeedHelper` = `'دان مصرف‌شدهٔ همین روز را بنویسید.'`.

- [ ] **Step 1: Write the failing tests**

In `number_field_test.dart` (inside the existing `group('NumberField', …)`):
- `'shows the helper text under the field when given'`: pump `NumberField(label: 'تعداد', unit: 'قطعه', controller: c, helper: 'راهنما')`; `expect(find.text('راهنما'), findsOneWidget)`.
- `'has no helper text by default'`: pump without `helper`; `expect(tester.widget<TextField>(find.byType(TextField)).decoration!.helperText, isNull)`.
- `'a helper does not overflow at 360 wide and text scale 1.5'`: use `pumpUiPreview(tester, Scaffold(body: NumberField(..., helper: <a 90-character Persian sentence>)), 'number-field-helper', width: 360, textScale: 1.5)` (import `../../support/ui_preview.dart`); `expect(tester.takeException(), isNull)`.

In `daily_log_screen_test.dart`:
- `'the feed field carries the same-day consumption hint'`: pump exactly like the existing `'daily entry matches the green recording layout'` test (name `'daily-entry-feed-hint'`); `expect(find.text(AppStrings.dailyLogFeedHelper), findsOneWidget)` and `expect(find.byType(TextField), findsNWidgets(5))`.

- [ ] **Step 2: Run the tests to verify they fail**

Run: `flutter test test/app/design/number_field_test.dart test/features/daily_logs/presentation/daily_log_screen_test.dart`
Expected: FAIL — compile errors (`No named parameter with the name 'helper'`, `dailyLogFeedHelper` undefined).

- [ ] **Step 3: Implement**

Add `final String? helper;` + constructor param `this.helper` to `NumberField` and wire it into `InputDecoration` (`helperText`, `helperStyle`, `helperMaxLines: 3`), leaving the decoration unchanged when `helper == null`. Add the string constant. Pass `helper: AppStrings.dailyLogFeedHelper` to the feed `NumberField` only (not mortality, water, temperature or weight-gain).

- [ ] **Step 4: Run the tests to verify they pass**

Run: `flutter test test/app/design/number_field_test.dart test/features/daily_logs/presentation/daily_log_screen_test.dart`
Expected: PASS (all tests in both files, including the pre-existing 48 dp height test).

- [ ] **Step 5: Analyze, gate, commit**

Run: `flutter analyze lib/app/design/number_field.dart lib/app/app_strings.dart lib/features/daily_logs/presentation/daily_log_screen.dart test/app/design/number_field_test.dart test/features/daily_logs/presentation/daily_log_screen_test.dart` — Expected: `No issues found!`. Run the Persian-literal gate (Grep tool, see Global Constraints) — Expected: no matches. Run `dart format` on the five changed files only.

```bash
git add lib/app/design/number_field.dart lib/app/app_strings.dart lib/features/daily_logs/presentation/daily_log_screen.dart test/app/design/number_field_test.dart test/features/daily_logs/presentation/daily_log_screen_test.dart
git commit -m "feat(daily-logs): add a same-day hint under the feed field"
```
(append the Co-Authored-By trailer as the last line of the message)

---

### Task 2: Category entries filter and sheet widget

**Files:**
- Modify: `lib/features/reports/domain/report_chart_data.dart` (add `expenseEntriesForCategory`)
- Create: `lib/features/reports/presentation/report_category_sheet.dart`
- Modify: `lib/app/app_strings.dart` (add `reportsCategorySheetTotalPrefix` = `'جمع این دسته: '`, and `reportsCategoryRowHint` = `'معاملات این دسته را نشان بده'`)
- Test: `test/features/reports/domain/report_chart_data_test.dart`, create `test/features/reports/presentation/report_category_sheet_test.dart`

**Interfaces:**
- Consumes: `FinancialEntry` (`direction`, `category`, `item`, `amount`, `entryDate`), `FinanceDirection`, `LedgerRow(stacked: true, date:, cells:, cellSemanticLabels:, cellColors:)`, `MoneyValue`, `formatMoney`, `CurrencyUnit`, `AppStrings.reportsExpenseLegendLabel`.
- Produces:
  - `List<FinancialEntry> expenseEntriesForCategory(List<FinancialEntry> entries, String category)` — expense-direction entries whose `category` equals `category` **exactly** (the same key `buildExpenseByCategory` groups by), in input order.
  - `final class CategoryEntriesSheet extends StatelessWidget` with `const CategoryEntriesSheet({required String category, required List<FinancialEntry> entries, required CurrencyUnit currencyUnit, super.key})` — `entries` is the full period list; the widget filters with `expenseEntriesForCategory`. Shows the category as a title, then «جمع این دسته: » + unsigned total (`MoneyValue`, `AppColors.rust`), then one stacked `LedgerRow` per entry: first cell `entry.item ?? entry.category`, second cell the formatted amount with semantic label `'${AppStrings.reportsExpenseLegendLabel}: ${formatMoney(...)}'`, colour `AppColors.rust`.
  - `Future<void> showCategoryEntriesSheet({required BuildContext context, required String category, required List<FinancialEntry> entries, required CurrencyUnit currencyUnit})` — `showModalBottomSheet` (`isScrollControlled: true`, `SafeArea`, `SingleChildScrollView`, `AppSpacing.lg` padding, like the existing sheets in `reports_screen.dart`) hosting `CategoryEntriesSheet`.

- [ ] **Step 1: Write the failing tests**

`report_chart_data_test.dart` — group `expenseEntriesForCategory` (build entries with the file's existing helper or a local one):
- `'keeps only expense entries of exactly that category, in input order'`: entries [expense دان 3, expense دارو 2, expense دان 1] → returns the two دان entries in that order.
- `'never includes income entries that share the category name'`: income «دان» + expense «دان» → only the expense one.
- `'treats a trailing-space category as a different category'`: expense «دان » and «دان» → `expenseEntriesForCategory(entries, 'دان')` returns only the exact one.
- `'is empty for an unknown category'`.

`report_category_sheet_test.dart` (use `pumpUiPreview(tester, Scaffold(body: SingleChildScrollView(child: CategoryEntriesSheet(...))), 'category-sheet', width:, textScale:)` and the semantics-handle helper pattern from `report_financial_sections_test.dart`):
- `'lists only that category's expense entries and a total'`: entries دان 300 (item 'کیسه ۱'), دان 200 (no item), دارو 50, income دان 999; expect exactly 2 `LedgerRow`s inside the sheet, texts 'کیسه ۱' and 'دان' present, and the total semantics label `'${AppStrings.reportsCategorySheetTotalPrefix}${formatMoney(MoneyRial(500), unit)}'` found once (`find.bySemanticsLabel`).
- `'shows no minus sign and does not overflow at 360 wide, scale 1.5, with a huge amount'`: one entry of 9999999999999; `takeException` isNull; every `Text` has no `-` / `−`.

- [ ] **Step 2: Run the tests to verify they fail**

Run: `flutter test test/features/reports/domain/report_chart_data_test.dart test/features/reports/presentation/report_category_sheet_test.dart`
Expected: FAIL — compile errors (`expenseEntriesForCategory`, `CategoryEntriesSheet` undefined; new `AppStrings` constants undefined).

- [ ] **Step 3: Implement**

Add the pure function next to `buildExpenseByCategory` in `report_chart_data.dart`. Add the two strings to `AppStrings` (near `reportsCategoryChartTitle`). Create `report_category_sheet.dart` with `CategoryEntriesSheet` and `showCategoryEntriesSheet` per the Interfaces block (read-only; no edit or delete actions; same look as `_dayTransactionsList` in `reports_screen.dart`).

- [ ] **Step 4: Run the tests to verify they pass**

Run: `flutter test test/features/reports/domain/report_chart_data_test.dart test/features/reports/presentation/report_category_sheet_test.dart`
Expected: PASS (all tests in both files).

- [ ] **Step 5: Analyze, gate, commit**

Run `flutter analyze` on the changed lib and test files — Expected: `No issues found!`; run the Persian-literal gate — Expected: no matches; `dart format` the changed files only.

```bash
git add lib/features/reports/domain/report_chart_data.dart lib/features/reports/presentation/report_category_sheet.dart lib/app/app_strings.dart test/features/reports/domain/report_chart_data_test.dart test/features/reports/presentation/report_category_sheet_test.dart
git commit -m "feat(reports): add a sheet of one expense category's entries"
```
(append the Co-Authored-By trailer)

---

### Task 3: Make the category rows tappable

**Files:**
- Modify: `lib/features/reports/presentation/reports_screen.dart` (`_expenseCategoryChart`, the per-category `for` block, around lines 1081–1132)
- Test: `test/features/reports/presentation/reports_screen_test.dart`

**Interfaces:**
- Consumes: `showCategoryEntriesSheet` and `AppStrings.reportsCategoryRowHint` (Task 2); `report.financeEntries` (period-scoped); `AppSpacing.targetMin`.
- Produces: each category row (dot + name, bar, amount) is wrapped in `Semantics(button: true, hint: AppStrings.reportsCategoryRowHint, …)` + `InkWell` with `minHeight: AppSpacing.targetMin`; `onTap` calls `showCategoryEntriesSheet(context: context, category: categories[i].category, entries: report.financeEntries, currencyUnit: widget.currencyUnit)`. Visual layout of the rows is otherwise unchanged; the pie legend and the folded-«سایر» legend row are not tappable.

- [ ] **Step 1: Write the failing tests** (in `reports_screen_test.dart`, using the file's `_widenViewportForFinanceSection`, `_pumpReports`, `_controller`, `_financeEntry` helpers like the existing category tests)

- `'tapping a category row opens a sheet with only that category's expense entries'`: entries expense دان 300, expense دارو 200, income دان 999; `ensureVisible` then tap `find.text('دان')`; `pumpAndSettle`; expect one `CategoryEntriesSheet`, exactly one `LedgerRow` inside it, and the sheet total semantics label for 300.
- `'a category row is a 48 dp button with a hint'`: with the same entries, `tester.getSize(find.ancestor(of: find.text('دان'), matching: find.byType(InkWell)).first).height` ≥ `AppSpacing.targetMin`; with semantics enabled (`tester.ensureSemantics()` disposed in `finally`), the row's semantics has `isButton` and the hint `AppStrings.reportsCategoryRowHint`.
- `'a farmer category named «سایر» opens its own entries'`: 7+ categories so the pie folds, one of them literally `AppStrings.reportsOtherCategoryLabel`; tap that list row; the sheet's entry count equals that category's entries only.
- Existing tests in this file that count category texts (`find.text('دان')`, the dot-colour test) must still pass unchanged.

- [ ] **Step 2: Run the tests to verify they fail**

Run: `flutter test test/features/reports/presentation/reports_screen_test.dart --plain-name "category"`
Expected: the three new tests FAIL (tap opens nothing / no `InkWell` ancestor); existing category tests pass.

- [ ] **Step 3: Implement**

Wrap each category's row group in the `InkWell`/`Semantics` described above; keep every existing child (dot, name, bar `Stack`, amount `Text`, spacing) and their order so existing layout/colour tests are unaffected.

- [ ] **Step 4: Run the tests to verify they pass**

Run: `flutter test test/features/reports/presentation/reports_screen_test.dart test/features/reports/presentation/report_category_sheet_test.dart test/features/reports/presentation/report_financial_sections_test.dart test/features/reports/presentation/report_more_charts_test.dart`
Expected: PASS (all four files).

- [ ] **Step 5: Analyze, gate, commit**

Run `flutter analyze` on the changed files — Expected: `No issues found!`; run the Persian-literal gate — Expected: no matches; `dart format` the two changed files only.

```bash
git add lib/features/reports/presentation/reports_screen.dart test/features/reports/presentation/reports_screen_test.dart
git commit -m "feat(reports): open an expense category's entries from its row"
```
(append the Co-Authored-By trailer)

---

## Self-review (done)

- **Spec coverage:** «راهنمای دان» → Task 1 (the other three hints already exist, spec says untouched); «لمس دسته‌بندی» → Tasks 2–3 (rows ≥ 48 dp with button semantics, `LedgerRow` sheet, unsigned total, no «سایر» row in the list, exact-string grouping). The design's «اصلاح وضعیت» docs commit is already made (`6a0bdff`).
- **Type consistency:** `expenseEntriesForCategory`, `CategoryEntriesSheet`, `showCategoryEntriesSheet`, `AppStrings.reportsCategorySheetTotalPrefix`/`reportsCategoryRowHint`/`dailyLogFeedHelper` are named identically wherever used.
- **Out of scope here (later plans):** karnameh summary, event markers/sheet, new source streams, PDF changes (B1, B2).
