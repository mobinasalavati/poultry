import 'package:flutter/material.dart';

import '../../../app/app_strings.dart';
import '../../../app/design/money_value.dart';
import '../../../app/design/tokens.dart';
import '../../../core/money/money.dart';
import '../domain/report_financial_models.dart';

/// One proportional bar per farm: the result by records in the range, scaled
/// to the largest magnitude. Plain boxes rather than an `fl_chart` widget, so
/// a long Persian farm name sits above its bar and wraps instead of fighting
/// an axis. Profit and loss are told apart by the label word, not the colour.
final class FarmComparisonBars extends StatelessWidget {
  const FarmComparisonBars({
    required this.results,
    required this.currencyUnit,
    super.key,
  });

  final List<FarmResult> results;
  final CurrencyUnit currencyUnit;

  @override
  Widget build(BuildContext context) {
    var largest = 0;
    for (final result in results) {
      if (result.resultRial.abs() > largest) largest = result.resultRial.abs();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < results.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: _FarmBar(
              index: i,
              result: results[i],
              fraction: largest == 0
                  ? 0
                  : results[i].resultRial.abs() / largest,
              currencyUnit: currencyUnit,
            ),
          ),
      ],
    );
  }
}

final class _FarmBar extends StatelessWidget {
  const _FarmBar({
    required this.index,
    required this.result,
    required this.fraction,
    required this.currencyUnit,
  });

  final int index;
  final FarmResult result;
  final double fraction;
  final CurrencyUnit currencyUnit;

  @override
  Widget build(BuildContext context) {
    final loss = result.resultRial < 0;
    final color = loss ? AppColors.rust : AppColors.pine;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          result.farmName,
          style: AppTypography.body.copyWith(color: AppColors.ink),
        ),
        const SizedBox(height: AppSpacing.xs),
        SizedBox(
          key: ValueKey('farm-track-$index'),
          height: AppSpacing.md,
          width: double.infinity,
          child: DecoratedBox(
            decoration: const BoxDecoration(color: AppColors.mint),
            child: FractionallySizedBox(
              alignment: AlignmentDirectional.centerStart,
              widthFactor: fraction,
              child: Container(key: ValueKey('farm-bar-$index'), color: color),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        MoneyValue(
          amount: MoneyRial(result.resultRial.abs()),
          unit: currencyUnit,
          prefix: AppStrings.profitOrLossLabelPrefix(loss),
          style: AppTypography.compactMetric,
          color: color,
        ),
      ],
    );
  }
}
