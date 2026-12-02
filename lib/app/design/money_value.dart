import 'package:flutter/material.dart';

import '../../core/money/money.dart';
import '../../core/money/money_format.dart';
import '../app_strings.dart';
import 'tokens.dart';

/// Keeps the currency and optional label quieter than the numeric amount.
final class MoneyValue extends StatelessWidget {
  const MoneyValue({
    required this.amount,
    required this.unit,
    this.color = AppColors.ink,
    this.prefix = '',
    this.style,
    super.key,
  });

  final MoneyRial amount;
  final CurrencyUnit unit;
  final Color color;
  final String prefix;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final unitName = currencyLabel(unit);
    final formatted = formatMoney(amount, unit);
    final number = formatted.substring(
      0,
      formatted.length - unitName.length - 1,
    );
    final spokenPrefix = prefix.isNotEmpty
        ? prefix
        : amount.value < 0
        ? AppStrings.lossLabelPrefix
        : '';
    return Semantics(
      label: '$spokenPrefix$formatted',
      excludeSemantics: true,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Text.rich(
          TextSpan(
            children: [
              if (prefix.isNotEmpty)
                TextSpan(
                  text: prefix,
                  style: AppTypography.label.copyWith(color: color),
                ),
              TextSpan(text: number),
              TextSpan(
                text: ' $unitName',
                style: AppTypography.label.copyWith(color: color),
              ),
            ],
          ),
          style: (style ?? AppTypography.metric).copyWith(color: color),
          maxLines: 1,
          softWrap: false,
        ),
      ),
    );
  }
}
