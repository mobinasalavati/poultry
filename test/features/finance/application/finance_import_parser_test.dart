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
      ['تاریخ', 'مورد خرید / شرح', 'مبلغ'],
      ['۱۴۰۴/۱۰/۱۱', 'ذرت', '۵۰۰۰۰۰'],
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
      ['تاریخ', 'مورد خرید / شرح', 'مبلغ'],
      ['۱۴۰۴/۱۰/۱۱', 'ذرت', '۵۰۰۰۰'],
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
      ['تاریخ', 'مورد خرید / شرح', 'مبلغ'],
      ['۱۴۰۴/۱۰/۱۱', 'چیز عجیب', '۱۰۰۰'],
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
      ['تاریخ', 'مورد خرید / شرح', 'مبلغ'],
      ['تاریخ نامعتبر', 'ذرت', '۱۰۰۰'],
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
      ['تاریخ', 'مورد خرید / شرح', 'مبلغ'],
      ['۱۴۰۴/۱۰/۱۱', 'ذرت', ''],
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
      ['تاریخ', 'مورد خرید / شرح', 'مبلغ'],
      ['۱۴۰۴/۱۰/۱۱', 'ذرت', '۱۰۰۰'],
      ['بد', 'روغن', '۲۰۰۰'],
      ['۱۴۰۴/۱۰/۱۲', 'کنجاله سویا', '۳۰۰۰'],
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
      ['تاریخ', 'مورد خرید / شرح', 'مبلغ'],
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

  test('throws when a required column header is missing', () {
    final bytes = _workbook([
      ['تاریخ', 'مبلغ'], // no item column
      ['۱۴۰۴/۱۰/۱۱', '۱۰۰۰'],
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

  test(
    'matches columns by header regardless of order, ignoring extra columns',
    () {
      final bytes = _workbook([
        ['ردیف', 'تاریخ', 'مورد خرید / شرح', 'واحد', 'مبلغ', 'منبع'],
        ['۱', '۱۴۰۴/۱۰/۱۱', 'ذرت', 'ریال', '۵۰۰۰۰۰', '۱۳۰۷'],
      ]);

      final rows = parseFinanceImportWorkbook(
        bytes,
        flockId: flockId,
        paymentMethod: PaymentMethod.cash,
        currencyUnit: CurrencyUnit.toman,
      );

      expect(rows.single.isReady, isTrue);
      expect(rows.single.draft?.item, 'ذرت');
      expect(rows.single.draft?.amount.value, 500000);
    },
  );

  test(
    'reads each row\'s own واحد column instead of the given currency unit '
    'when the file has one',
    () {
      final bytes = _workbook([
        ['تاریخ', 'مورد خرید / شرح', 'واحد', 'مبلغ'],
        ['۱۴۰۴/۱۰/۱۱', 'ذرت', 'ریال', '۵۰۰۰۰۰'],
        ['۱۴۰۴/۱۰/۱۲', 'روغن', 'تومان', '۵۰۰۰۰'],
      ]);

      final rows = parseFinanceImportWorkbook(
        bytes,
        flockId: flockId,
        paymentMethod: PaymentMethod.cash,
        // Deliberately mismatched from both rows' actual واحد, to prove the
        // per-row column wins over this fallback.
        currencyUnit: CurrencyUnit.rial,
      );

      expect(rows[0].draft?.amount.value, 500000);
      expect(rows[1].draft?.amount.value, 500000);
    },
  );

  test('skips a row with an unrecognized واحد value', () {
    final bytes = _workbook([
      ['تاریخ', 'مورد خرید / شرح', 'واحد', 'مبلغ'],
      ['۱۴۰۴/۱۰/۱۱', 'ذرت', 'دلار', '۵۰۰۰۰۰'],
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

  test('carries یادداشت into the draft note when the column is present', () {
    final bytes = _workbook([
      ['تاریخ', 'مورد خرید / شرح', 'مبلغ', 'یادداشت'],
      ['۱۴۰۴/۱۰/۱۱', 'ذرت', '۵۰۰۰۰۰', 'شرح داخل پرانتز ناخواناست'],
    ]);

    final rows = parseFinanceImportWorkbook(
      bytes,
      flockId: flockId,
      paymentMethod: PaymentMethod.cash,
      currencyUnit: CurrencyUnit.rial,
    );

    expect(rows.single.draft?.note, 'شرح داخل پرانتز ناخواناست');
  });

  test('leaves the draft note null when there is no یادداشت column', () {
    final bytes = _workbook([
      ['تاریخ', 'مورد خرید / شرح', 'مبلغ'],
      ['۱۴۰۴/۱۰/۱۱', 'ذرت', '۵۰۰۰۰۰'],
    ]);

    final rows = parseFinanceImportWorkbook(
      bytes,
      flockId: flockId,
      paymentMethod: PaymentMethod.cash,
      currencyUnit: CurrencyUnit.rial,
    );

    expect(rows.single.draft?.note, isNull);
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
