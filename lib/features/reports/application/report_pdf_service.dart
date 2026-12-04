import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/widgets.dart' as pw;

import '../../../app/app_strings.dart';
import '../../../core/date/jalali_date_service.dart';
import '../../../core/format/persian_numerals.dart';
import '../../../core/money/money.dart';
import '../../../core/money/money_format.dart';
import '../../flocks/domain/flock_calculations.dart';
import '../../flocks/domain/flock_models.dart';
import '../domain/report_chart_data.dart';
import '../domain/report_models.dart';
import 'report_pdf_charts.dart';
import 'report_pdf_font.dart';
import 'report_pdf_text.dart';

/// The cycle-wide pair the cost-per-unit lines need: the flock's closeout
/// (absent while it is still active) and its whole-cycle expenses. The same
/// shape `ReportsScreen` computes for its own performance section — see
/// `ReportsScreen._cycleCostInputs`, which now returns this type.
final class CycleCostInputs {
  const CycleCostInputs({
    required this.closeout,
    required this.totalExpensesRial,
  });

  final FlockCloseout? closeout;
  final int totalExpensesRial;
}

/// Builds a PDF mirroring [ReportsScreen]'s on-screen sections for [report],
/// as text, the three report charts (native vector graphics, see
/// report_pdf_charts.dart) and one full category table. Assumes
/// `report.financeSummary` and `report.range` are non-null, which holds
/// whenever the report has a flock or is the all-farms report (see
/// `ReportController.watchReport`); the Reports screen disables its export
/// action otherwise. The all-farms report has no flock, so its per-cycle
/// sections are replaced by a note and [cycleCostInputs] may be null.
Future<Uint8List> buildReportPdf({
  required ReportState report,
  required CurrencyUnit currencyUnit,
  CycleCostInputs? cycleCostInputs,
  DateTime? generatedAt,
}) async {
  final regularData = await rootBundle.load(
    'assets/fonts/Vazirmatn-Regular.ttf',
  );
  final boldData = await rootBundle.load('assets/fonts/Vazirmatn-Bold.ttf');
  final regularFont = loadPdfFont(regularData);
  final boldFont = loadPdfFont(boldData);
  final titleStyle = pw.TextStyle(font: boldFont, fontSize: 18);
  final sectionStyle = pw.TextStyle(font: boldFont, fontSize: 14);

  // The all-farms report has no flock: its per-cycle sections (flock
  // performance, FCR, cost per kg/bird) are replaced by one note.
  final flock = report.flock;
  final closeout = cycleCostInputs?.closeout;
  final costPerKgRial = closeout == null || cycleCostInputs == null
      ? null
      : costPerKg(
          totalExpensesRial: cycleCostInputs.totalExpensesRial,
          soldKg: closeout.soldKg,
        );
  final costPerBirdRial = closeout == null || cycleCostInputs == null
      ? null
      : costPerBird(
          totalExpensesRial: cycleCostInputs.totalExpensesRial,
          soldBirds: closeout.soldBirds,
        );
  final headerLines = reportPdfHeaderLines(
    report,
    generatedAt: generatedAt ?? DateTime.now(),
  );
  final categories = buildExpenseByCategory(report.financeEntries);
  final karnamehLine = reportPdfKarnamehLine(report);
  final cashFlow = reportPdfCashFlowSection(report, currencyUnit);
  final balances = reportPdfBalancesSection(report, currencyUnit);
  final eventRows = reportPdfEventRows(report, currencyUnit);

  final document = pw.Document(
    theme: pw.ThemeData.withFont(base: regularFont, bold: boldFont),
  );

  document.addPage(
    pw.MultiPage(
      textDirection: pw.TextDirection.rtl,
      // The events table can legitimately run past the default 20 pages.
      maxPages: 500,
      build: (context) => [
        pw.Text(headerLines.first, style: titleStyle),
        for (final line in headerLines.skip(1)) pw.Text(line),
        if (karnamehLine != null) pw.Text(karnamehLine),
        pw.SizedBox(height: 16),

        pw.Text(
          AppStrings.reportsFlockPerformanceSectionTitle,
          style: sectionStyle,
        ),
        pw.SizedBox(height: 4),
        if (flock != null) ...[
          pw.Text(
            '${AppStrings.reportsInitialBirdsLabelPrefix}${toPersianDigits(groupThousands('${flock.initialBirds}'))}',
          ),
          pw.Text(
            '${AppStrings.reportsLiveBirdsLabelPrefix}${toPersianDigits(groupThousands('${report.liveBirds ?? flock.initialBirds - report.totalMortality}'))}',
          ),
        ],
        pw.Text(
          '${AppStrings.reportsMortalityInPeriodLabelPrefix}${toPersianDigits(groupThousands('${report.totalMortality}'))}',
        ),
        pw.SizedBox(height: 8),
        _unbreakable(
          buildMortalityTrendPdfBlock(
            report: report,
            regularFont: regularFont,
            boldFont: boldFont,
          ),
        ),
        pw.SizedBox(height: 16),

        if (report.isAllFarms)
          pw.Text(AppStrings.reportsAllFarmsCycleNote)
        else ...[
          pw.Text(
            AppStrings.reportsPerformanceSectionTitle,
            style: sectionStyle,
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            '${AppStrings.reportsFcrLabelPrefix}${_formatFcr(report.metrics?.fcr)}',
          ),
          pw.Text(
            '${AppStrings.reportsCostPerKgLabelPrefix}${_formatCost(costPerKgRial, currencyUnit)}',
          ),
          pw.Text(
            '${AppStrings.reportsCostPerBirdLabelPrefix}${_formatCost(costPerBirdRial, currencyUnit)}',
          ),
        ],
        pw.SizedBox(height: 16),

        pw.Text(AppStrings.reportsDailySectionTitle, style: sectionStyle),
        pw.SizedBox(height: 4),
        if (report.dailyRecordCount == 0)
          pw.Text(AppStrings.reportsNoDailyRecordsMessage)
        else ...[
          pw.Text(reportPdfRecordedDaysLine(report)),
          pw.Text(
            '${AppStrings.reportsFeedConsumedLabelPrefix}${toPersianDigits(groupThousands(report.totalFeedKg.toStringAsFixed(1)))}${AppStrings.reportsFeedConsumedUnitSuffix}',
          ),
          pw.Text(
            '${AppStrings.reportsWaterConsumedLabelPrefix}${toPersianDigits(groupThousands(report.totalWaterLiters.toStringAsFixed(1)))}${AppStrings.reportsWaterConsumedUnitSuffix}',
          ),
        ],
        pw.SizedBox(height: 16),

        pw.Text(AppStrings.reportsFinanceSectionTitle, style: sectionStyle),
        pw.SizedBox(height: 4),
        pw.Text(reportPdfRecordsTitle(), style: sectionStyle),
        pw.Text(reportPdfRecordsSubtitle()),
        pw.Text(
          '${AppStrings.reportsIncomeLabelPrefix}${formatMoney(report.financeSummary!.totalIncome, currencyUnit)}',
        ),
        pw.Text(
          '${AppStrings.reportsExpensesLabelPrefix}${formatMoney(report.financeSummary!.totalExpenses, currencyUnit)}',
        ),
        pw.Text(
          '${AppStrings.profitOrLossLabelPrefix(report.financeSummary!.profit.value < 0)}${formatMoney(report.financeSummary!.profit, currencyUnit)}',
        ),
        pw.SizedBox(height: 16),
        _unbreakable(
          buildFinanceTrendPdfBlock(
            report: report,
            currencyUnit: currencyUnit,
            regularFont: regularFont,
            boldFont: boldFont,
          ),
        ),
        pw.SizedBox(height: 16),
        _unbreakable(
          buildExpenseCategoryPdfBlock(
            report: report,
            currencyUnit: currencyUnit,
            regularFont: regularFont,
            boldFont: boldFont,
          ),
        ),
        // The pie's legend lists at most the palette size; the table is the
        // full, uncapped breakdown (the PDF counterpart of the screen's bar
        // list). With no categories the block above already shows the empty
        // message, so no table.
        if (categories.isNotEmpty) ...[
          pw.SizedBox(height: 8),
          pw.TableHelper.fromTextArray(
            context: context,
            headers: [
              AppStrings.reportsCategoryTableCategoryHeader,
              AppStrings.reportsCategoryTableAmountHeader,
            ],
            data: [
              for (final category in categories)
                [
                  category.category,
                  formatMoney(MoneyRial(category.amountRial), currencyUnit),
                ],
            ],
            headerDirection: pw.TextDirection.rtl,
            tableDirection: pw.TextDirection.rtl,
            columnWidths: {
              0: const pw.FlexColumnWidth(),
              1: const pw.IntrinsicColumnWidth(),
            },
          ),
        ],
        for (final section in [?cashFlow, ?balances]) ...[
          pw.SizedBox(height: 16),
          pw.Text(section.title, style: sectionStyle),
          pw.SizedBox(height: 4),
          for (final line in section.lines) pw.Text(line),
        ],
        if (report.karnameh != null) ...[
          pw.SizedBox(height: 16),
          pw.Text(AppStrings.reportsEventsSheetTitle, style: sectionStyle),
          pw.SizedBox(height: 4),
          if (eventRows.isNotEmpty)
            // Not _unbreakable: a long list must be free to span pages.
            pw.TableHelper.fromTextArray(
              context: context,
              headers: reportPdfEventHeaders(report),
              data: eventRows,
              headerDirection: pw.TextDirection.rtl,
              tableDirection: pw.TextDirection.rtl,
              headerCount: 1,
              columnWidths: {
                // Visual left-to-right order, see report_pdf_text.dart. Flex
                // only: pdf's IntrinsicColumnWidth re-lays-out every row on
                // every page, which makes a long events table take ~rows x
                // pages time.
                if (report.isAllFarms) ...{
                  0: const pw.FlexColumnWidth(1),
                  1: const pw.FlexColumnWidth(2),
                  2: const pw.FlexColumnWidth(1.4),
                  3: const pw.FlexColumnWidth(1),
                } else ...{
                  0: const pw.FlexColumnWidth(2),
                  1: const pw.FlexColumnWidth(1.4),
                  2: const pw.FlexColumnWidth(1),
                },
              },
            )
          else
            pw.Text(reportPdfEventsNoneMessage(report)!),
        ],
      ],
    ),
  );

  return document.save();
}

