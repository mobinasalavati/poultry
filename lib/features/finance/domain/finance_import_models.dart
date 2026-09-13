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
