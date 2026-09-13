# Finance Excel Import Design

## Goal
Let a farmer import a shopping-list Excel file into the Finance ledger instead of retyping each purchase by hand, reusing the category/item data the Finance screen already suggests.

## Scope
One new import flow for expense entries, added to the existing Finance feature. It does not touch the printing/report-export idea raised alongside it — that is a separate, independent feature with its own design.

## Entry point
A new "درون‌ریزی از اکسل" (Import from Excel) action on the Finance screen, alongside the existing add-entry action. Like the rest of the Finance screen, it is only reachable when a flock is active; imported rows are always recorded against that active flock. There is no per-file flock picker.

## File format and parsing
- New dependency: `excel` (pure-Dart `.xlsx` reader, no native plugin, consistent with the app's offline/Android-first constraints).
- Fixed column order, one row per purchase: date, item, quantity, unit price, amount. The first row is treated as a header and always skipped.
- **Date** — Persian/Shamsi text (e.g. `۱۴۰۴/۰۶/۲۲`). Normalized to ASCII digits via the existing `toLatinDigits` (`lib/core/format/persian_numerals.dart`), then parsed as a Jalali date and converted to a UTC `DateTime`. `lib/core/date/jalali_date_service.dart` currently only formats `DateTime → Jalali string`; this adds the reverse, `DateTime? parseJalali(String)`.
- **Amount** — read directly from the amount column via the existing Persian-numeral parsing helpers (`tryParsePersianInt`), then converted to canonical rial with the existing `displayToRial(amount:, unit:)` (`lib/core/money/money.dart`) using the farm's current currency-unit setting — the same conversion the manual entry form already applies to typed amounts, so a shopping list written in تومان (the common case) lands correctly rather than being read as ریال. Quantity and unit price are carried along for display in the preview but are not used to recompute the amount — the file already provides a total per row.
- **Direction** — always `FinanceDirection.expense` (a shopping list is purchases, never income).
- **Payment method** — asked once, before parsing begins (a single cash/check/credit/other selector), and applied to every imported row. The Excel file is not expected to carry a payment method per row.

## Category auto-matching
`FinancialEntryDraft` requires both `category` and an optional `item`; the Excel file only has an item column. Each row's item text (trimmed) is matched against the item lists already used for the Finance screen's autocomplete, `expenseCategoryGroups` in `lib/features/finance/domain/finance_category_suggestions.dart`, to fill in the category automatically (e.g. "ذرت" → `خوراک دام`). A row whose item text matches nothing in that list still imports — it falls back to category `ملزومات` with the original text kept as `item` — rather than being rejected outright.

## Preview and confirmation
After parsing, a preview screen lists every row with its resolved date, category, item, and amount, plus a per-row status:
- **Ready** — parsed cleanly, will be imported.
- **Skipped**, with a reason — unparseable date, or a missing/zero amount.

A summary line at the top gives the count of each (e.g. "۴۲ ردیف آماده، ۳ ردیف رد شد"). There is no inline row editing in this iteration; a wrong value in an imported row is corrected afterward the same way any hand-entered mistake is, through the Finance screen's existing edit-entry flow. Confirming the import saves only the "ready" rows.

## Storage
`FinanceRepository` gains `Future<void> saveAll(List<FinancialEntryDraft> drafts)`. `DriftFinanceRepository`'s implementation wraps all inserts in a single Drift transaction, rather than issuing one `save()` call per row, so a multi-row import is atomic and fast.

## Error handling
- File picker cancelled → return to the Finance screen with no change.
- File is not a valid `.xlsx`, or has zero data rows → a clear error message; nothing is saved.
- Individual bad rows do not block the rest of the file (see Preview and confirmation above).

## Testing
- Unit tests for date parsing (`parseJalali`), category auto-matching, and row-level parsing/validation, built against an in-memory `excel` workbook constructed in the test itself (no fixture file needed).
- A `FinanceRepository.saveAll` test against a real in-memory Drift database (`DriftFinanceRepository`), following the existing `flock_repository_test.dart` style of exercising the real repository rather than a fake.
- A widget test for the preview screen covering: all-clean rows, a mix of ready/skipped rows, and confirming only saves the ready ones.
- Existing full test suite and `flutter analyze` must continue to pass.
