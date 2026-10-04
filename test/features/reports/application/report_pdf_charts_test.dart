import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:poultryfarm/app/design/tokens.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/features/daily_logs/domain/daily_log_models.dart';
import 'package:poultryfarm/features/finance/domain/finance_models.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';
import 'package:poultryfarm/features/reports/application/report_pdf_charts.dart';
import 'package:poultryfarm/features/reports/domain/report_models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const flockId = FlockId('flock-1');
  final flock = Flock(
    id: flockId,
    name: 'گله نمونه',
    initialBirds: 1000,
    arrivalDate: DateTime.utc(2026, 1, 1),
    status: FlockStatus.active,
  );
  final monthRange = ReportRange(
    start: DateTime.utc(2026, 1, 1),
    end: DateTime.utc(2026, 2, 1),
  );

  FinancialEntry entry(
    String id,
    String category,
    int rial,
    FinanceDirection direction,
    DateTime date,
  ) => FinancialEntry(
    id: id,
    flockId: flockId,
    category: category,
    amount: MoneyRial(rial),
    direction: direction,
    entryDate: date,
    paymentMethod: PaymentMethod.cash,
  );

  DailyLog log(DateTime date, int mortality) => DailyLog(
    flockId: flockId,
    date: date,
    mortalityCount: mortality,
    feedKg: 10,
    waterLiters: 20,
  );

  ReportState state({
    ReportPeriod period = ReportPeriod.monthly,
    ReportRange? range,
    List<FinancialEntry> entries = const [],
    List<DailyLog> logs = const [],
  }) => ReportState(
    period: period,
    range: range ?? monthRange,
    flock: flock,
    financeEntries: entries,
    dailyLogs: logs,
  );

  /// Lays [block] out on a real PDF page and serialises it — building the
  /// document is what actually runs the chart layout/paint code.
  Future<Uint8List> render(pw.Widget block) async {
    final doc = pw.Document();
    doc.addPage(pw.Page(build: (context) => block));
    return doc.save();
  }

  Future<({pw.Font regular, pw.Font bold})> fonts() async => (
    regular: pw.Font.ttf(
      await rootBundle.load('assets/fonts/Vazirmatn-Regular.ttf'),
    ),
    bold: pw.Font.ttf(
      await rootBundle.load('assets/fonts/Vazirmatn-Bold.ttf'),
    ),
  );

  void expectValidPdf(Uint8List bytes) {
    expect(bytes, isNotEmpty);
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
  }

  test('pdfColorOf converts a Flutter Color to the same 8-bit channels', () {
    final pdfColor = pdfColorOf(AppColors.chartSeries1); // 0xFFB2532D
    expect(pdfColor.red, closeTo(0xB2 / 255, 1e-9));
    expect(pdfColor.green, closeTo(0x53 / 255, 1e-9));
    expect(pdfColor.blue, closeTo(0x2D / 255, 1e-9));
    expect(pdfColor.alpha, 1.0);
  });

  group('buildFinanceTrendPdfBlock', () {
    test('renders a grouped bar chart for income and expense data', () async {
      final f = await fonts();
      final report = state(
        entries: [
          entry('a', 'خوراک', 500000, FinanceDirection.expense,
              DateTime.utc(2026, 1, 3)),
          entry('b', 'فروش', 900000, FinanceDirection.income,
              DateTime.utc(2026, 1, 20)),
        ],
      );
      expectValidPdf(
        await render(
          buildFinanceTrendPdfBlock(
            report: report,
            currencyUnit: CurrencyUnit.toman,
            regularFont: f.regular,
            boldFont: f.bold,
          ),
        ),
      );
    });

    test('renders a single-bucket (daily) chart without throwing', () async {
      final f = await fonts();
      final report = state(
        period: ReportPeriod.daily,
        range: ReportRange(
          start: DateTime.utc(2026, 1, 3),
          end: DateTime.utc(2026, 1, 4),
        ),
        entries: [
          entry('a', 'خوراک', 500000, FinanceDirection.expense,
              DateTime.utc(2026, 1, 3, 8)),
        ],
      );
      expectValidPdf(
        await render(
          buildFinanceTrendPdfBlock(
            report: report,
            currencyUnit: CurrencyUnit.rial,
            regularFont: f.regular,
            boldFont: f.bold,
          ),
        ),
      );
    });

    test('renders the empty-state block when no bucket has money', () async {
      final f = await fonts();
      expectValidPdf(
        await render(
          buildFinanceTrendPdfBlock(
            report: state(),
            currencyUnit: CurrencyUnit.toman,
            regularFont: f.regular,
            boldFont: f.bold,
          ),
        ),
      );
    });
  });

  group('buildMortalityTrendPdfBlock', () {
    test('renders a line chart for mortality data', () async {
      final f = await fonts();
      final report = state(
        logs: [log(DateTime.utc(2026, 1, 3), 4), log(DateTime.utc(2026, 1, 15), 9)],
      );
      expectValidPdf(
        await render(
          buildMortalityTrendPdfBlock(
            report: report,
            regularFont: f.regular,
            boldFont: f.bold,
          ),
        ),
      );
    });

    test('renders a single-bucket (daily) chart without throwing', () async {
      final f = await fonts();
      final report = state(
        period: ReportPeriod.daily,
        range: ReportRange(
          start: DateTime.utc(2026, 1, 3),
          end: DateTime.utc(2026, 1, 4),
        ),
        logs: [log(DateTime.utc(2026, 1, 3, 8), 2)],
      );
      expectValidPdf(
        await render(
          buildMortalityTrendPdfBlock(
            report: report,
            regularFont: f.regular,
            boldFont: f.bold,
          ),
        ),
      );
    });

    test('renders the mortality empty-state block when all counts are zero', () async {
      final f = await fonts();
      final report = state(logs: [log(DateTime.utc(2026, 1, 3), 0)]);
      expectValidPdf(
        await render(
          buildMortalityTrendPdfBlock(
            report: report,
            regularFont: f.regular,
            boldFont: f.bold,
          ),
        ),
      );
    });
  });

  group('buildExpenseCategoryPdfBlock', () {
    test('renders a pie and legend for a few categories', () async {
      final f = await fonts();
      final report = state(
        entries: [
          entry('a', 'خوراک', 500000, FinanceDirection.expense,
              DateTime.utc(2026, 1, 3)),
          entry('b', 'دارو', 200000, FinanceDirection.expense,
              DateTime.utc(2026, 1, 4)),
        ],
      );
      expectValidPdf(
        await render(
          buildExpenseCategoryPdfBlock(
            report: report,
            currencyUnit: CurrencyUnit.toman,
            regularFont: f.regular,
            boldFont: f.bold,
          ),
        ),
      );
    });

    test('folds categories past the palette size into the other slice', () async {
      final f = await fonts();
      final report = state(
        entries: [
          for (var i = 0; i < 9; i++)
            entry('e$i', 'دسته $i', (9 - i) * 100000, FinanceDirection.expense,
                DateTime.utc(2026, 1, 3)),
        ],
      );
      expectValidPdf(
        await render(
          buildExpenseCategoryPdfBlock(
            report: report,
            currencyUnit: CurrencyUnit.rial,
            regularFont: f.regular,
            boldFont: f.bold,
          ),
        ),
      );
    });

    test('a single category fills the whole pie', () async {
      final f = await fonts();
      final report = state(
        entries: [
          entry('a', 'خوراک', 500000, FinanceDirection.expense,
              DateTime.utc(2026, 1, 3)),
        ],
      );
      expectValidPdf(
        await render(
          buildExpenseCategoryPdfBlock(
            report: report,
            currencyUnit: CurrencyUnit.toman,
            regularFont: f.regular,
            boldFont: f.bold,
          ),
        ),
      );
    });

    test('skips the pie (no NaN layout) when every category amount is zero', () async {
      final f = await fonts();
      final report = state(
        entries: [
          entry('a', 'خوراک', 0, FinanceDirection.expense,
              DateTime.utc(2026, 1, 3)),
        ],
      );
      expectValidPdf(
        await render(
          buildExpenseCategoryPdfBlock(
            report: report,
            currencyUnit: CurrencyUnit.toman,
            regularFont: f.regular,
            boldFont: f.bold,
          ),
        ),
      );
    });

    test('renders the empty-state block when there are no expenses', () async {
      final f = await fonts();
      final report = state(
        entries: [
          entry('a', 'فروش', 900000, FinanceDirection.income,
              DateTime.utc(2026, 1, 3)),
        ],
      );
      expectValidPdf(
        await render(
          buildExpenseCategoryPdfBlock(
            report: report,
            currencyUnit: CurrencyUnit.toman,
            regularFont: f.regular,
            boldFont: f.bold,
          ),
        ),
      );
    });
  });
}