/// The Jalali range text printed under the PDF header's title for [range].
///
/// [ReportRange.end] is EXCLUSIVE everywhere it's constructed (see
/// `ReportRange.contains` and every branch of `ReportRange.forPeriod` in
/// `report_models.dart`), so printing it directly would overstate the
/// covered period by one day — a one-day report would read "today until
/// tomorrow". Stepping back one day before formatting matches the period
/// actually covered, the same off-by-one `ReportController` already
/// compensates for on its own finance query (see its
/// `.subtract(const Duration(milliseconds: 1))` comment).
String reportPeriodRangeText(ReportRange range) =>
    formatJalaliRange(range.start, range.end.subtract(const Duration(days: 1)));

/// The lines printed at the top of the PDF: the farm (or all farms), the flock
/// when the report is about one, the period, its date range and when the PDF
/// was made. Pure, so tests can check the text — PDF bytes are compressed and
/// subset-fonted, so Persian text cannot be read back from them.
List<String> reportPdfHeaderLines(
  ReportState report, {
  required DateTime generatedAt,
}) {
  final farm = report.isAllFarms ? AppStrings.reportsAllFarms : report.farmName;
  final local = generatedAt.toLocal();
  String two(int value) => value.toString().padLeft(2, '0');
  return [
    ?farm,
    ?report.flock?.name,
    _periodLabel(report.period),
    if (report.range case final range?) reportPeriodRangeText(range),
    '${AppStrings.reportsPdfGeneratedPrefix}${formatJalali(generatedAt)} '
        '${toPersianDigits('${two(local.hour)}:${two(local.minute)}')}',
  ];
}

