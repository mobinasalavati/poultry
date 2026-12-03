import 'package:flutter/material.dart';

import '../../../app/app_strings.dart';
import '../../../app/design/chart_block.dart';
import '../../../app/design/money_value.dart';
import '../../../app/design/section.dart';
import '../../../app/design/tokens.dart';
import '../../../core/date/jalali_date_service.dart';
import '../../../core/money/money.dart';
import '../../../core/money/money_format.dart';
import '../domain/report_chart_data.dart';
import '../domain/report_financial_models.dart';
import '../domain/report_models.dart';
import 'report_cumulative_chart.dart';
import 'report_farm_comparison.dart';

/// One «label: amount» line. The prefix and the amount sit in a [Wrap] so a
/// long prefix and a huge amount break onto two lines instead of overflowing
/// at 360 dp / text scale 1.5; the whole line is one semantics node.
final class _AmountLine extends StatelessWidget {
  const _AmountLine({
    required this.prefix,
    required this.amount,
    required this.unit,
    this.color = AppColors.ink,
  });

  final String prefix;
  final MoneyRial amount;
  final CurrencyUnit unit;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Semantics(
        label: '$prefix${formatMoney(amount, unit)}',
        excludeSemantics: true,
        child: Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              prefix,
              style: AppTypography.body.copyWith(color: AppColors.ink),
            ),
            MoneyValue(
              amount: amount,
              unit: unit,
              color: color,
              style: AppTypography.compactMetric,
            ),
          ],
        ),
      ),
    );
  }
}

Widget _mutedLine(String text) => Padding(
  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
  child: Text(
    text,
    style: AppTypography.body.copyWith(color: AppColors.inkMuted),
  ),
);

/// «دریافت و پرداخت»: the documents dated inside the report range.
final class ReportCashFlowSection extends StatelessWidget {
  const ReportCashFlowSection({
    required this.financials,
    required this.currencyUnit,
    super.key,
  });

  final ReportFinancials financials;
  final CurrencyUnit currencyUnit;

  @override
  Widget build(BuildContext context) {
    final net = financials.netFlowRial;
    final netPrefix = net > 0
        ? AppStrings.reportsNetReceivedLabelPrefix
        : net < 0
        ? AppStrings.reportsNetPaidLabelPrefix
        : AppStrings.reportsNetZeroLabelPrefix;
    return Section(
      key: const ValueKey('report-cash-flow'),
      title: AppStrings.reportsCashFlowSectionTitle,
      children: [
        _mutedLine(AppStrings.reportsCashFlowSubtitle),
        _AmountLine(
          prefix: AppStrings.reportsReceivedLabelPrefix,
          amount: financials.receipts,
          unit: currencyUnit,
        ),
        _AmountLine(
          prefix: AppStrings.reportsPaidLabelPrefix,
          amount: financials.payments,
          unit: currencyUnit,
        ),
        _AmountLine(
          prefix: netPrefix,
          amount: MoneyRial(net.abs()),
          unit: currencyUnit,
          color: net > 0
              ? AppColors.pine
              : net < 0
              ? AppColors.rust
              : AppColors.ink,
        ),
      ],
    );
  }
}

/// «طلب و بدهی تا <تاریخ>»: open balances at the balance date, overdue deals,
/// and the unreviewed deals of the range that are in none of these numbers.
final class ReportBalancesSection extends StatelessWidget {
  const ReportBalancesSection({
    required this.financials,
    required this.currencyUnit,
    required this.isAllFarms,
    super.key,
  });

  final ReportFinancials financials;
  final CurrencyUnit currencyUnit;

  /// A farm or cycle report only holds that cycle's deals; its subtitle says
  /// so instead of claiming every earlier deal is included.
  final bool isAllFarms;

