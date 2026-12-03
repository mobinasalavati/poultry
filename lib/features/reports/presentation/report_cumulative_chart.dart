import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../app/app_strings.dart';
import '../../../app/design/money_value.dart';
import '../../../app/design/tokens.dart';
import '../../../core/money/money.dart';
import '../application/report_chart_labels.dart';
import '../domain/report_chart_data.dart';
import '../domain/report_financial_models.dart';

/// The cumulative result as two lines from the start of the range: the solid
/// line is the result by records (income − expense), the dashed line is real
/// money (receipts − payments). The lines are told apart by their stroke and
/// are named, with their final values, under the chart — colour never carries
/// the meaning alone.
final class CumulativeResultChart extends StatelessWidget {
  const CumulativeResultChart({
    required this.points,
    required this.unit,
    required this.currencyUnit,
    super.key,
  });

  final List<CumulativePoint> points;
  final ChartBucketUnit unit;
  final CurrencyUnit currencyUnit;

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) {
      return Text(
        AppStrings.insufficientData,
        style: AppTypography.body.copyWith(color: AppColors.inkMuted),
      );
    }
    final last = points.last;
    final values = [
      0,
      for (final point in points) ...[point.recordsRial, point.moneyRial],
    ];
    final low = values.reduce(math.min).toDouble();
    final high = values.reduce(math.max).toDouble();
    // The axis always contains zero; a flat series gets a symmetric span.
    final span = high - low == 0 ? 2.0 : high - low;
    final pad = span * 0.1;
    final minY = high - low == 0 ? -1.0 : low - pad;
    final maxY = high - low == 0 ? 1.0 : high + pad;
    final starts = [for (final point in points) point.start];
    final labelStyle = AppTypography.label.copyWith(color: AppColors.inkMuted);
    // One point cannot be a line, but it can sit mid-chart.
    final single = points.length <= 1;

    final chart = SizedBox(
      height: 180,
      width: double.infinity,
      child: LineChart(
        LineChartData(
          minX: single ? -1 : 0,
          maxX: single ? 1 : (points.length - 1).toDouble(),
          minY: minY,
          maxY: maxY,
          lineTouchData: const LineTouchData(enabled: false),
          gridData: const FlGridData(show: false),
          borderData: FlBorderData(show: false),
          extraLinesData: ExtraLinesData(
            horizontalLines: [
              HorizontalLine(y: 0, color: AppColors.inkMuted, strokeWidth: 1),
            ],
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            leftTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 24,
                interval: 1,
                getTitlesWidget: (value, meta) {
                  final index = value.toInt();
                  if (value != index.toDouble()) {
                    return const SizedBox.shrink();
                  }
                  final label = chartBucketAxisLabel(unit, starts, index);
                  if (label.isEmpty) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xs),
                    child: Text(label, style: labelStyle),
                  );
                },
              ),
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: [
                for (var i = 0; i < points.length; i++)
                  FlSpot(i.toDouble(), points[i].recordsRial.toDouble()),
              ],
              color: AppColors.pine,
              barWidth: 2,
              isCurved: false,
              dotData: const FlDotData(show: true),
            ),
            LineChartBarData(
              spots: [
                for (var i = 0; i < points.length; i++)
                  FlSpot(i.toDouble(), points[i].moneyRial.toDouble()),
              ],
              color: AppColors.ink,
              barWidth: 2,
              isCurved: false,
              dashArray: const [6, 4],
              dotData: const FlDotData(show: true),
            ),
          ],
        ),
      ),
    );

    final recordsLoss = last.recordsRial < 0;
    final money = last.moneyRial;
    final moneyPrefix = money > 0
        ? AppStrings.reportsNetReceivedLabelPrefix
        : money < 0
        ? AppStrings.reportsNetPaidLabelPrefix
        : AppStrings.reportsNetZeroLabelPrefix;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          label: AppStrings.reportsCumulativeChartSemanticsLabel,
          image: true,
          child: ExcludeSemantics(child: chart),
        ),
        const SizedBox(height: AppSpacing.sm),
        _LegendRow(
          swatch: const _LineSwatch(color: AppColors.pine, dashed: false),
          name: AppStrings.reportsCumulativeRecordsLegend,
          value: MoneyValue(
            amount: MoneyRial(last.recordsRial.abs()),
            unit: currencyUnit,
            prefix: AppStrings.profitOrLossLabelPrefix(recordsLoss),
            style: AppTypography.compactMetric,
            color: recordsLoss ? AppColors.rust : AppColors.pine,
          ),
        ),
        _LegendRow(
          swatch: const _LineSwatch(color: AppColors.ink, dashed: true),
          name: AppStrings.reportsCumulativeMoneyLegend,
          value: MoneyValue(
            amount: MoneyRial(money.abs()),
            unit: currencyUnit,
            prefix: moneyPrefix,
            style: AppTypography.compactMetric,
          ),
        ),
      ],
    );
  }
}

/// A swatch name and its final value; a [Wrap], so at a narrow width with a
/// big text scale the value drops to its own line instead of overflowing.
final class _LegendRow extends StatelessWidget {
  const _LegendRow({
    required this.swatch,
    required this.name,
    required this.value,
  });

  final Widget swatch;
  final String name;
  final Widget value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.xs,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              swatch,
              const SizedBox(width: AppSpacing.xs),
              Text(
                name,
                style: AppTypography.label.copyWith(color: AppColors.inkMuted),
              ),
            ],
          ),
          value,
        ],
      ),
    );
  }
}

/// A short stroke sample: solid, or three dashes.
final class _LineSwatch extends StatelessWidget {
  const _LineSwatch({required this.color, required this.dashed});

  final Color color;
  final bool dashed;

  @override
  Widget build(BuildContext context) {
    Widget bar(double width) =>
        Container(width: width, height: 3, color: color);
    return SizedBox(
      width: AppSpacing.xxl,
      child: dashed
          ? Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                bar(AppSpacing.sm),
                bar(AppSpacing.sm),
                bar(AppSpacing.sm),
              ],
            )
          : bar(AppSpacing.xxl),
    );
  }
}
