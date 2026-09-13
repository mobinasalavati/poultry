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
