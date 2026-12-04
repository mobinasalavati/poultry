import '../../../app/app_strings.dart';
import '../../../core/date/jalali_date_service.dart';
import '../../../core/format/persian_numerals.dart';
import '../../../core/money/money.dart';
import '../../../core/money/money_format.dart';
import '../domain/report_models.dart';
import 'report_karnameh_text.dart';

/// A titled block of plain text lines for the PDF.
final class PdfTextSection {
  const PdfTextSection({required this.title, required this.lines});

  final String title;
  final List<String> lines;
}

/// The `pdf` package has no GPOS mark placement, so a kasra (U+0650) would be
/// drawn misplaced; the PDF drops it while the screen keeps it.
String _pdfSafe(String text) => text.replaceAll('ِ', '');

String? reportPdfKarnamehLine(ReportState report) {
  final karnameh = report.karnameh;
  if (karnameh == null) return null;
  final segments = karnamehSummarySegments(
    karnameh.summary,
    isAllFarms: report.isAllFarms,
  );
  return _pdfSafe(
    karnamehSummaryPrefix(isDaily: report.period == ReportPeriod.daily) +
        segments.map((s) => s.text).join(AppStrings.reportsKarnamehSeparator),
  );
}

String reportPdfRecordedDaysLine(ReportState report) {
  final prefix = report.isAllFarms
      ? AppStrings.reportsRecordedFlockDaysLabelPrefix
      : AppStrings.reportsRecordedDaysLabelPrefix;
  return _pdfSafe(
    '$prefix${toPersianDigits(groupThousands('${report.dailyRecordCount}'))}',
  );
}

String _amountLine(String prefix, MoneyRial amount, CurrencyUnit unit) =>
    _pdfSafe('$prefix${formatMoney(amount, unit)}');

PdfTextSection? reportPdfCashFlowSection(
  ReportState report,
  CurrencyUnit unit,
) {
  final f = report.financials;
  if (f == null) return null;
  final net = f.netFlowRial;
  final netPrefix = net > 0
      ? AppStrings.reportsNetReceivedLabelPrefix
      : net < 0
      ? AppStrings.reportsNetPaidLabelPrefix
      : AppStrings.reportsNetZeroLabelPrefix;
  return PdfTextSection(
    title: _pdfSafe(AppStrings.reportsCashFlowSectionTitle),
    lines: [
      _pdfSafe(AppStrings.reportsCashFlowSubtitle),
      _amountLine(AppStrings.reportsReceivedLabelPrefix, f.receipts, unit),
      _amountLine(AppStrings.reportsPaidLabelPrefix, f.payments, unit),
      _amountLine(netPrefix, MoneyRial(net.abs()), unit),
    ],
  );
}

PdfTextSection? reportPdfBalancesSection(
  ReportState report,
  CurrencyUnit unit,
) {
  final f = report.financials;
  if (f == null) return null;
  final asOf = DateTime(f.asOf.year, f.asOf.month, f.asOf.day);
  final nothingOpen =
      f.receivable.remaining.value == 0 && f.payable.remaining.value == 0;
  final lines = <String>[
    _pdfSafe(
      report.isAllFarms
          ? AppStrings.reportsBalancesSubtitle
          : AppStrings.reportsBalancesCycleSubtitle,
    ),
  ];
  if (nothingOpen) {
    lines.add(_pdfSafe(AppStrings.reportsNoBalanceMessage));
  } else {
    if (f.receivable.remaining.value > 0) {
      lines.add(
        _amountLine(
          AppStrings.reportsReceivableLabelPrefix,
          f.receivable.remaining,
          unit,
        ),
      );
      if (f.receivable.overdueCount > 0) {
        lines.add(
          _amountLine(
            AppStrings.reportsOverdueLabelPrefix(f.receivable.overdueCount),
            f.receivable.overdueAmount,
            unit,
          ),
        );
      }
    }
    if (f.payable.remaining.value > 0) {
      lines.add(
        _amountLine(
          AppStrings.reportsPayableLabelPrefix,
          f.payable.remaining,
          unit,
        ),
      );
      if (f.payable.overdueCount > 0) {
        lines.add(
          _amountLine(
            AppStrings.reportsOverdueLabelPrefix(f.payable.overdueCount),
            f.payable.overdueAmount,
            unit,
          ),
        );
      }
    }
  }
  if (f.unreviewedIncomeCount > 0 || f.unreviewedExpenseCount > 0) {
    lines
      ..add(_pdfSafe(AppStrings.reportsUnreviewedTitle))
      ..add(_pdfSafe(AppStrings.reportsUnreviewedExplain));
    if (f.unreviewedIncomeCount > 0) {
      lines.add(
        _amountLine(
          AppStrings.reportsUnreviewedIncomeLabelPrefix(
            f.unreviewedIncomeCount,
          ),
          f.unreviewedIncome,
          unit,
        ),
      );
    }
    if (f.unreviewedExpenseCount > 0) {
      lines.add(
        _amountLine(
          AppStrings.reportsUnreviewedExpenseLabelPrefix(
            f.unreviewedExpenseCount,
          ),
          f.unreviewedExpense,
          unit,
        ),
      );
    }
  }
  return PdfTextSection(
    title: _pdfSafe(
      '${AppStrings.reportsBalancesTitlePrefix}${formatJalali(asOf)}',
    ),
    lines: lines,
  );
}

/// Rows in visual left-to-right order (`pw.Table` ignores text direction):
/// farm (all-farms only), detail, kind, date.
List<List<String>> reportPdfEventRows(ReportState report, CurrencyUnit unit) {
  final karnameh = report.karnameh;
  if (karnameh == null) return const [];
  return [
    for (final event in karnameh.events)
      [
        if (report.isAllFarms) _pdfSafe(event.farmName ?? ''),
        _pdfSafe(reportEventDetail(event, unit)),
        _pdfSafe(
          '${reportEventLetter(event.kind)} ${reportEventName(event.kind)}',
        ),
        _pdfSafe(formatJalali(event.day)),
      ],
  ];
}

List<String> reportPdfEventHeaders(ReportState report) => [
  if (report.isAllFarms) _pdfSafe(AppStrings.reportsPdfEventsFarmHeader),
  _pdfSafe(AppStrings.reportsPdfEventsDetailHeader),
  _pdfSafe(AppStrings.reportsPdfEventsKindHeader),
  _pdfSafe(AppStrings.reportsPdfEventsDateHeader),
];

String? reportPdfEventsNoneMessage(ReportState report) {
  final karnameh = report.karnameh;
  if (karnameh == null || karnameh.events.isNotEmpty) return null;
  return _pdfSafe(AppStrings.reportsEventsNoneMessage);
}

String reportPdfRecordsTitle() =>
    _pdfSafe(AppStrings.reportsRecordsSectionTitle);

String reportPdfRecordsSubtitle() =>
    _pdfSafe(AppStrings.reportsRecordsSubtitle);
