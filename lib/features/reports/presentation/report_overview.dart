import 'package:flutter/material.dart';

import '../../../app/app_strings.dart';
import '../../../app/design/money_value.dart';
import '../../../app/design/tokens.dart';
import '../../../core/money/money.dart';
import '../../finance/domain/finance_models.dart';

/// A compact financial identity area, separate from the detailed report cards.
final class ReportOverview extends StatelessWidget {
  const ReportOverview({
    required this.flockName,
    required this.summary,
    required this.currencyUnit,
    super.key,
  });
  final String flockName;
  final FinanceSummary? summary;
  final CurrencyUnit currencyUnit;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppSpacing.lg),
    decoration: BoxDecoration(
      color: AppColors.pine,
      borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Icon(Icons.insights_outlined, color: AppColors.paperRaised),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                AppStrings.reportsOverview,
                style: AppTypography.title.copyWith(
                  color: AppColors.paperRaised,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          flockName,
          style: AppTypography.label.copyWith(color: AppColors.paperRaised),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          summary == null || summary!.profit.value == 0
              ? AppStrings.reportsBalance
              : summary!.profit.value < 0
              ? AppStrings.reportsLossBalance
              : AppStrings.reportsProfitBalance,
          style: AppTypography.label.copyWith(color: AppColors.paperRaised),
        ),
        if (summary == null)
          const Text(
            AppStrings.insufficientData,
            style: TextStyle(color: AppColors.paperRaised),
          )
        else
          MoneyValue(
            amount: summary!.profit,
            unit: currencyUnit,
            color: summary!.profit.value < 0
                ? AppColors.onPineLoss
                : AppColors.paperRaised,
            style: AppTypography.balance,
          ),
        const SizedBox(height: AppSpacing.md),
        LayoutBuilder(
          builder: (context, constraints) {
            final twoColumns =
                constraints.maxWidth >= 280 &&
                MediaQuery.textScalerOf(context).scale(14) <= 18;
            final width = twoColumns
                ? (constraints.maxWidth - AppSpacing.sm) / 2
                : constraints.maxWidth;
            return Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                SizedBox(
                  width: width,
                  child: _amount(
                    AppStrings.reportsIncome,
                    Icons.south_west,
                    summary?.totalIncome,
                    AppColors.pine,
                  ),
                ),
                SizedBox(
                  width: width,
                  child: _amount(
                    AppStrings.reportsExpenses,
                    Icons.north_east,
                    summary?.totalExpenses,
                    AppColors.rust,
                  ),
                ),
              ],
            );
          },
        ),
      ],
    ),
  );

  Widget _amount(
    String label,
    IconData icon,
    MoneyRial? amount,
    Color color,
  ) => Container(
    padding: const EdgeInsets.all(AppSpacing.md),
    decoration: BoxDecoration(
      color: AppColors.mint,
      borderRadius: BorderRadius.circular(AppSpacing.radius),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(
                label,
                style: AppTypography.label.copyWith(color: AppColors.inkMuted),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        if (amount != null)
          MoneyValue(
            amount: amount,
            unit: currencyUnit,
            color: color,
            style: AppTypography.compactMetric,
          )
        else
          const Text(AppStrings.insufficientData, style: AppTypography.label),
      ],
    ),
  );
}
