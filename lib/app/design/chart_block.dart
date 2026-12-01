import 'package:flutter/material.dart';

import 'tokens.dart';

/// Captioned chart content composed within the shared Section card.
final class ChartBlock extends StatelessWidget {
  const ChartBlock({
    required this.title,
    required this.description,
    required this.chart,
    super.key,
  });

  /// The chart's short heading, rendered with [AppTypography.label].
  final String title;

  /// A short, plain-language explanation of what the chart shows, rendered
  /// below [chart] with [AppTypography.body] in [AppColors.inkMuted].
  final String description;

  /// The chart widget itself (e.g. an `fl_chart` `BarChart`/`LineChart`/
  /// `PieChart`), rendered between [title] and [description].
  final Widget chart;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(title, style: AppTypography.label),
        const SizedBox(height: AppSpacing.sm),
        chart,
        const SizedBox(height: AppSpacing.sm),
        Text(
          description,
          style: AppTypography.body.copyWith(color: AppColors.inkMuted),
        ),
      ],
    );
  }
}
