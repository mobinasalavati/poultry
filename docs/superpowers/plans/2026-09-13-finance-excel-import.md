# Finance Excel Import Implementation Plan

> phased-delivery: stage=phase-plan planning_baseline=a0603ab1cb6be5342984a1da6cdd54ffe4af6ed6 roadmap=unknown

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Let a farmer import a shopping-list `.xlsx` file into the Finance ledger as expense entries, instead of retyping each purchase by hand.

**Architecture:** A new pure-Dart parser (`finance_import_parser.dart`) turns spreadsheet bytes into a list of `ImportedRow`s (each either ready-to-save or skipped-with-a-reason), reusing the existing Jalali date parsing, Persian-numeral parsing, and category-suggestion data. A new two-phase screen (`FinanceImportScreen`, mirroring `BackupScreen`'s pattern) drives file-pick → preview → confirm, saving through a new `FinanceRepository.saveAll` that wraps every row in one Drift transaction. Entry point is a new icon button on the existing Finance screen's app bar.

**Tech Stack:** Flutter/Dart, Drift (SQLite), the `excel` package (pure-Dart `.xlsx` reader, new dependency), `shamsi_date` (already a dependency) for Jalali↔Gregorian conversion, `file_picker` (already a dependency, already used by `BackupScreen`).

**Spec:** `docs/superpowers/specs/2026-09-13-finance-excel-import-design.md`

## Global Constraints

- Every Persian string under `lib/features/*/presentation/` must be a named `AppStrings` constant — no inline literals (enforced by `grep -rnP "'[^']*[\x{0600}-\x{06FF}][^']*'" lib/features/*/presentation/`).
- Persian error text that originates below the presentation layer (data/application) goes in `CoreMessages` (`lib/core/messages.dart`), not `AppStrings` — the presentation layer displays `error.message` as-is (see `finance_screen.dart`'s `_save()`).
- Only colours/spacing/type styles from `lib/app/design/tokens.dart` (`AppColors`, `AppSpacing`, `AppTypography`) — no new hex colours or spacing values.
- Money is always a canonical rial integer (`MoneyRial`, `lib/core/money/money.dart`); a display amount in تومان is converted via `displayToRial`/`rialToDisplay`, never stored directly.
- Dates are stored in UTC; a repository method reading a date-bearing row back must call `.toUtc()` on it (Drift reconstructs stored `DateTimeColumn`s as local-flagged).
- The test suite favors real collaborators over hand-written fakes/mocks where practical (e.g. a real `DriftFinanceRepository` against an in-memory database), consistent with the existing `flock_repository_test.dart`/`finance_repository_test.dart` style — but this codebase's existing controller/screen tests do use hand-written fakes, and new tests in those same files should match that established local style rather than switch conventions mid-file.
- `flutter analyze` and the full `flutter test` suite must stay clean after every task.
- Commands run via PowerShell with the project's pub mirror env vars set, e.g.:
  `powershell.exe -NoProfile -Command '$env:FLUTTER_STORAGE_BASE_URL="https://storage.flutter-io.cn"; $env:PUB_HOSTED_URL="https://pub.flutter-io.cn"; cd "C:\Users\Mobina\Desktop\Projects\Flutter\Poultryfarm"; <command>'`

---

### Task 1: Add the `excel` dependency

**Files:**
- Modify: `pubspec.yaml:22` (insert after `  file_picker:`)

**Interfaces:**
- Produces: the `excel` package (`package:excel/excel.dart`), available to every later task — `Excel.decodeBytes(List<int>)`, `Excel.createExcel()`, `excel.tables` (`Map<String, Sheet>`), `sheet.rows` (`List<List<Data?>>`), `sheet.appendRow(List<CellValue?>)`, `workbook.encode()` (`List<int>?`), `TextCellValue`/`IntCellValue`/`DoubleCellValue` (all `.toString()` to plain text — verified by hand against the actual published 4.0.6 source, not just its docs).

- [ ] **Step 1: Add the dependency**

In `pubspec.yaml`, insert a new line right after `  file_picker:` (line 22) and before `  shamsi_date:`:

```yaml
  excel:
```

- [ ] **Step 2: Fetch packages**

Run:
```bash
powershell.exe -NoProfile -Command '$env:FLUTTER_STORAGE_BASE_URL="https://storage.flutter-io.cn"; $env:PUB_HOSTED_URL="https://pub.flutter-io.cn"; cd "C:\Users\Mobina\Desktop\Projects\Flutter\Poultryfarm"; flutter pub get'
```
Expected: `Got dependencies!`, with `excel` (resolving to `4.0.6`, the only version published to pub.dev at the time of writing) listed as newly added in `pubspec.lock`.

- [ ] **Step 3: Verify the project still analyzes clean**

Run:
```bash
powershell.exe -NoProfile -Command '$env:FLUTTER_STORAGE_BASE_URL="https://storage.flutter-io.cn"; $env:PUB_HOSTED_URL="https://pub.flutter-io.cn"; cd "C:\Users\Mobina\Desktop\Projects\Flutter\Poultryfarm"; flutter analyze'
```
Expected: `No issues found!`

- [ ] **Step 4: Commit**

```bash
git add pubspec.yaml pubspec.lock
git commit -m "chore: add excel dependency for finance import"
```

---

### Task 2: `parseJalali` — Jalali string to UTC `DateTime`

**Files:**
- Modify: `lib/core/date/jalali_date_service.dart`
- Test: `test/core/date/jalali_date_service_test.dart`

**Interfaces:**
- Consumes: `toLatinDigits(String)` (`lib/core/format/persian_numerals.dart`, already imported in this file); `Jalali(year, month, day)` and `DateException` from `package:shamsi_date/shamsi_date.dart` (`Jalali(...)` throws `DateException` for an out-of-range year/month/day — verified against the installed `shamsi_date: 1.1.1` source); `Jalali.toUtcDateTime()`.
- Produces: `DateTime? parseJalali(String text)` — the reverse of `formatJalali`'s `YYYY/MM/DD` convention, returning `null` (never throwing) for anything that isn't a valid Jalali date. Used by Task 4's parser for spreadsheet date cells.

- [ ] **Step 1: Write the failing tests**

Append to `test/core/date/jalali_date_service_test.dart`, inside the existing `void main() { ... }`, after the last `test(...)` block (before the closing `}`):

```dart
  test('parseJalali parses a valid Persian-digit date into a UTC DateTime', () {
    expect(parseJalali('۱۴۰۴/۱۰/۱۱'), DateTime.utc(2026, 1, 1));
  });

  test('parseJalali accepts ASCII digits too', () {
    expect(parseJalali('1404/10/11'), DateTime.utc(2026, 1, 1));
  });

  test('parseJalali returns null for an out-of-range day', () {
    expect(parseJalali('۱۴۰۴/۰۱/۳۲'), isNull);
  });

  test('parseJalali returns null for text with the wrong number of parts', () {
    expect(parseJalali('۱۴۰۴/۰۱'), isNull);
  });

  test('parseJalali returns null for non-numeric text', () {
    expect(parseJalali('نامعتبر'), isNull);
  });

  test('parseJalali returns null for an empty string', () {
    expect(parseJalali(''), isNull);
  });
```

- [ ] **Step 2: Run the tests to verify they fail**

Run:
```bash
powershell.exe -NoProfile -Command '$env:FLUTTER_STORAGE_BASE_URL="https://storage.flutter-io.cn"; $env:PUB_HOSTED_URL="https://pub.flutter-io.cn"; cd "C:\Users\Mobina\Desktop\Projects\Flutter\Poultryfarm"; flutter test test/core/date/jalali_date_service_test.dart'
```
Expected: FAIL — `parseJalali` isn't defined.

- [ ] **Step 3: Implement `parseJalali`**

In `lib/core/date/jalali_date_service.dart`, add the import at the top of the file (line 1, before the existing `import '../format/persian_numerals.dart';`):

```dart
import 'package:shamsi_date/shamsi_date.dart';
```

Then insert this function after `toJalaliDate` (after line 32, before `const _jalaliMonthNames = [`):

```dart
/// Parses a Jalali date string in `YYYY/MM/DD` form (Persian or ASCII
/// digits) into a UTC [DateTime], or null if the text isn't a valid Jalali
/// date — the wrong number of parts, non-numeric text, or an out-of-range
/// year/month/day (`Jalali(...)` itself validates and throws
/// [DateException] for those). The reverse of [formatJalali]'s own
/// separator convention; the entry point the Excel-import parser uses for
/// spreadsheet date cells.
DateTime? parseJalali(String text) {
  final parts = toLatinDigits(text).trim().split('/');
  if (parts.length != 3) return null;
  final year = int.tryParse(parts[0]);
  final month = int.tryParse(parts[1]);
  final day = int.tryParse(parts[2]);
  if (year == null || month == null || day == null) return null;
  try {
    return Jalali(year, month, day).toUtcDateTime();
  } on DateException {
    return null;
  }
}
```

- [ ] **Step 4: Run the tests to verify they pass**

Run:
```bash
powershell.exe -NoProfile -Command '$env:FLUTTER_STORAGE_BASE_URL="https://storage.flutter-io.cn"; $env:PUB_HOSTED_URL="https://pub.flutter-io.cn"; cd "C:\Users\Mobina\Desktop\Projects\Flutter\Poultryfarm"; flutter test test/core/date/jalali_date_service_test.dart'
```
Expected: PASS, all tests.

- [ ] **Step 5: Commit**

```bash
git add lib/core/date/jalali_date_service.dart test/core/date/jalali_date_service_test.dart
git commit -m "feat: add parseJalali for reading Jalali date strings"
```

---

### Task 3: `matchExpenseCategoryForItem` — reverse category lookup

**Files:**
- Modify: `lib/features/finance/domain/finance_category_suggestions.dart`
- Test: `test/features/finance/domain/finance_category_suggestions_test.dart` (new)

**Interfaces:**
- Consumes: `expenseCategoryGroups` (`Map<String, List<String>>`, already defined in this file).
- Produces: `String? matchExpenseCategoryForItem(String item)`. Used by Task 4's parser.

- [ ] **Step 1: Write the failing tests**

Create `test/features/finance/domain/finance_category_suggestions_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/features/finance/domain/finance_category_suggestions.dart';

void main() {
  test('matches a known item to its category group', () {
    expect(matchExpenseCategoryForItem('ذرت'), 'خوراک دام');
  });

  test('matches an item after trimming surrounding whitespace', () {
    expect(matchExpenseCategoryForItem('  کنجاله سویا  '), 'خوراک دام');
  });

  test('matches an item from a different category group', () {
    expect(matchExpenseCategoryForItem('واکسن'), 'دارو و درمان');
  });

  test('returns null for an item that matches nothing', () {
    expect(matchExpenseCategoryForItem('چیز عجیب'), isNull);
  });

  test('returns null for an empty or blank item', () {
    expect(matchExpenseCategoryForItem('   '), isNull);
  });
}
```

- [ ] **Step 2: Run the tests to verify they fail**

Run:
```bash
powershell.exe -NoProfile -Command '$env:FLUTTER_STORAGE_BASE_URL="https://storage.flutter-io.cn"; $env:PUB_HOSTED_URL="https://pub.flutter-io.cn"; cd "C:\Users\Mobina\Desktop\Projects\Flutter\Poultryfarm"; flutter test test/features/finance/domain/finance_category_suggestions_test.dart'
```
Expected: FAIL — `matchExpenseCategoryForItem` isn't defined.

- [ ] **Step 3: Implement it**

Append to the end of `lib/features/finance/domain/finance_category_suggestions.dart` (after line 31, the closing of `expenseItemSuggestionsFor`):

```dart

/// Reverse lookup for imports: the expense category whose item list
/// contains an exact (trimmed) match for [item], or null when nothing
/// matches — e.g. free text the farmer typed that was never one of these
/// suggestions. Never applied to income, which has no item groups.
String? matchExpenseCategoryForItem(String item) {
  final trimmed = item.trim();
  if (trimmed.isEmpty) return null;
  for (final entry in expenseCategoryGroups.entries) {
    if (entry.value.contains(trimmed)) return entry.key;
  }
  return null;
}
```

- [ ] **Step 4: Run the tests to verify they pass**

Run:
```bash
powershell.exe -NoProfile -Command '$env:FLUTTER_STORAGE_BASE_URL="https://storage.flutter-io.cn"; $env:PUB_HOSTED_URL="https://pub.flutter-io.cn"; cd "C:\Users\Mobina\Desktop\Projects\Flutter\Poultryfarm"; flutter test test/features/finance/domain/finance_category_suggestions_test.dart'
```
Expected: PASS, all tests.

- [ ] **Step 5: Commit**

```bash
git add lib/features/finance/domain/finance_category_suggestions.dart test/features/finance/domain/finance_category_suggestions_test.dart
git commit -m "feat: add matchExpenseCategoryForItem for finance import"
```

---

### Task 4: `ImportedRow` model and the workbook parser

**Files:**
- Create: `lib/features/finance/domain/finance_import_models.dart`
- Create: `lib/features/finance/application/finance_import_parser.dart`
- Modify: `lib/core/messages.dart:18-19` (insert after `errorInitialBirdsInvalid`)
- Test: `test/features/finance/application/finance_import_parser_test.dart` (new)

**Interfaces:**
- Consumes: `parseJalali` (Task 2), `matchExpenseCategoryForItem` (Task 3), `tryParsePersianInt` (`lib/core/format/persian_numerals.dart`), `displayToRial` + `CurrencyUnit` + `MoneyRial` (`lib/core/money/money.dart`), `FinancialEntryDraft`/`FinanceDirection`/`PaymentMethod` (`lib/features/finance/domain/finance_models.dart`), `FlockId` (`lib/features/flocks/domain/flock_models.dart`), `Excel`/`Sheet`/`Data`/`CellValue` (`package:excel/excel.dart`).
- Produces:
  - `ImportedRow` class: `rowNumber` (`int`), `rawDate`/`rawItem`/`rawAmount` (`String`), `rawQuantity`/`rawUnitPrice` (`String?`), `draft` (`FinancialEntryDraft?`), `skipReason` (`String?`), `isReady` (`bool` getter, `draft != null`).
  - `List<ImportedRow> parseFinanceImportWorkbook(List<int> bytes, {required FlockId flockId, required PaymentMethod paymentMethod, required CurrencyUnit currencyUnit})` — throws `ArgumentError` (message from `CoreMessages`) only for an unreadable file or zero data rows; a bad individual row comes back skipped, never thrown. Used by Task 7's screen.
  - `CoreMessages.errorFinanceImportInvalidFile`, `.errorFinanceImportEmptyFile`, `.errorFinanceImportBadDate`, `.errorFinanceImportBadAmount`.

- [ ] **Step 1: Add the new `CoreMessages` constants**

In `lib/core/messages.dart`, insert after line 19 (`'تعداد اولیه جوجه‌ها باید بیشتر از صفر باشد';`) and before the notification-channel constants:

```dart
  static const errorFinanceImportInvalidFile = 'فایل اکسل معتبر نیست';
  static const errorFinanceImportEmptyFile = 'فایل انتخاب‌شده هیچ ردیف داده‌ای ندارد';
  static const errorFinanceImportBadDate = 'تاریخ قابل خواندن نیست';
  static const errorFinanceImportBadAmount = 'مبلغ نامعتبر یا صفر است';
```

- [ ] **Step 2: Create the `ImportedRow` model**

Create `lib/features/finance/domain/finance_import_models.dart`:

```dart
import 'finance_models.dart';

/// One row of a parsed shopping-list Excel import, before it's saved.
/// [draft] is non-null exactly when the row parsed cleanly and is ready to
/// import; [skipReason] is non-null exactly when it isn't — the parser
/// ([parseFinanceImportWorkbook]) is what enforces that the two never both
/// hold or both stay null, not this class.
final class ImportedRow {
  const ImportedRow({
    required this.rowNumber,
    required this.rawDate,
    required this.rawItem,
    required this.rawQuantity,
    required this.rawUnitPrice,
    required this.rawAmount,
    required this.draft,
    required this.skipReason,
  });

  /// 1-based row number as it appears in the spreadsheet (the header is row
  /// 1), shown in the preview so a farmer can find a skipped row in Excel.
  final int rowNumber;
  final String rawDate;
  final String rawItem;
  final String? rawQuantity;
  final String? rawUnitPrice;
  final String rawAmount;

  final FinancialEntryDraft? draft;
  final String? skipReason;

  bool get isReady => draft != null;
}
```

- [ ] **Step 3: Write the failing parser tests**

Create `test/features/finance/application/finance_import_parser_test.dart`:

```dart
import 'package:excel/excel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/features/finance/application/finance_import_parser.dart';
import 'package:poultryfarm/features/finance/domain/finance_models.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';

void main() {
  const flockId = FlockId('flock-1');

  test('parses a clean row into a ready ImportedRow with matched category', () {
    final bytes = _workbook([
      ['تاریخ', 'شرح', 'تعداد', 'قیمت واحد', 'مبلغ'],
      ['۱۴۰۴/۱۰/۱۱', 'ذرت', '۱۰۰', '۵۰۰۰', '۵۰۰۰۰۰'],
    ]);

    final rows = parseFinanceImportWorkbook(
      bytes,
      flockId: flockId,
      paymentMethod: PaymentMethod.cash,
      currencyUnit: CurrencyUnit.rial,
    );

    expect(rows, hasLength(1));
    final row = rows.single;
    expect(row.isReady, isTrue);
    expect(row.rowNumber, 2);
    expect(row.draft?.category, 'خوراک دام');
    expect(row.draft?.item, 'ذرت');
    expect(row.draft?.amount.value, 500000);
    expect(row.draft?.entryDate, DateTime.utc(2026, 1, 1));
    expect(row.draft?.paymentMethod, PaymentMethod.cash);
    expect(row.draft?.direction, FinanceDirection.expense);
  });

  test('converts the amount from toman to rial using the given currency unit', () {
    final bytes = _workbook([
      ['تاریخ', 'شرح', 'تعداد', 'قیمت واحد', 'مبلغ'],
      ['۱۴۰۴/۱۰/۱۱', 'ذرت', '۱۰۰', '۵۰۰', '۵۰۰۰۰'],
    ]);

    final rows = parseFinanceImportWorkbook(
      bytes,
      flockId: flockId,
      paymentMethod: PaymentMethod.cash,
      currencyUnit: CurrencyUnit.toman,
    );

    expect(rows.single.draft?.amount.value, 500000);
  });

  test('falls back to ملزومات for an item that matches no known category', () {
    final bytes = _workbook([
      ['تاریخ', 'شرح', 'تعداد', 'قیمت واحد', 'مبلغ'],
      ['۱۴۰۴/۱۰/۱۱', 'چیز عجیب', '۱', '۱۰۰۰', '۱۰۰۰'],
    ]);

    final rows = parseFinanceImportWorkbook(
      bytes,
      flockId: flockId,
      paymentMethod: PaymentMethod.cash,
      currencyUnit: CurrencyUnit.rial,
    );

    expect(rows.single.draft?.category, 'ملزومات');
    expect(rows.single.draft?.item, 'چیز عجیب');
  });

  test('skips a row with an unparseable date, without throwing', () {
    final bytes = _workbook([
      ['تاریخ', 'شرح', 'تعداد', 'قیمت واحد', 'مبلغ'],
      ['تاریخ نامعتبر', 'ذرت', '۱', '۱۰۰۰', '۱۰۰۰'],
    ]);

    final rows = parseFinanceImportWorkbook(
      bytes,
      flockId: flockId,
      paymentMethod: PaymentMethod.cash,
      currencyUnit: CurrencyUnit.rial,
    );

    expect(rows.single.isReady, isFalse);
    expect(rows.single.skipReason, isNotNull);
  });

  test('skips a row with a missing amount', () {
    final bytes = _workbook([
      ['تاریخ', 'شرح', 'تعداد', 'قیمت واحد', 'مبلغ'],
      ['۱۴۰۴/۱۰/۱۱', 'ذرت', '۱', '۱۰۰۰', ''],
    ]);

    final rows = parseFinanceImportWorkbook(
      bytes,
      flockId: flockId,
      paymentMethod: PaymentMethod.cash,
      currencyUnit: CurrencyUnit.rial,
    );

    expect(rows.single.isReady, isFalse);
  });

  test('a mix of ready and skipped rows all come back, none dropped', () {
    final bytes = _workbook([
      ['تاریخ', 'شرح', 'تعداد', 'قیمت واحد', 'مبلغ'],
      ['۱۴۰۴/۱۰/۱۱', 'ذرت', '۱', '۱۰۰۰', '۱۰۰۰'],
      ['بد', 'روغن', '۱', '۲۰۰۰', '۲۰۰۰'],
      ['۱۴۰۴/۱۰/۱۲', 'کنجاله سویا', '۱', '۳۰۰۰', '۳۰۰۰'],
    ]);

    final rows = parseFinanceImportWorkbook(
      bytes,
      flockId: flockId,
      paymentMethod: PaymentMethod.cash,
      currencyUnit: CurrencyUnit.rial,
    );

    expect(rows, hasLength(3));
    expect(rows[0].isReady, isTrue);
    expect(rows[1].isReady, isFalse);
    expect(rows[2].isReady, isTrue);
    expect(rows[2].rowNumber, 4);
  });

  test('throws for a file with no data rows below the header', () {
    final bytes = _workbook([
      ['تاریخ', 'شرح', 'تعداد', 'قیمت واحد', 'مبلغ'],
    ]);

    expect(
      () => parseFinanceImportWorkbook(
        bytes,
        flockId: flockId,
        paymentMethod: PaymentMethod.cash,
        currencyUnit: CurrencyUnit.rial,
      ),
      throwsArgumentError,
    );
  });

  test('throws for bytes that are not a valid .xlsx file', () {
    expect(
      () => parseFinanceImportWorkbook(
        [1, 2, 3, 4],
        flockId: flockId,
        paymentMethod: PaymentMethod.cash,
        currencyUnit: CurrencyUnit.rial,
      ),
      throwsArgumentError,
    );
  });
}

/// Builds `.xlsx` bytes for [rows] using the real `excel` package, so the
/// parser is exercised against an actual workbook rather than a hand-rolled
/// fixture.
List<int> _workbook(List<List<String>> rows) {
  final workbook = Excel.createExcel();
  final sheet = workbook[workbook.getDefaultSheet()!];
  for (final row in rows) {
    sheet.appendRow([for (final cell in row) TextCellValue(cell)]);
  }
  return workbook.encode()!;
}
```

- [ ] **Step 4: Run the tests to verify they fail**

Run:
```bash
powershell.exe -NoProfile -Command '$env:FLUTTER_STORAGE_BASE_URL="https://storage.flutter-io.cn"; $env:PUB_HOSTED_URL="https://pub.flutter-io.cn"; cd "C:\Users\Mobina\Desktop\Projects\Flutter\Poultryfarm"; flutter test test/features/finance/application/finance_import_parser_test.dart'
```
Expected: FAIL — `finance_import_parser.dart` doesn't exist yet.

- [ ] **Step 5: Implement the parser**

Create `lib/features/finance/application/finance_import_parser.dart`:

```dart
import 'package:excel/excel.dart';

import '../../../core/date/jalali_date_service.dart';
import '../../../core/format/persian_numerals.dart';
import '../../../core/messages.dart';
import '../../../core/money/money.dart';
import '../../flocks/domain/flock_models.dart';
import '../domain/finance_category_suggestions.dart';
import '../domain/finance_import_models.dart';
import '../domain/finance_models.dart';

/// Parses a shopping-list `.xlsx` file's bytes into one [ImportedRow] per
/// data row. Fixed column order: date, item, quantity, unit price, amount
/// (columns 0-4 of the first sheet); the first row is always treated as a
/// header and skipped. A row that fails to parse is never dropped silently
/// — it comes back with [ImportedRow.skipReason] set instead. Only a
/// wholly unreadable file (not an `.xlsx`, or no data rows at all) throws
/// an [ArgumentError] (message from [CoreMessages]).
///
/// [paymentMethod] and [currencyUnit] apply to every row: the file isn't
/// expected to carry a payment method per row, and its amount column is
/// read in the farm's display currency the same way the manual entry form
/// reads typed amounts (see [displayToRial]).
List<ImportedRow> parseFinanceImportWorkbook(
  List<int> bytes, {
  required FlockId flockId,
  required PaymentMethod paymentMethod,
  required CurrencyUnit currencyUnit,
}) {
  final Excel workbook;
  try {
    workbook = Excel.decodeBytes(bytes);
  } catch (_) {
    throw ArgumentError(CoreMessages.errorFinanceImportInvalidFile);
  }

  final Map<String, Sheet> tables;
  try {
    tables = workbook.tables;
  } catch (_) {
    throw ArgumentError(CoreMessages.errorFinanceImportInvalidFile);
  }
  if (tables.isEmpty) {
    throw ArgumentError(CoreMessages.errorFinanceImportInvalidFile);
  }

  final allRows = tables.values.first.rows;
  final dataRows =
      allRows.length > 1 ? allRows.sublist(1) : const <List<Data?>>[];
  if (dataRows.isEmpty) {
    throw ArgumentError(CoreMessages.errorFinanceImportEmptyFile);
  }

  return [
    for (var i = 0; i < dataRows.length; i++)
      _parseRow(
        dataRows[i],
        // Row 1 is the header (skipped above), so the first data row is
        // spreadsheet row 2 — what a farmer sees opening the file to find a
        // skipped row.
        rowNumber: i + 2,
        flockId: flockId,
        paymentMethod: paymentMethod,
        currencyUnit: currencyUnit,
      ),
  ];
}

ImportedRow _parseRow(
  List<Data?> row, {
  required int rowNumber,
  required FlockId flockId,
  required PaymentMethod paymentMethod,
  required CurrencyUnit currencyUnit,
}) {
  final rawDate = _cellText(row, 0) ?? '';
  final rawItem = _cellText(row, 1) ?? '';
  final rawQuantity = _cellText(row, 2);
  final rawUnitPrice = _cellText(row, 3);
  final rawAmount = _cellText(row, 4) ?? '';

  final date = parseJalali(rawDate);
  if (date == null) {
    return ImportedRow(
      rowNumber: rowNumber,
      rawDate: rawDate,
      rawItem: rawItem,
      rawQuantity: rawQuantity,
      rawUnitPrice: rawUnitPrice,
      rawAmount: rawAmount,
      draft: null,
      skipReason: CoreMessages.errorFinanceImportBadDate,
    );
  }

  final parsedAmount = tryParsePersianInt(rawAmount);
  if (parsedAmount == null || parsedAmount <= 0) {
    return ImportedRow(
      rowNumber: rowNumber,
      rawDate: rawDate,
      rawItem: rawItem,
      rawQuantity: rawQuantity,
      rawUnitPrice: rawUnitPrice,
      rawAmount: rawAmount,
      draft: null,
      skipReason: CoreMessages.errorFinanceImportBadAmount,
    );
  }

  final trimmedItem = rawItem.trim();
  final category = matchExpenseCategoryForItem(trimmedItem) ?? 'ملزومات';

  return ImportedRow(
    rowNumber: rowNumber,
    rawDate: rawDate,
    rawItem: rawItem,
    rawQuantity: rawQuantity,
    rawUnitPrice: rawUnitPrice,
    rawAmount: rawAmount,
    draft: FinancialEntryDraft(
      flockId: flockId,
      category: category,
      item: trimmedItem.isEmpty ? null : trimmedItem,
      amount: displayToRial(amount: parsedAmount, unit: currencyUnit),
      direction: FinanceDirection.expense,
      entryDate: date,
      paymentMethod: paymentMethod,
    ),
    skipReason: null,
  );
}

/// Every `CellValue` subtype (`TextCellValue`, `IntCellValue`,
/// `DoubleCellValue`) overrides `toString()` to its plain content — verified
/// directly against the published 4.0.6 source, not assumed. Blank/missing
/// cells come back null so callers can tell "absent" from "empty text".
String? _cellText(List<Data?> row, int index) {
  if (index >= row.length) return null;
  final value = row[index]?.value;
  if (value == null) return null;
  final text = value.toString().trim();
  return text.isEmpty ? null : text;
}
```

- [ ] **Step 6: Run the tests to verify they pass**

Run:
```bash
powershell.exe -NoProfile -Command '$env:FLUTTER_STORAGE_BASE_URL="https://storage.flutter-io.cn"; $env:PUB_HOSTED_URL="https://pub.flutter-io.cn"; cd "C:\Users\Mobina\Desktop\Projects\Flutter\Poultryfarm"; flutter test test/features/finance/application/finance_import_parser_test.dart'
```
Expected: PASS, all 8 tests.

- [ ] **Step 7: Commit**

```bash
git add lib/core/messages.dart lib/features/finance/domain/finance_import_models.dart lib/features/finance/application/finance_import_parser.dart test/features/finance/application/finance_import_parser_test.dart
git commit -m "feat: parse shopping-list Excel workbooks into ImportedRows"
```

---

### Task 5: `FinanceRepository.saveAll`

**Files:**
- Modify: `lib/features/finance/data/finance_repository.dart`
- Modify: `test/app/app_shell_test.dart:246-254`
- Modify: `test/app/design/scaling_test.dart:197-` (the `_FakeProfitFinanceRepository` class)
- Modify: `test/features/dashboard/dashboard_screen_test.dart:441-461` and `:463-` (two fake classes)
- Modify: `test/features/finance/application/finance_controller_test.dart:45-72` (the fake — no-op only; Task 6 upgrades it)
- Modify: `test/features/finance/presentation/finance_screen_test.dart:323-438` (the fake)
- Modify: `test/features/reports/application/report_controller_test.dart:489-` (the fake)
- Modify: `test/features/reports/presentation/reports_screen_test.dart:577-` (the fake)
- Test: `test/features/finance/data/finance_repository_test.dart` (append)

**Interfaces:**
- Consumes: `database.transaction(() async { ... })` (Drift; same pattern as `flock_repository.dart:142` and `database_backup_data.dart:147`).
- Produces: `FinanceRepository.saveAll(List<FinancialEntryDraft> drafts)`. Used by Task 6's controller.

- [ ] **Step 1: Write the failing repository test**

Append to `test/features/finance/data/finance_repository_test.dart`, inside `void main() { ... }`, after the last `test(...)` block (before the closing `}`):

```dart
  test('saveAll inserts every draft in one call', () async {
    await repository.saveAll([
      FinancialEntryDraft(
        flockId: flockId,
        category: 'خوراک دام',
        item: 'ذرت',
        amount: const MoneyRial(500000),
        direction: FinanceDirection.expense,
        entryDate: DateTime.utc(2026, 1, 2),
        paymentMethod: PaymentMethod.cash,
      ),
      FinancialEntryDraft(
        flockId: flockId,
        category: 'خوراک دام',
        item: 'روغن',
        amount: const MoneyRial(200000),
        direction: FinanceDirection.expense,
        entryDate: DateTime.utc(2026, 1, 3),
        paymentMethod: PaymentMethod.cash,
      ),
    ]);

    final entries = await repository.watchEntries(flockId).first;
    expect(entries, hasLength(2));
    expect(entries.map((entry) => entry.item), containsAll(['ذرت', 'روغن']));

    final summary = await repository.watchSummary(flockId).first;
    expect(summary.totalExpenses.value, 700000);
  });

  test('saveAll rejects the whole batch if one draft has a negative amount', () async {
    expect(
      () => repository.saveAll([
        FinancialEntryDraft(
          flockId: flockId,
          category: 'خوراک دام',
          amount: const MoneyRial(1000),
          direction: FinanceDirection.expense,
          entryDate: DateTime.utc(2026, 1, 2),
          paymentMethod: PaymentMethod.cash,
        ),
        FinancialEntryDraft(
          flockId: flockId,
          category: 'خوراک دام',
          amount: const MoneyRial(-1),
          direction: FinanceDirection.expense,
          entryDate: DateTime.utc(2026, 1, 2),
          paymentMethod: PaymentMethod.cash,
        ),
      ]),
      throwsArgumentError,
    );

    final entries = await repository.watchEntries(flockId).first;
    expect(entries, isEmpty, reason: 'a rejected batch must save nothing, not just skip the bad row');
  });
```

- [ ] **Step 2: Run the test to verify it fails**

Run:
```bash
powershell.exe -NoProfile -Command '$env:FLUTTER_STORAGE_BASE_URL="https://storage.flutter-io.cn"; $env:PUB_HOSTED_URL="https://pub.flutter-io.cn"; cd "C:\Users\Mobina\Desktop\Projects\Flutter\Poultryfarm"; flutter test test/features/finance/data/finance_repository_test.dart'
```
Expected: FAIL — `saveAll` isn't defined on `FinanceRepository`.

- [ ] **Step 3: Add `saveAll` to the interface**

In `lib/features/finance/data/finance_repository.dart`, insert after `update` (after line 16, before `Stream<FinanceSummary> watchSummary(`):

```dart

  /// Inserts every draft in [drafts] in one transaction — used by the
  /// Excel-import flow so a multi-row import is atomic (all rows land, or
  /// none do) rather than one [save] call per row.
  Future<void> saveAll(List<FinancialEntryDraft> drafts);
```

- [ ] **Step 4: Implement it on `DriftFinanceRepository`**

Insert after the `update` method's closing brace (after line 94, before `@override\n  Stream<FinanceSummary> watchSummary(`):

```dart

  @override
  Future<void> saveAll(List<FinancialEntryDraft> drafts) {
    for (final draft in drafts) {
      if (draft.amount.value < 0) {
        throw ArgumentError(CoreMessages.errorAmountNegative);
      }
      if (draft.category.trim().isEmpty) {
        throw ArgumentError(CoreMessages.errorCategoryRequired);
      }
    }
    return database.transaction(() async {
      for (final draft in drafts) {
        await database.into(database.financialEntries).insert(
              db.FinancialEntriesCompanion.insert(
                id: _uuid.v4(),
                flockId: draft.flockId.value,
                category: draft.category.trim(),
                amountRial: draft.amount.value,
                direction: draft.direction.name,
                entryDate: draft.entryDate.toUtc(),
                paymentMethod: draft.paymentMethod.name,
                dueDate: Value(draft.dueDate?.toUtc()),
                note: Value(
                  [
                    if (draft.item?.trim().isNotEmpty ?? false) draft.item!.trim(),
                    draft.note,
                  ].whereType<String>().join(' | '),
                ),
                createdAt: DateTime.now().toUtc(),
              ),
            );
      }
    });
  }
```

- [ ] **Step 5: Run the repository test to verify it passes**

Run:
```bash
powershell.exe -NoProfile -Command '$env:FLUTTER_STORAGE_BASE_URL="https://storage.flutter-io.cn"; $env:PUB_HOSTED_URL="https://pub.flutter-io.cn"; cd "C:\Users\Mobina\Desktop\Projects\Flutter\Poultryfarm"; flutter test test/features/finance/data/finance_repository_test.dart'
```
Expected: PASS, all tests.

- [ ] **Step 6: Add a no-op `saveAll` override to every other `FinanceRepository` implementer**

The interface change above breaks compilation of every fake `FinanceRepository` in `test/`. Add this override to each of the 7 fakes below, placed immediately after that file's existing `update` override (matching each file's own brace style):

`test/app/app_shell_test.dart` (its `_FinanceRepository` at line 246, single-line style like its neighbours):
```dart
  @override Future<void> saveAll(List<FinancialEntryDraft> drafts) async {}
```

`test/app/design/scaling_test.dart` (its `_FakeProfitFinanceRepository`, multi-line style):
```dart

  @override
  Future<void> saveAll(List<FinancialEntryDraft> drafts) async {}
```

`test/features/dashboard/dashboard_screen_test.dart` — insert after `_FakeFinanceRepository`'s `update` (line 446):
```dart

  @override
  Future<void> saveAll(List<FinancialEntryDraft> drafts) async {}
```
and again after `_FakeProfitFinanceRepository`'s `update` (line 468):
```dart

  @override
  Future<void> saveAll(List<FinancialEntryDraft> drafts) async {}
```

`test/features/finance/application/finance_controller_test.dart` (its `_FakeFinanceRepository` at line 45, multi-line style) — insert after its `update` override:
```dart

  @override
  Future<void> saveAll(List<FinancialEntryDraft> drafts) async {}
```
(Task 6 replaces this body with a tracking one and adds a test for it — this step only needs the file to compile again.)

`test/features/finance/presentation/finance_screen_test.dart` (its `_FakeFinanceRepository` at line 323, multi-line style) — insert after its `update` override:
```dart

  @override
  Future<void> saveAll(List<FinancialEntryDraft> drafts) async {}
```

`test/features/reports/application/report_controller_test.dart` (its `_FakeFinanceRepository` at line 489, multi-line style) — insert after its `update` override:
```dart

  @override
  Future<void> saveAll(List<FinancialEntryDraft> drafts) async {}
```

`test/features/reports/presentation/reports_screen_test.dart` (its `_FinanceRepository` at line 577, multi-line style) — insert after its `update` override:
```dart

  @override
  Future<void> saveAll(List<FinancialEntryDraft> drafts) async {}
```

- [ ] **Step 7: Run the full suite to verify everything compiles and passes**

Run:
```bash
powershell.exe -NoProfile -Command '$env:FLUTTER_STORAGE_BASE_URL="https://storage.flutter-io.cn"; $env:PUB_HOSTED_URL="https://pub.flutter-io.cn"; cd "C:\Users\Mobina\Desktop\Projects\Flutter\Poultryfarm"; flutter test'
```
Expected: PASS, no failures (the previous total plus the 2 new `saveAll` tests from Step 1).

- [ ] **Step 8: Commit**

```bash
git add lib/features/finance/data/finance_repository.dart test/features/finance/data/finance_repository_test.dart test/app/app_shell_test.dart test/app/design/scaling_test.dart test/features/dashboard/dashboard_screen_test.dart test/features/finance/application/finance_controller_test.dart test/features/finance/presentation/finance_screen_test.dart test/features/reports/application/report_controller_test.dart test/features/reports/presentation/reports_screen_test.dart
git commit -m "feat: add FinanceRepository.saveAll for atomic batch inserts"
```

---

### Task 6: `FinanceController.saveAllFinancialEntries`

**Files:**
- Modify: `lib/features/finance/application/finance_controller.dart`
- Modify: `test/features/finance/application/finance_controller_test.dart`

**Interfaces:**
- Consumes: `FinanceRepository.saveAll` (Task 5).
- Produces: `FinanceController.saveAllFinancialEntries(List<FinancialEntryDraft> drafts)`. Used by Task 7's screen.

- [ ] **Step 1: Write the failing controller test**

In `test/features/finance/application/finance_controller_test.dart`, add a new test after the existing `'updates a financial entry through the repository'` test (after line 42, before the closing `}` of `main()`):

```dart

  test('saves a batch of financial entries through the repository', () async {
    final repository = _FakeFinanceRepository();
    final controller = FinanceController(repository);
    final drafts = [
      FinancialEntryDraft(
        flockId: const FlockId('flock-1'),
        category: 'خوراک دام',
        amount: const MoneyRial(1000),
        direction: FinanceDirection.expense,
        entryDate: DateTime.utc(2026, 1, 2),
        paymentMethod: PaymentMethod.cash,
      ),
      FinancialEntryDraft(
        flockId: const FlockId('flock-1'),
        category: 'خوراک دام',
        amount: const MoneyRial(2000),
        direction: FinanceDirection.expense,
        entryDate: DateTime.utc(2026, 1, 3),
        paymentMethod: PaymentMethod.cash,
      ),
    ];

    await controller.saveAllFinancialEntries(drafts);

    expect(repository.savedAll, same(drafts));
  });
```

Then replace the no-op `saveAll` override added in Task 5 (in this same file's `_FakeFinanceRepository`) with a tracking one — replace:
```dart
  @override
  Future<void> saveAll(List<FinancialEntryDraft> drafts) async {}
```
with:
```dart
  List<FinancialEntryDraft>? savedAll;

  @override
  Future<void> saveAll(List<FinancialEntryDraft> drafts) async {
    savedAll = drafts;
  }
```

- [ ] **Step 2: Run the test to verify it fails**

Run:
```bash
powershell.exe -NoProfile -Command '$env:FLUTTER_STORAGE_BASE_URL="https://storage.flutter-io.cn"; $env:PUB_HOSTED_URL="https://pub.flutter-io.cn"; cd "C:\Users\Mobina\Desktop\Projects\Flutter\Poultryfarm"; flutter test test/features/finance/application/finance_controller_test.dart'
```
Expected: FAIL — `saveAllFinancialEntries` isn't defined on `FinanceController`.

- [ ] **Step 3: Implement it**

In `lib/features/finance/application/finance_controller.dart`, add after `updateFinancialEntry` (after line 14, before `Stream<FinanceSummary> watchFinanceSummary(`):

```dart

  Future<void> saveAllFinancialEntries(List<FinancialEntryDraft> drafts) =>
      repository.saveAll(drafts);
```

- [ ] **Step 4: Run the test to verify it passes**

Run:
```bash
powershell.exe -NoProfile -Command '$env:FLUTTER_STORAGE_BASE_URL="https://storage.flutter-io.cn"; $env:PUB_HOSTED_URL="https://pub.flutter-io.cn"; cd "C:\Users\Mobina\Desktop\Projects\Flutter\Poultryfarm"; flutter test test/features/finance/application/finance_controller_test.dart'
```
Expected: PASS, all tests.

- [ ] **Step 5: Commit**

```bash
git add lib/features/finance/application/finance_controller.dart test/features/finance/application/finance_controller_test.dart
git commit -m "feat: add FinanceController.saveAllFinancialEntries"
```

---

### Task 7: `FinanceImportScreen`

**Files:**
- Modify: `lib/app/app_strings.dart:197` (insert after `financeCancelEditAction`)
- Create: `lib/features/finance/presentation/finance_import_screen.dart`
- Test: `test/features/finance/presentation/finance_import_screen_test.dart` (new)

**Interfaces:**
- Consumes: `FinanceController.saveAllFinancialEntries` (Task 6), `parseFinanceImportWorkbook` + `ImportedRow` (Task 4), `PrimaryAction` (`lib/app/design/primary_action.dart`), `AppColors`/`AppSpacing`/`AppTypography` (`lib/app/design/tokens.dart`), `formatMoney`/`CurrencyUnit` (`lib/core/money/money_format.dart`, `lib/core/money/money.dart`), `toPersianDigits` (`lib/core/format/persian_numerals.dart`), `PlatformFile`/`FilePicker`/`FileType` (`package:file_picker/file_picker.dart`, same injectable-override seam as `BackupScreen.pickFile`).
- Produces: `FinanceImportScreen` widget (`controller`, `flockId`, `currencyUnit` required; `pickFile` optional test seam). Used by Task 8's entry point on `FinanceScreen`.

- [ ] **Step 1: Add the new `AppStrings` constants**

In `lib/app/app_strings.dart`, insert after line 197 (`static const financeCancelEditAction = 'لغو ویرایش';`) and before the blank line + `// Onboarding` comment:

```dart
  static const financeImportAction = 'درون‌ریزی از اکسل';
  static const financeImportScreenTitle = 'درون‌ریزی از اکسل';
  static const financeImportPaymentMethodHint = 'برای همهٔ ردیف‌های این فایل استفاده می‌شود.';
  static const financeImportPickFileAction = 'انتخاب فایل اکسل';
  static const financeImportSummaryReadySuffix = ' ردیف آماده';
  static const financeImportSummarySeparator = '، ';
  static const financeImportSummarySkippedSuffix = ' ردیف رد شد';
  static const financeImportRowLabelPrefix = 'ردیف ';
  static const financeImportConfirmAction = 'تأیید و ثبت';
  static const financeImportCancelPreviewAction = 'انتخاب فایل دیگر';
  static const financeImportSuccessSnackbar = 'درون‌ریزی انجام شد';
  static const financeImportGenericError = 'خطا در خواندن فایل';
```

- [ ] **Step 2: Write the failing widget tests**

Create `test/features/finance/presentation/finance_import_screen_test.dart`:

```dart
import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app_strings.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/features/finance/application/finance_controller.dart';
import 'package:poultryfarm/features/finance/data/finance_repository.dart';
import 'package:poultryfarm/features/finance/domain/finance_models.dart';
import 'package:poultryfarm/features/finance/presentation/finance_import_screen.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';

void main() {
  testWidgets('parses a picked file and previews ready and skipped rows', (tester) async {
    final repository = _FakeFinanceRepository();
    final bytes = _workbook([
      ['تاریخ', 'شرح', 'تعداد', 'قیمت واحد', 'مبلغ'],
      ['۱۴۰۴/۱۰/۱۱', 'ذرت', '۱۰۰', '۵۰۰۰', '۵۰۰۰۰۰'],
      ['تاریخ بد', 'روغن', '۱', '۲۰۰۰', '۲۰۰۰'],
    ]);
    await tester.pumpWidget(_app(repository, bytes: bytes));

    await tester.tap(find.text(AppStrings.financeImportPickFileAction));
    await tester.pump();

    expect(find.textContaining('ذرت'), findsOneWidget);
    expect(find.textContaining('روغن'), findsOneWidget);
    expect(find.text(AppStrings.financeImportConfirmAction), findsOneWidget);
  });

  testWidgets('confirming the preview saves only the ready rows', (tester) async {
    final repository = _FakeFinanceRepository();
    final bytes = _workbook([
      ['تاریخ', 'شرح', 'تعداد', 'قیمت واحد', 'مبلغ'],
      ['۱۴۰۴/۱۰/۱۱', 'ذرت', '۱۰۰', '۵۰۰۰', '۵۰۰۰۰۰'],
      ['تاریخ بد', 'روغن', '۱', '۲۰۰۰', '۲۰۰۰'],
    ]);
    await tester.pumpWidget(_app(repository, bytes: bytes));

    await tester.tap(find.text(AppStrings.financeImportPickFileAction));
    await tester.pump();
    await tester.tap(find.text(AppStrings.financeImportConfirmAction));
    await tester.pump();

    expect(repository.savedAllDrafts, hasLength(1));
    expect(repository.savedAllDrafts!.single.item, 'ذرت');
  });

  testWidgets('cancelling the file picker leaves the pick-file view in place', (tester) async {
    final repository = _FakeFinanceRepository();
    await tester.pumpWidget(_app(repository, bytes: null));

    await tester.tap(find.text(AppStrings.financeImportPickFileAction));
    await tester.pump();

    expect(find.text(AppStrings.financeImportPickFileAction), findsOneWidget);
    expect(repository.savedAllDrafts, isNull);
  });

  testWidgets('an invalid file shows an error instead of a preview', (tester) async {
    final repository = _FakeFinanceRepository();
    await tester.pumpWidget(_app(repository, bytes: [1, 2, 3, 4]));

    await tester.tap(find.text(AppStrings.financeImportPickFileAction));
    await tester.pump();

    expect(find.text(AppStrings.financeImportPickFileAction), findsOneWidget);
    expect(find.text(AppStrings.financeImportConfirmAction), findsNothing);
  });
}

List<int> _workbook(List<List<String>> rows) {
  final workbook = Excel.createExcel();
  final sheet = workbook[workbook.getDefaultSheet()!];
  for (final row in rows) {
    sheet.appendRow([for (final cell in row) TextCellValue(cell)]);
  }
  return workbook.encode()!;
}

Widget _app(FinanceRepository repository, {required List<int>? bytes}) {
  return MaterialApp(
    home: Directionality(
      textDirection: TextDirection.rtl,
      child: FinanceImportScreen(
        controller: FinanceController(repository),
        flockId: const FlockId('flock-1'),
        currencyUnit: CurrencyUnit.rial,
        pickFile: ({required FileType type, List<String>? allowedExtensions}) async {
          if (bytes == null) return null;
          return _FakePlatformFile(name: 'list.xlsx', bytes: Uint8List.fromList(bytes));
        },
      ),
    ),
  );
}

/// Same rationale as `backup_screen_test.dart`'s own `_FakePlatformFile`:
/// `PlatformFile` has no usable constructor in the installed version, and
/// `FinanceImportScreen` only ever calls `readAsBytes()` on the picked file.
final class _FakePlatformFile extends PlatformFile {
  _FakePlatformFile({required this.name, required this.bytes});

  final Uint8List bytes;

  @override
  final String name;

  @override
  get uri => throw UnimplementedError('unused by FinanceImportScreen');

  @override
  get xFile => throw UnimplementedError('unused by FinanceImportScreen');

  @override
  length() async => bytes.length;

  @override
  lengthSync() => bytes.length;

  @override
  readAsBytes() async => bytes;

  @override
  readAsByteStream() => Stream.value(bytes);
}

final class _FakeFinanceRepository implements FinanceRepository {
  List<FinancialEntryDraft>? savedAllDrafts;

  @override
  Future<void> save(FinancialEntryDraft draft) async {}

  @override
  Future<void> update(String id, FinancialEntryDraft draft) async {}

  @override
  Future<void> saveAll(List<FinancialEntryDraft> drafts) async {
    savedAllDrafts = drafts;
  }

  @override
  Stream<FinanceSummary> watchSummary(FlockId flockId, {DateTime? start, DateTime? end}) =>
      Stream.value(const FinanceSummary(totalExpenses: MoneyRial(0), totalIncome: MoneyRial(0)));

  @override
  Stream<List<FinancialEntry>> watchEntries(FlockId flockId) => Stream.value(const []);

  @override
  Future<void> delete(String id) async {}
}
```

- [ ] **Step 3: Run the tests to verify they fail**

Run:
```bash
powershell.exe -NoProfile -Command '$env:FLUTTER_STORAGE_BASE_URL="https://storage.flutter-io.cn"; $env:PUB_HOSTED_URL="https://pub.flutter-io.cn"; cd "C:\Users\Mobina\Desktop\Projects\Flutter\Poultryfarm"; flutter test test/features/finance/presentation/finance_import_screen_test.dart'
```
Expected: FAIL — `finance_import_screen.dart` doesn't exist yet.

- [ ] **Step 4: Implement the screen**

Create `lib/features/finance/presentation/finance_import_screen.dart`:

```dart
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../../app/app_strings.dart';
import '../../../app/design/primary_action.dart';
import '../../../app/design/tokens.dart';
import '../../../core/format/persian_numerals.dart';
import '../../../core/money/money.dart';
import '../../../core/money/money_format.dart';
import '../../flocks/domain/flock_models.dart';
import '../application/finance_controller.dart';
import '../application/finance_import_parser.dart';
import '../domain/finance_import_models.dart';
import '../domain/finance_models.dart';

/// Imports a shopping-list `.xlsx` file into finance expense entries for
/// [flockId]. Two phases in one screen: pick a payment method and a file
/// (producing a parsed [ImportedRow] preview), then confirm to save only
/// the rows that parsed cleanly — mirrors `BackupScreen`'s single-screen,
/// multi-phase restore flow.
final class FinanceImportScreen extends StatefulWidget {
  const FinanceImportScreen({
    required this.controller,
    required this.flockId,
    required this.currencyUnit,
    this.pickFile,
    super.key,
  });

  final FinanceController controller;
  final FlockId flockId;
  final CurrencyUnit currencyUnit;

  /// Overrides `FilePicker.pickFile` — production code never passes this
  /// (defaults to the real plugin call); tests inject a fake to avoid
  /// `MissingPluginException` under `flutter_test` (same seam as
  /// `BackupScreen.pickFile`).
  final Future<PlatformFile?> Function({
    required FileType type,
    List<String>? allowedExtensions,
  })? pickFile;

  @override
  State<FinanceImportScreen> createState() => _FinanceImportScreenState();
}

final class _FinanceImportScreenState extends State<FinanceImportScreen> {
  PaymentMethod _paymentMethod = PaymentMethod.cash;
  List<ImportedRow>? _rows;
  String? _error;
  bool _busy = false;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text(AppStrings.financeImportScreenTitle)),
        body: ListView(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          children: _rows == null ? _pickFileView() : _previewView(_rows!),
        ),
      );

  List<Widget> _pickFileView() => [
        Text(
          AppStrings.financePaymentMethodLabel,
          style: AppTypography.label.copyWith(color: AppColors.inkMuted),
        ),
        const SizedBox(height: AppSpacing.sm),
        _paymentMethodSelector(),
        const SizedBox(height: AppSpacing.xs),
        Text(
          AppStrings.financeImportPaymentMethodHint,
          style: AppTypography.label.copyWith(color: AppColors.inkMuted),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.md),
            child: Text(
              _error!,
              style: AppTypography.body.copyWith(color: AppColors.rust),
            ),
          ),
        const SizedBox(height: AppSpacing.lg),
        PrimaryAction(
          label: AppStrings.financeImportPickFileAction,
          icon: Icons.upload_file,
          onPressed: _busy ? null : _handlePickFile,
          busy: _busy,
        ),
      ];

  Widget _paymentMethodSelector() {
    return SegmentedButton<PaymentMethod>(
      showSelectedIcon: false,
      multiSelectionEnabled: false,
      style: SegmentedButton.styleFrom(
        minimumSize: const Size.fromHeight(AppSpacing.targetSecondary),
        textStyle: AppTypography.label,
      ),
      segments: const [
        ButtonSegment(
          value: PaymentMethod.cash,
          label: Text(AppStrings.financePaymentMethodCash),
        ),
        ButtonSegment(
          value: PaymentMethod.check,
          label: Text(AppStrings.financePaymentMethodCheck),
        ),
        ButtonSegment(
          value: PaymentMethod.credit,
          label: Text(AppStrings.financePaymentMethodCredit),
        ),
      ],
      selected: {_paymentMethod},
      onSelectionChanged: (selection) =>
          setState(() => _paymentMethod = selection.first),
    );
  }

  Future<void> _handlePickFile() async {
    setState(() {
      _error = null;
      _busy = true;
    });
    try {
      final file = await (widget.pickFile ?? FilePicker.pickFile)(
        type: FileType.custom,
        allowedExtensions: const ['xlsx'],
      );
      if (file == null) return; // Cancelled: no error.
      final bytes = await file.readAsBytes();
      final rows = parseFinanceImportWorkbook(
        bytes,
        flockId: widget.flockId,
        paymentMethod: _paymentMethod,
        currencyUnit: widget.currencyUnit,
      );
      if (mounted) setState(() => _rows = rows);
    } on ArgumentError catch (error) {
      if (mounted) setState(() => _error = error.message?.toString());
    } catch (_) {
      if (mounted) setState(() => _error = AppStrings.financeImportGenericError);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  List<Widget> _previewView(List<ImportedRow> rows) {
    final readyCount = rows.where((row) => row.isReady).length;
    final skippedCount = rows.length - readyCount;
    return [
      Text(
        '${toPersianDigits('$readyCount')}${AppStrings.financeImportSummaryReadySuffix}'
        '${AppStrings.financeImportSummarySeparator}'
        '${toPersianDigits('$skippedCount')}${AppStrings.financeImportSummarySkippedSuffix}',
        style: AppTypography.body.copyWith(color: AppColors.ink),
      ),
      const SizedBox(height: AppSpacing.md),
      for (final row in rows) _previewRow(row),
      if (_error != null)
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.md),
          child: Text(
            _error!,
            style: AppTypography.body.copyWith(color: AppColors.rust),
          ),
        ),
      const SizedBox(height: AppSpacing.lg),
      PrimaryAction(
        label: AppStrings.financeImportConfirmAction,
        icon: Icons.check,
        onPressed: (_busy || readyCount == 0) ? null : () => _confirmImport(rows),
        busy: _busy,
      ),
      Padding(
        padding: const EdgeInsets.only(top: AppSpacing.sm),
        child: TextButton(
          onPressed: _busy ? null : () => setState(() => _rows = null),
          child: const Text(AppStrings.financeImportCancelPreviewAction),
        ),
      ),
    ];
  }

  Widget _previewRow(ImportedRow row) {
    final rowLabel =
        '${AppStrings.financeImportRowLabelPrefix}${toPersianDigits('${row.rowNumber}')}';
    final draft = row.draft;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            rowLabel,
            style: AppTypography.label.copyWith(color: AppColors.inkMuted),
          ),
          if (draft != null)
            Text(
              '${row.rawDate} — ${draft.category}'
              '${draft.item != null ? ' / ${draft.item}' : ''}'
              ' — ${formatMoney(draft.amount, widget.currencyUnit)}',
              style: AppTypography.body.copyWith(color: AppColors.ink),
            )
          else
            Text(
              '${row.rawDate.isEmpty ? row.rawItem : row.rawDate} — ${row.skipReason}',
              style: AppTypography.body.copyWith(color: AppColors.rust),
            ),
        ],
      ),
    );
  }

  Future<void> _confirmImport(List<ImportedRow> rows) async {
    setState(() {
      _error = null;
      _busy = true;
    });
    final drafts = [for (final row in rows) if (row.draft != null) row.draft!];
    try {
      await widget.controller.saveAllFinancialEntries(drafts);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text(AppStrings.financeImportSuccessSnackbar)),
        );
        Navigator.of(context).pop();
      }
    } on ArgumentError catch (error) {
      if (mounted) setState(() => _error = error.message?.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}
```

- [ ] **Step 5: Run the tests to verify they pass**

Run:
```bash
powershell.exe -NoProfile -Command '$env:FLUTTER_STORAGE_BASE_URL="https://storage.flutter-io.cn"; $env:PUB_HOSTED_URL="https://pub.flutter-io.cn"; cd "C:\Users\Mobina\Desktop\Projects\Flutter\Poultryfarm"; flutter test test/features/finance/presentation/finance_import_screen_test.dart'
```
Expected: PASS, all 4 tests.

- [ ] **Step 6: Commit**

```bash
git add lib/app/app_strings.dart lib/features/finance/presentation/finance_import_screen.dart test/features/finance/presentation/finance_import_screen_test.dart
git commit -m "feat: add FinanceImportScreen"
```

---

### Task 8: Wire the entry point into `FinanceScreen`

**Files:**
- Modify: `lib/features/finance/presentation/finance_screen.dart`
- Modify: `test/features/finance/presentation/finance_screen_test.dart`

**Interfaces:**
- Consumes: `FinanceImportScreen` (Task 7).

- [ ] **Step 1: Write the failing widget test**

In `test/features/finance/presentation/finance_screen_test.dart`, add a new test after the last `testWidgets(...)` block (before the closing `}` of `main()`, i.e. after line 292):

```dart

  testWidgets('the import action opens FinanceImportScreen', (tester) async {
    final repository = _FakeFinanceRepository();
    await tester.pumpWidget(_app(repository, CurrencyUnit.toman));

    await tester.tap(find.byIcon(Icons.upload_file));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.financeImportScreenTitle), findsOneWidget);
  });
```

- [ ] **Step 2: Run the test to verify it fails**

Run:
```bash
powershell.exe -NoProfile -Command '$env:FLUTTER_STORAGE_BASE_URL="https://storage.flutter-io.cn"; $env:PUB_HOSTED_URL="https://pub.flutter-io.cn"; cd "C:\Users\Mobina\Desktop\Projects\Flutter\Poultryfarm"; flutter test test/features/finance/presentation/finance_screen_test.dart'
```
Expected: FAIL — no `Icons.upload_file` button exists on `FinanceScreen` yet.

- [ ] **Step 3: Add the entry point**

In `lib/features/finance/presentation/finance_screen.dart`, add an import after the existing `import '../domain/finance_models.dart';` (line 17):

```dart
import 'finance_import_screen.dart';
```

Change the `build` method's `appBar` (lines 67-68) from:
```dart
        appBar: AppBar(title: const Text(AppStrings.financeTitle)),
```
to:
```dart
        appBar: AppBar(
          title: const Text(AppStrings.financeTitle),
          actions: [
            IconButton(
              icon: const Icon(Icons.upload_file),
              tooltip: AppStrings.financeImportAction,
              onPressed: _openImport,
            ),
          ],
        ),
```

Add a new method after `_pickEntryDate` (after line 186, before `_categoryField`):

```dart

  Future<void> _openImport() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => FinanceImportScreen(
          controller: widget.controller,
          flockId: widget.flockId,
          currencyUnit: widget.currencyUnit,
        ),
      ),
    );
  }
```

- [ ] **Step 4: Run the test to verify it passes**

Run:
```bash
powershell.exe -NoProfile -Command '$env:FLUTTER_STORAGE_BASE_URL="https://storage.flutter-io.cn"; $env:PUB_HOSTED_URL="https://pub.flutter-io.cn"; cd "C:\Users\Mobina\Desktop\Projects\Flutter\Poultryfarm"; flutter test test/features/finance/presentation/finance_screen_test.dart'
```
Expected: PASS, all tests.

- [ ] **Step 5: Commit**

```bash
git add lib/features/finance/presentation/finance_screen.dart test/features/finance/presentation/finance_screen_test.dart
git commit -m "feat: add an Excel-import entry point to the Finance screen"
```

---

### Task 9: Full verification

**Files:** none (verification only)

- [ ] **Step 1: Run the analyzer**

Run:
```bash
powershell.exe -NoProfile -Command '$env:FLUTTER_STORAGE_BASE_URL="https://storage.flutter-io.cn"; $env:PUB_HOSTED_URL="https://pub.flutter-io.cn"; cd "C:\Users\Mobina\Desktop\Projects\Flutter\Poultryfarm"; flutter analyze'
```
Expected: `No issues found!`

- [ ] **Step 2: Run the AppStrings-literal grep guard**

Run:
```bash
powershell.exe -NoProfile -Command 'cd "C:\Users\Mobina\Desktop\Projects\Flutter\Poultryfarm"; Select-String -Path lib/features/*/presentation/*.dart -Pattern "''[^'']*[\u0600-\u06FF][^'']*''"'
```
Expected: no matches (every new Persian string in `finance_import_screen.dart`/`finance_screen.dart` is an `AppStrings` constant).

- [ ] **Step 3: Run the full test suite**

Run:
```bash
powershell.exe -NoProfile -Command '$env:FLUTTER_STORAGE_BASE_URL="https://storage.flutter-io.cn"; $env:PUB_HOSTED_URL="https://pub.flutter-io.cn"; cd "C:\Users\Mobina\Desktop\Projects\Flutter\Poultryfarm"; flutter test'
```
Expected: PASS, no failures.

- [ ] **Step 4: Manual device check (not covered by `flutter test`)**

On a physical device (per `docs/release-checklist.md`'s device-only-concerns convention): open Finance → tap the import icon → pick a real `.xlsx` shopping list → confirm the preview shows sensible ready/skipped rows → confirm → verify the new entries appear in the Finance ledger and the dashboard's expense total updates.
