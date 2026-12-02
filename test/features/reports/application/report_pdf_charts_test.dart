import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:poultryfarm/app/design/tokens.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/core/money/money_format.dart';
import 'package:poultryfarm/features/daily_logs/domain/daily_log_models.dart';
import 'package:poultryfarm/features/finance/domain/finance_models.dart';
import 'package:poultryfarm/features/farms/domain/farm_models.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';
import 'package:poultryfarm/features/reports/application/report_chart_labels.dart';
import 'package:poultryfarm/features/reports/application/report_pdf_charts.dart';
import 'package:poultryfarm/features/reports/domain/report_chart_data.dart';
import 'package:poultryfarm/features/reports/domain/report_chart_layout.dart';
import 'package:poultryfarm/features/reports/domain/report_models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const flockId = FlockId('flock-1');
  final flock = Flock(
    farmId: const FarmId('farm-1'),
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

  // Five years of month buckets (2021-01 .. 2025-12) for a custom range.
  final sixtyMonthRange = ReportRange(
    start: DateTime.utc(2021, 1, 1),
    end: DateTime.utc(2026, 1, 1),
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

  /// Lays [block] out the way `buildReportPdf` does — inside an RTL
  /// `MultiPage`, wrapped in `pw.Inseparable` like the service's
  /// `_unbreakable` — and serialises it; building the document is what
  /// actually runs the chart layout/paint code. (A bare Column would be
  /// allowed to span pages, hiding a block that is too tall to keep together.)
  Future<Uint8List> render(pw.Widget block) async {
    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        textDirection: pw.TextDirection.rtl,
        build: (context) => [pw.Inseparable(child: block)],
      ),
    );
    return doc.save();
  }

  /// Number of pages in [bytes]. Page dictionaries are not compressed, so
  /// `/Type /Page` (but not the `/Type /Pages` tree node) is countable.
  int pageCount(Uint8List bytes) => RegExp(
    r'/Type\s*/Page\b(?!s)',
  ).allMatches(String.fromCharCodes(bytes)).length;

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
    // Every chart block is one Inseparable unit, so it must fit one page.
    expect(pageCount(bytes), 1);
  }

  test('pageCount counts pages, not the page tree node', () async {
    final two = pw.Document()
      ..addPage(pw.Page(build: (context) => pw.Text('a')))
      ..addPage(pw.Page(build: (context) => pw.Text('b')));
    final one = pw.Document()
      ..addPage(pw.Page(build: (context) => pw.Text('a')));
    expect(pageCount(await two.save()), 2);
    expect(pageCount(await one.save()), 1);
  });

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

    test('renders with a tiny maximum (1 rial) in rial and toman units', () async {
      final f = await fonts();
      final report = state(
        entries: [
          entry('a', 'خوراک', 1, FinanceDirection.income,
              DateTime.utc(2026, 1, 3)),
        ],
      );
      for (final unit in CurrencyUnit.values) {
        expectValidPdf(
          await render(
            buildFinanceTrendPdfBlock(
              report: report,
              currencyUnit: unit,
              regularFont: f.regular,
              boldFont: f.bold,
            ),
          ),
        );
      }
    });

    test('renders 60 month buckets (custom range) without throwing', () async {
      final f = await fonts();
      final report = state(
        period: ReportPeriod.custom,
        range: sixtyMonthRange,
        entries: [
          for (var i = 0; i < 60; i++)
            entry('i$i', 'خوراک', 1000000 * (i + 1), FinanceDirection.income,
                DateTime.utc(2021 + i ~/ 12, 1 + i % 12, 5)),
          for (var i = 0; i < 60; i++)
            entry('x$i', 'دارو', 700000 * (i + 1), FinanceDirection.expense,
                DateTime.utc(2021 + i ~/ 12, 1 + i % 12, 9)),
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

    test('renders billion-toman amounts without throwing', () async {
      final f = await fonts();
      final report = state(
        entries: [
          entry('a', 'فروش', 100000000000, FinanceDirection.income,
              DateTime.utc(2026, 1, 3)),
          entry('b', 'دان', 80000000000, FinanceDirection.expense,
              DateTime.utc(2026, 1, 4)),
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

    test('a chart with data renders larger than the empty state', () async {
      final f = await fonts();
      Future<Uint8List> bytesFor(ReportState report) => render(
        buildFinanceTrendPdfBlock(
          report: report,
          currencyUnit: CurrencyUnit.toman,
          regularFont: f.regular,
          boldFont: f.bold,
        ),
      );
      final withData = await bytesFor(
        state(
          entries: [
            entry('a', 'فروش', 900000, FinanceDirection.income,
                DateTime.utc(2026, 1, 3)),
          ],
        ),
      );
      final empty = await bytesFor(state());
      expect(withData.length, greaterThan(empty.length));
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

    test('renders max counts 1, 2, 3, 7, 9 (each Y-axis shape) without throwing',
        () async {
      final f = await fonts();
      for (final max in [1, 2, 3, 7, 9]) {
        final report = state(logs: [log(DateTime.utc(2026, 1, 3), max)]);
        expectValidPdf(
          await render(
            buildMortalityTrendPdfBlock(
              report: report,
              regularFont: f.regular,
              boldFont: f.bold,
            ),
          ),
        );
      }
    });

    test('renders 60 month buckets (custom range) without throwing', () async {
      final f = await fonts();
      final report = state(
        period: ReportPeriod.custom,
        range: sixtyMonthRange,
        logs: [
          for (var i = 0; i < 60; i++)
            log(DateTime.utc(2021 + i ~/ 12, 1 + i % 12, 5), (i % 13) + 1),
        ],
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

    test('a chart with data renders larger than the empty state', () async {
      final f = await fonts();
      Future<Uint8List> bytesFor(ReportState report) => render(
        buildMortalityTrendPdfBlock(
          report: report,
          regularFont: f.regular,
          boldFont: f.bold,
        ),
      );
      final withData = await bytesFor(
        state(logs: [log(DateTime.utc(2026, 1, 3), 4)]),
      );
      final empty = await bytesFor(state());
      expect(withData.length, greaterThan(empty.length));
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

    test('renders 7+ categories with a 150-character name and billion-toman '
        'amounts, including a category named سایر', () async {
      final f = await fonts();
      final longName = List.filled(30, 'خوراک').join(' ').substring(0, 150);
      expect(longName.length, 150);
      final report = state(
        entries: [
          entry('long', longName, 90000000000, FinanceDirection.expense,
              DateTime.utc(2026, 1, 3)),
          entry('other', 'سایر', 80000000000, FinanceDirection.expense,
              DateTime.utc(2026, 1, 4)),
          for (var i = 0; i < 6; i++)
            entry('e$i', 'دسته بلند شماره $i', (6 - i) * 10000000000,
                FinanceDirection.expense, DateTime.utc(2026, 1, 5)),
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

    test('a 150-character name with no spaces still fits one page', () async {
      final f = await fonts();
      final report = state(
        entries: [
          entry('long', 'ا' * 150, 90000000000, FinanceDirection.expense,
              DateTime.utc(2026, 1, 3)),
          entry('b', 'دارو', 20000000000, FinanceDirection.expense,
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

    test('a pie with data renders larger than the pie-less (all-zero) block', () async {
      final f = await fonts();
      Future<Uint8List> bytesFor(ReportState report) => render(
        buildExpenseCategoryPdfBlock(
          report: report,
          currencyUnit: CurrencyUnit.toman,
          regularFont: f.regular,
          boldFont: f.bold,
        ),
      );
      final withData = await bytesFor(
        state(
          entries: [
            entry('a', 'خوراک', 500000, FinanceDirection.expense,
                DateTime.utc(2026, 1, 3)),
            entry('b', 'دارو', 300000, FinanceDirection.expense,
                DateTime.utc(2026, 1, 4)),
            entry('c', 'برق', 200000, FinanceDirection.expense,
                DateTime.utc(2026, 1, 5)),
          ],
        ),
      );
      // Same title/description, but no pie or legend (every amount is zero).
      final empty = await bytesFor(
        state(
          entries: [
            entry('a', 'خوراک', 0, FinanceDirection.expense,
                DateTime.utc(2026, 1, 3)),
          ],
        ),
      );
      expect(withData.length, greaterThan(empty.length));
    });
  });

  group('chart axes', () {
    final style = pw.TextStyle();

    List<DateTime> monthStarts(int count) => [
      for (var i = 0; i < count; i++)
        DateTime.utc(2021 + i ~/ 12, 1 + i % 12, 1),
    ];

    test('a single bucket is padded to -1, 0, 1 with empty padding labels', () {
      final axis = pdfBucketAxis(
        unit: ChartBucketUnit.day,
        starts: [DateTime.utc(2026, 1, 3)],
        axisStyle: style,
      );
      expect(axis.values, [-1, 0, 1]);
      expect(axis.format(-1), '');
      expect(axis.format(0), isNotEmpty);
      expect(axis.format(1), '');
    });

    test('twelve month buckets are all labelled', () {
      final starts = monthStarts(12);
      final axis = pdfBucketAxis(
        unit: ChartBucketUnit.month,
        starts: starts,
        axisStyle: style,
      );
      expect(axis.values, [for (var i = 0; i < 12; i++) i]);
      expect([for (final v in axis.values) axis.format(v)], [
        for (var i = 0; i < 12; i++)
          chartBucketAxisLabel(ChartBucketUnit.month, starts, i, maxLabels: 12),
      ]);
      expect(
        axis.values.where((v) => axis.format(v).isNotEmpty),
        hasLength(12),
      );
    });

    test('sixty month buckets are thinned to every fifth label', () {
      final starts = monthStarts(60);
      final axis = pdfBucketAxis(
        unit: ChartBucketUnit.month,
        starts: starts,
        axisStyle: style,
      );
      expect(axis.values, hasLength(60));
      final labelled = [
        for (final v in axis.values)
          if (axis.format(v).isNotEmpty) v.toInt(),
      ];
      expect(labelled, [for (var i = 0; i < 60; i += 5) i]);
      expect(labelled.length, lessThanOrEqualTo(12));
      for (final index in labelled) {
        expect(
          axis.format(index),
          chartBucketAxisLabel(
            ChartBucketUnit.month,
            starts,
            index,
            maxLabels: 12,
          ),
        );
      }
    });

    test('finance Y ticks equal financeYTicks and print their own labels', () {
      for (final unit in CurrencyUnit.values) {
        for (final max in [1, 2, 9, 10, 55, 1000000, 100000000000]) {
          String label(int rial) => formatMoney(MoneyRial(rial), unit);
          final axis = pdfFinanceYAxis(
            maxRial: max,
            currencyUnit: unit,
            axisStyle: style,
          );
          expect(axis.values, financeYTicks(maxRial: max, format: label));
          expect(
            [for (final v in axis.values) axis.format(v)],
            [for (final v in axis.values) label(v.toInt())],
          );
        }
      }
      // 1 rial in toman: the midpoint would print like 0, so only the
      // endpoints remain.
      final tiny = pdfFinanceYAxis(
        maxRial: 1,
        currencyUnit: CurrencyUnit.toman,
        axisStyle: style,
      );
      expect(tiny.values, [0, 1]);
    });

    test('mortality Y ticks equal mortalityYAxis(...).ticks', () {
      for (final max in [1, 2, 3, 7, 9, 13, 100]) {
        final axis = pdfMortalityYAxis(maxCount: max, axisStyle: style);
        expect(axis.values, mortalityYAxis(max).ticks);
        expect(axis.format(axis.values.first), isNotEmpty);
      }
    });
  });
}