  @override
  Widget build(BuildContext context) {
    final f = financials;
    final asOf = DateTime(f.asOf.year, f.asOf.month, f.asOf.day);
    final nothingOpen =
        f.receivable.remaining.value == 0 && f.payable.remaining.value == 0;
    return Section(
      key: const ValueKey('report-balances'),
      title: '${AppStrings.reportsBalancesTitlePrefix}${formatJalali(asOf)}',
      children: [
        _mutedLine(
          isAllFarms
              ? AppStrings.reportsBalancesSubtitle
              : AppStrings.reportsBalancesCycleSubtitle,
        ),
        if (nothingOpen)
          Text(
            AppStrings.reportsNoBalanceMessage,
            style: AppTypography.body.copyWith(color: AppColors.ink),
          )
        else ...[
          if (f.receivable.remaining.value > 0) ...[
            _AmountLine(
              prefix: AppStrings.reportsReceivableLabelPrefix,
              amount: f.receivable.remaining,
              unit: currencyUnit,
              color: AppColors.pine,
            ),
            if (f.receivable.overdueCount > 0)
              _AmountLine(
                prefix: AppStrings.reportsOverdueLabelPrefix(
                  f.receivable.overdueCount,
                ),
                amount: f.receivable.overdueAmount,
                unit: currencyUnit,
                color: AppColors.rust,
              ),
          ],
          if (f.payable.remaining.value > 0) ...[
            _AmountLine(
              prefix: AppStrings.reportsPayableLabelPrefix,
              amount: f.payable.remaining,
              unit: currencyUnit,
              color: AppColors.rust,
            ),
            if (f.payable.overdueCount > 0)
              _AmountLine(
                prefix: AppStrings.reportsOverdueLabelPrefix(
                  f.payable.overdueCount,
                ),
                amount: f.payable.overdueAmount,
                unit: currencyUnit,
                color: AppColors.rust,
              ),
          ],
        ],
        if (f.unreviewedIncomeCount > 0 || f.unreviewedExpenseCount > 0)
          Column(
            key: const ValueKey('report-unreviewed'),
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: AppSpacing.md),
              Text(
                AppStrings.reportsUnreviewedTitle,
                style: AppTypography.label,
              ),
              const SizedBox(height: AppSpacing.sm),
              _mutedLine(AppStrings.reportsUnreviewedExplain),
              if (f.unreviewedIncomeCount > 0)
                _AmountLine(
                  prefix: AppStrings.reportsUnreviewedIncomeLabelPrefix(
                    f.unreviewedIncomeCount,
                  ),
                  amount: f.unreviewedIncome,
                  unit: currencyUnit,
                ),
              if (f.unreviewedExpenseCount > 0)
                _AmountLine(
                  prefix: AppStrings.reportsUnreviewedExpenseLabelPrefix(
                    f.unreviewedExpenseCount,
                  ),
                  amount: f.unreviewedExpense,
                  unit: currencyUnit,
                ),
            ],
          ),
      ],
    );
  }
}

/// «نمودارهای مالی بیشتر»: collapsed by default; opens to the cumulative
/// result chart and, for the all-farms report with two or more farms, the farm
/// comparison.
final class ReportMoreChartsSection extends StatefulWidget {
  const ReportMoreChartsSection({
    required this.financials,
    required this.period,
    required this.isAllFarms,
    required this.currencyUnit,
    super.key,
  });

  final ReportFinancials financials;
  final ReportPeriod period;
  final bool isAllFarms;
  final CurrencyUnit currencyUnit;

  @override
  State<ReportMoreChartsSection> createState() =>
      _ReportMoreChartsSectionState();
}

final class _ReportMoreChartsSectionState
    extends State<ReportMoreChartsSection> {
  var _open = false;

  @override
  Widget build(BuildContext context) {
    final f = widget.financials;
    return Section(
      key: const ValueKey('report-more-charts'),
      title: AppStrings.reportsMoreChartsTitle,
      onTitleTap: () => setState(() => _open = !_open),
      expanded: _open,
      children: [
        if (_open) ...[
          ChartBlock(
            title: AppStrings.reportsCumulativeChartTitle,
            description: AppStrings.reportsCumulativeChartDescription,
            chart: CumulativeResultChart(
              points: f.cumulative,
              unit: bucketUnitFor(widget.period),
              currencyUnit: widget.currencyUnit,
            ),
          ),
          if (widget.isAllFarms && f.farmResults.length >= 2) ...[
            const SizedBox(height: AppSpacing.xl),
            ChartBlock(
              title: AppStrings.reportsFarmComparisonTitle,
              description: AppStrings.reportsFarmComparisonDescription,
              chart: FarmComparisonBars(
                results: f.farmResults,
                currencyUnit: widget.currencyUnit,
              ),
            ),
          ],
        ],
      ],
    );
  }
}
