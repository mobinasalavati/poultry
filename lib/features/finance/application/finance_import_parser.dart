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
