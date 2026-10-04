import 'dart:math' as math;

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/material.dart' show Color;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../app/app_strings.dart';
import '../../../app/design/chart_palette.dart';
import '../../../app/design/tokens.dart';
import '../../../core/format/persian_numerals.dart';
import '../../../core/money/money.dart';
import '../../../core/money/money_format.dart';
import '../domain/report_chart_data.dart';
import '../domain/report_chart_layout.dart';
import '../domain/report_models.dart';
import 'report_chart_labels.dart';

/// A Flutter [Color] as the `pdf` package's [PdfColor]. The only bridge
/// between the design-system tokens and the PDF, so no PDF code needs a raw
/// hex value.
PdfColor pdfColorOf(Color color) => PdfColor.fromInt(color.toARGB32());

/// Most X labels the PDF charts print before thinning. A page is wider than a
/// phone and the axis font is 7pt, so twelve month names fit; a long custom
/// range is thinned beyond that.
const _pdfMaxAxisLabels = 12;

/// Width of the pie legend block. Without a bound the legend rows span the
/// whole page and the amount ends up far from its category name.
const _pieLegendWidth = 240.0;

/// Text styles shared by the three chart blocks. Font sizes are literals
/// because `pw.TextStyle` is not a Flutter `TextStyle` — the same convention
/// the PDF service already uses for its title/section styles.
final class _PdfChartStyles {
  _PdfChartStyles(pw.Font regularFont, pw.Font boldFont)
    : title = pw.TextStyle(
        font: boldFont,
        fontSize: 11,
        color: pdfColorOf(AppColors.ink),
      ),
      description = pw.TextStyle(
        font: regularFont,
        fontSize: 9,
        color: pdfColorOf(AppColors.inkMuted),
      ),
      axis = pw.TextStyle(
        font: regularFont,
        fontSize: 7,
        color: pdfColorOf(AppColors.inkMuted),
      ),
      legend = pw.TextStyle(
        font: regularFont,
        fontSize: 9,
        color: pdfColorOf(AppColors.ink),
      );

  final pw.TextStyle title;
  final pw.TextStyle description;
  final pw.TextStyle axis;
  final pw.TextStyle legend;
}

/// The PDF analogue of the app's `ChartBlock`: a title, the chart (or an
/// empty-state message in its place), then a muted caption — flat, no card.
pw.Widget _chartBlock({
  required _PdfChartStyles styles,
  required String title,
  required String description,
  required pw.Widget chart,
}) => pw.Column(
  crossAxisAlignment: pw.CrossAxisAlignment.start,
  children: [
    pw.Text(title, style: styles.title),
    pw.SizedBox(height: 6),
    chart,
    pw.SizedBox(height: 6),
    pw.Text(description, style: styles.description),
  ],
);

pw.Widget _noData(_PdfChartStyles styles, String message) =>
    pw.Text(message, style: styles.description);

pw.Widget _legendDot(PdfColor color) => pw.Container(
  width: 8,
  height: 8,
  decoration: pw.BoxDecoration(color: color, shape: pw.BoxShape.circle),
);

/// X axis shared by the two trend charts: one tick per bucket, labelled with
/// [chartBucketAxisLabel] (thinned past [_pdfMaxAxisLabels] buckets).
///
/// [pw.FixedAxis] divides by `last - first`, so a single bucket (daily
/// period) needs more than one tick. It is padded by one on each side
/// (`-1, 0, 1`) rather than only on the right, which also puts the lone
/// bar pair or point in the middle of the plot instead of against the left
/// edge. Padding ticks have an empty label.
@visibleForTesting
pw.FixedAxis<int> pdfBucketAxis({
  required ChartBucketUnit unit,
  required List<DateTime> starts,
  required pw.TextStyle axisStyle,
}) => pw.FixedAxis<int>(
  starts.length <= 1
      ? const [-1, 0, 1]
      : [for (var i = 0; i < starts.length; i++) i],
  format: (value) => chartBucketAxisLabel(
    unit,
    starts,
    value.toInt(),
    maxLabels: _pdfMaxAxisLabels,
  ),
  textStyle: axisStyle,
  marginStart: 14,
  marginEnd: 14,
);

/// Y axis of the finance chart: [financeYTicks] labelled with exact money in
/// [currencyUnit].
@visibleForTesting
pw.FixedAxis<int> pdfFinanceYAxis({
  required int maxRial,
  required CurrencyUnit currencyUnit,
  required pw.TextStyle axisStyle,
}) {
  String moneyLabel(int rial) => formatMoney(MoneyRial(rial), currencyUnit);
  // 0, midpoint, max — minus any midpoint that would print the same label
  // as a neighbour (tiny maxima, or single rials shown in toman).
  return pw.FixedAxis<int>(
    financeYTicks(maxRial: maxRial, format: moneyLabel),
    format: (value) => moneyLabel(value.toInt()),
    textStyle: axisStyle,
    divisions: true,
    divisionsColor: pdfColorOf(AppColors.rule),
  );
}