/// Keeps a chart block (title, chart, caption) whole: a bare Column would be
/// split across pages by [pw.MultiPage], stranding the title from its chart.
/// [pw.Inseparable] (canSpan false) moves a block that doesn't fit the rest of
/// the page to the next one instead. The block must fit on a single page or
/// MultiPage throws; chart heights and the legend size are bounded, so they do.
pw.Widget _unbreakable(pw.Widget block) => pw.Inseparable(child: block);

String _periodLabel(ReportPeriod period) => switch (period) {
  ReportPeriod.daily => AppStrings.reportsPeriodDaily,
  ReportPeriod.weekly => AppStrings.reportsPeriodWeekly,
  ReportPeriod.monthly => AppStrings.reportsPeriodMonthly,
  ReportPeriod.yearly => AppStrings.reportsPeriodYearly,
  ReportPeriod.custom => AppStrings.reportsPeriodCustom,
};

/// One decimal place, Persian digits — or [AppStrings.insufficientData] when
/// the flock's weight-gain data is absent. Same logic as
/// `ReportsScreen._formatFcr`, duplicated here because it's a private method
/// on that widget's State and Dart can't share a leading-underscore symbol
/// across files.
String _formatFcr(double? fcr) {
  if (fcr == null) return AppStrings.insufficientData;
  return toPersianDigits(fcr.toStringAsFixed(1));
}

/// A rial-per-unit cost through the same [formatMoney] machinery as every
/// other money figure here — or [AppStrings.insufficientData] when the input
/// is null. Same logic as `ReportsScreen._formatCost`, duplicated for the
/// same reason as [_formatFcr] above.
String _formatCost(double? costRial, CurrencyUnit unit) {
  if (costRial == null) return AppStrings.insufficientData;
  return formatMoney(MoneyRial(costRial.round()), unit);
}
