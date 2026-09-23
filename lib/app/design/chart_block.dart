import 'package:flutter/material.dart';

import 'tokens.dart';

/// A title/chart/description shell — the design system's shared wrapper for
/// every chart in the app. No [Card], no elevation, and no background
/// change from the surrounding [AppColors.paper], matching [Section]'s
/// "flat, no ad hoc card containers" rule: a chart is visually part of the
/// surrounding surface, not a boxed widget floating on it. The trailing
/// [description] is a short, plain-language caption explaining what the
/// chart shows — every chart spot using [ChartBlock] gets one structurally,
/// rather than captions being optional per call site.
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