/// Y axis of the mortality chart: the same whole-number ticks the screen
/// draws (see [mortalityYAxis]).
@visibleForTesting
pw.FixedAxis<int> pdfMortalityYAxis({
  required int maxCount,
  required pw.TextStyle axisStyle,
}) => pw.FixedAxis<int>(
  mortalityYAxis(maxCount).ticks,
  format: (value) => toPersianDigits('${value.toInt()}'),
  textStyle: axisStyle,
  divisions: true,
  divisionsColor: pdfColorOf(AppColors.rule),
);

/// Grouped bars (income vs. expense per bucket) — the PDF counterpart of
/// `ReportsScreen._financeTrendChart`, with the same buckets, empty state and
/// income/expense legend. The Y axis carries exact money labels (0, half,
/// max) because a static page has no tooltips.
pw.Widget buildFinanceTrendPdfBlock({
  required ReportState report,
  required CurrencyUnit currencyUnit,
  required pw.Font regularFont,
  required pw.Font boldFont,
}) {
  final styles = _PdfChartStyles(regularFont, boldFont);
  final unit = bucketUnitFor(report.period);
  final buckets = buildFinanceTrend(
    entries: report.financeEntries,
    range: report.range!,
    unit: unit,
  );
  final maxValue = buckets.fold<int>(
    0,
    (max, bucket) =>
        math.max(max, math.max(bucket.incomeRial, bucket.expenseRial)),
  );

  pw.Widget chart;
  if (maxValue == 0) {
    chart = _noData(styles, AppStrings.reportsChartsNoDataMessage);
  } else {
    // Twelve buckets keep the design width; a long custom range shrinks the
    // bars instead of overlapping them.
    final barWidth = chartBarRodWidth(
      buckets.length,
      maxWidth: 6,
      budget: 180,
    );
    pw.BarDataSet series(
      int Function(FinanceTrendBucket) pick,
      Color color,
      double offset,
    ) => pw.BarDataSet(
      color: pdfColorOf(color),
      width: barWidth,
      offset: offset,
      data: [
        for (var i = 0; i < buckets.length; i++)
          pw.PointChartValue(i.toDouble(), pick(buckets[i]).toDouble()),
      ],
    );

    chart = pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.SizedBox(
          height: 160,
          child: pw.Chart(
            grid: pw.CartesianGrid(
              xAxis: pdfBucketAxis(
                unit: unit,
                starts: [for (final b in buckets) b.start],
                axisStyle: styles.axis,
              ),
              yAxis: pdfFinanceYAxis(
                maxRial: maxValue,
                currencyUnit: currencyUnit,
                axisStyle: styles.axis,
              ),
            ),
            datasets: [
              series((b) => b.incomeRial, AppColors.pine, -barWidth / 2 - 0.5),
              series((b) => b.expenseRial, AppColors.rust, barWidth / 2 + 0.5),
            ],
          ),
        ),
        pw.SizedBox(height: 6),
        pw.Row(
          mainAxisSize: pw.MainAxisSize.min,
          children: [
            _legendDot(pdfColorOf(AppColors.pine)),
            pw.SizedBox(width: 4),
            pw.Text(AppStrings.reportsIncomeLegendLabel, style: styles.legend),
            pw.SizedBox(width: 12),
            _legendDot(pdfColorOf(AppColors.rust)),
            pw.SizedBox(width: 4),
            pw.Text(AppStrings.reportsExpenseLegendLabel, style: styles.legend),
          ],
        ),
      ],
    );
  }

  return _chartBlock(
    styles: styles,
    title: AppStrings.reportsTrendChartTitle,
    description: AppStrings.reportsTrendChartDescription,
    chart: chart,
  );
}

