import 'package:excel/excel.dart';

import '../../../core/date/jalali_date_service.dart';
import '../../../core/date/day_key.dart';
import '../../../core/format/persian_numerals.dart';
import '../../../core/messages.dart';
import '../../../core/money/money.dart';
import '../../flocks/domain/flock_models.dart';
import '../domain/finance_category_suggestions.dart';
import '../domain/finance_import_models.dart';
import '../domain/finance_models.dart';

const _headerDate = 'تاریخ';
const _headerItem = 'مورد خرید / شرح';
const _headerAmount = 'مبلغ';
const _headerUnit = 'واحد';
const _headerNote = 'یادداشت';

const _unitLabels = {'ریال': CurrencyUnit.rial, 'تومان': CurrencyUnit.toman};

/// Parses a shopping-list `.xlsx` file's bytes into one [ImportedRow] per
/// data row. Columns are matched by their header text in the first row (in
/// any order, extra columns ignored) rather than by fixed position, so a
/// farmer's existing running shopping-list file — which may carry extra
/// columns such as a row number or a source/vendor note — imports as-is.
/// [_headerDate], [_headerItem], and [_headerAmount] must all be present or
/// the whole file is rejected; [_headerUnit] and [_headerNote] are optional.
/// A row that fails to parse is never dropped silently — it comes back with
/// [ImportedRow.skipReason] set instead. Only a wholly unreadable file (not
/// an `.xlsx`, missing a required column, or no data rows at all) throws an
/// [ArgumentError] (message from [CoreMessages]).
///
/// [paymentMethod] applies to every row. [currencyUnit] is the fallback used
/// to read the amount column when the file has no [_headerUnit] column; when
/// it does, each row's own واحد cell (ریال/تومان) decides that row's
/// currency instead, since a farmer's running file may mix both over time.
///
/// With [settleAll] every row becomes a deal paid in full in cash on its own
/// date (no counterparty); a row dated after [today] (default: now) cannot
/// have been paid yet, so it is skipped with its reason rather than imported.
/// Without it the rows stay unreviewed, as before.
List<ImportedRow> parseFinanceImportWorkbook(
  List<int> bytes, {
  required FlockId flockId,
  required PaymentMethod paymentMethod,
  required CurrencyUnit currencyUnit,
  bool settleAll = false,
  DateTime? today,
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
  if (allRows.isEmpty) {
    throw ArgumentError(CoreMessages.errorFinanceImportEmptyFile);
  }

  final columns = _resolveColumns(allRows.first);

  final dataRows = allRows.length > 1
      ? allRows.sublist(1)
      : const <List<Data?>>[];
  if (dataRows.isEmpty) {
    throw ArgumentError(CoreMessages.errorFinanceImportEmptyFile);
  }

  final todayKey = utcDayKey(today ?? DateTime.now());
  return [
    for (var i = 0; i < dataRows.length; i++)
      _parseRow(
        dataRows[i],
        columns: columns,
        // Row 1 is the header (skipped above), so the first data row is
        // spreadsheet row 2 — what a farmer sees opening the file to find a
        // skipped row.
        rowNumber: i + 2,
        flockId: flockId,
        paymentMethod: paymentMethod,
        defaultCurrencyUnit: currencyUnit,
        settleAll: settleAll,
        today: todayKey,
      ),
  ];
}

final class _ImportColumns {
  const _ImportColumns({
    required this.date,
    required this.item,
    required this.amount,
    required this.unit,
    required this.note,
  });

  final int date;
  final int item;
  final int amount;
  final int? unit;
  final int? note;
}

_ImportColumns _resolveColumns(List<Data?> headerRow) {
  final byHeader = <String, int>{};
  for (var i = 0; i < headerRow.length; i++) {
    final text = _cellText(headerRow, i);
    if (text != null) byHeader.putIfAbsent(text, () => i);
  }

  final dateIndex = byHeader[_headerDate];
  final itemIndex = byHeader[_headerItem];
  final amountIndex = byHeader[_headerAmount];
  if (dateIndex == null || itemIndex == null || amountIndex == null) {
    throw ArgumentError(CoreMessages.errorFinanceImportInvalidFile);
  }

  return _ImportColumns(
    date: dateIndex,
    item: itemIndex,
    amount: amountIndex,
    unit: byHeader[_headerUnit],
    note: byHeader[_headerNote],
  );
}

ImportedRow _parseRow(
  List<Data?> row, {
  required _ImportColumns columns,
  required int rowNumber,
  required FlockId flockId,
  required PaymentMethod paymentMethod,
  required CurrencyUnit defaultCurrencyUnit,
  required bool settleAll,
  required DateTime today,
}) {
  final rawDate = _cellText(row, columns.date) ?? '';
  final rawItem = _cellText(row, columns.item) ?? '';
  final rawAmount = _cellText(row, columns.amount) ?? '';
  final rawNote = columns.note != null ? _cellText(row, columns.note!) : null;

  final date = parseJalali(rawDate);
  if (date == null) {
    return ImportedRow(
      rowNumber: rowNumber,
      rawDate: rawDate,
      rawItem: rawItem,
      rawAmount: rawAmount,
      draft: null,
      skipReason: CoreMessages.errorFinanceImportBadDate,
    );
  }

  final CurrencyUnit rowCurrencyUnit;
  if (columns.unit != null) {
    final parsedUnit = _unitLabels[_cellText(row, columns.unit!)?.trim()];
    if (parsedUnit == null) {
      return ImportedRow(
        rowNumber: rowNumber,
        rawDate: rawDate,
        rawItem: rawItem,
        rawAmount: rawAmount,
        draft: null,
        skipReason: CoreMessages.errorFinanceImportBadUnit,
      );
    }
    rowCurrencyUnit = parsedUnit;
  } else {
    rowCurrencyUnit = defaultCurrencyUnit;
  }

  final parsedAmount = tryParsePersianInt(rawAmount);
  if (parsedAmount == null || parsedAmount <= 0) {
    return ImportedRow(
      rowNumber: rowNumber,
      rawDate: rawDate,
      rawItem: rawItem,
      rawAmount: rawAmount,
      draft: null,
      skipReason: CoreMessages.errorFinanceImportBadAmount,
    );
  }

  if (settleAll && date.isAfter(today)) {
    return ImportedRow(
      rowNumber: rowNumber,
      rawDate: rawDate,
      rawItem: rawItem,
      rawAmount: rawAmount,
      draft: null,
      skipReason: CoreMessages.errorSettlementInFuture,
    );
  }

  final amount = displayToRial(amount: parsedAmount, unit: rowCurrencyUnit);
  final trimmedItem = rawItem.trim();
  final category = matchExpenseCategoryForItem(trimmedItem) ?? 'ملزومات';

  return ImportedRow(
    rowNumber: rowNumber,
    rawDate: rawDate,
    rawItem: rawItem,
    rawAmount: rawAmount,
    draft: FinancialEntryDraft(
      flockId: flockId,
      category: category,
      item: trimmedItem.isEmpty ? null : trimmedItem,
      amount: amount,
      direction: FinanceDirection.expense,
      entryDate: date,
      paymentMethod: paymentMethod,
      settlement: settleAll ? DealSettlement(paid: amount) : null,
      note: (rawNote == null || rawNote.isEmpty) ? null : rawNote,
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