/// Mortality per bucket as a line (each bucket's own total, not a running
/// total) in `AppColors.rust` — the PDF counterpart of
/// `ReportsScreen._mortalityTrendChart`, including its mortality-specific
/// empty-state message. The Y axis is whole numbers (a bird count); its ticks
/// come from `mortalityYAxis`, shared with the screen.
pw.Widget buildMortalityTrendPdfBlock({
  required ReportState report,
  required pw.Font regularFont,
  required pw.Font boldFont,
}) {
  final styles = _PdfChartStyles(regularFont, boldFont);
  final unit = bucketUnitFor(report.period);
  final buckets = buildMortalityTrend(
    logs: report.dailyLogs,
    range: report.range!,
    unit: unit,
  );
  final maxCount = buckets.fold<int>(
    0,
    (max, bucket) => math.max(max, bucket.mortalityCount),
  );

  pw.Widget chart;
  if (maxCount == 0) {
    chart = _noData(styles, AppStrings.reportsMortalityChartNoDataMessage);
  } else {
    final rust = pdfColorOf(AppColors.rust);

    chart = pw.SizedBox(
      height: 140,
      child: pw.Chart(
        grid: pw.CartesianGrid(
          xAxis: pdfBucketAxis(
            unit: unit,
            starts: [for (final b in buckets) b.start],
            axisStyle: styles.axis,
          ),
          yAxis: pdfMortalityYAxis(
            maxCount: maxCount,
            axisStyle: styles.axis,
          ),
        ),
        datasets: [
          pw.LineDataSet(
            color: rust,
            lineColor: rust,
            lineWidth: 1.5,
            pointSize: 2.5,
            data: [
              for (var i = 0; i < buckets.length; i++)
                pw.PointChartValue(
                  i.toDouble(),
                  buckets[i].mortalityCount.toDouble(),
                ),
            ],
          ),
        ],
      ),
    );
  }

  return _chartBlock(
    styles: styles,
    title: AppStrings.reportsMortalityTrendChartTitle,
    description: AppStrings.reportsMortalityTrendChartDescription,
    chart: chart,
  );
}

/// A doughnut of expense share by category (capped to the palette size, the
/// tail folded into one "other" slice) with a legend of colour dot, category
/// name and exact amount per slice — a PDF pie has no tooltips or list of
/// amounts of its own, and slice colours come from the same [chartSeriesColor]
/// mapping as the screen's pie. The caller prints the full (uncapped)
/// category table below this block, the PDF equivalent of the screen's bar
/// list. The legend is a fixed-width block under the pie so the amount sits
/// next to its name.
///
/// When every category amount is zero the pie and legend are omitted
/// (`PieGrid` divides by the total); zero-amount slices are dropped.
pw.Widget buildExpenseCategoryPdfBlock({
  required ReportState report,
  required CurrencyUnit currencyUnit,
  required pw.Font regularFont,
  required pw.Font boldFont,
}) {
  final styles = _PdfChartStyles(regularFont, boldFont);
  final categories = buildExpenseByCategory(report.financeEntries);

  pw.Widget chart;
  if (categories.isEmpty) {
    chart = _noData(styles, AppStrings.reportsChartsNoDataMessage);
  } else {
    final slices = capCategoriesForChart(
      categories: categories,
      otherLabel: AppStrings.reportsOtherCategoryLabel,
      maxSlices: chartSeriesPalette.length,
    );
    final total = slices.fold<int>(0, (sum, slice) => sum + slice.amountRial);
    if (total <= 0) {
      chart = pw.SizedBox();
    } else {
      // Keep each slice's original index so colours stay stable even when a
      // zero-amount slice is dropped.
      final visible = [
        for (var i = 0; i < slices.length; i++)
          if (slices[i].amountRial > 0) (index: i, slice: slices[i]),
      ];
      chart = pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Center(
            child: pw.SizedBox(
              width: 130,
              height: 130,
              child: pw.Chart(
                grid: pw.PieGrid(),
                datasets: [
                  for (final item in visible)
                    pw.PieDataSet(
                      value: item.slice.amountRial.toDouble(),
                      color: pdfColorOf(chartSeriesColor(item.index)),
                      legendPosition: pw.PieLegendPosition.none,
                      innerRadius: 28,
                    ),
                ],
              ),
            ),
          ),
          pw.SizedBox(height: 8),
          pw.Center(
            child: pw.SizedBox(
              width: _pieLegendWidth,
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  for (final item in visible)
                    pw.Padding(
                      padding: const pw.EdgeInsets.only(bottom: 3),
                      child: pw.Row(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          _legendDot(pdfColorOf(chartSeriesColor(item.index))),
                          pw.SizedBox(width: 6),
                          pw.Expanded(
                            child: pw.Text(
                              item.slice.category,
                              style: styles.legend,
                              // The full name is in the category table below,
                              // so clipping a very long one here is intended.
                              maxLines: 2,
                              overflow: pw.TextOverflow.clip,
                            ),
                          ),
                          pw.SizedBox(width: 8),
                          pw.Text(
                            formatMoney(
                              MoneyRial(item.slice.amountRial),
                              currencyUnit,
                            ),
                            style: styles.legend,
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      );
    }
  }

  return _chartBlock(
    styles: styles,
    title: AppStrings.reportsCategoryChartTitle,
    description: AppStrings.reportsCategoryChartDescription,
    chart: chart,
  );
}
