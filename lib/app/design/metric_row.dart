import 'package:flutter/material.dart';

import 'tokens.dart';

/// Semantic colour selector for [MetricRow]'s value text.
///
/// - [neutral] renders in [AppColors.ink] (the default).
/// - [positive] renders in [AppColors.pine] (profit, healthy, completed).
/// - [negative] renders in [AppColors.rust] (loss, overdue, alerts, errors).
enum MetricTone { neutral, positive, negative }

/// A single labelled metric: label above value, value coloured by [tone].
///
/// Deliberately carries exactly one label/value pair — the design system's
/// "one metric per card" rule. Callers needing several metrics should stack
/// multiple [MetricRow]s (e.g. inside a [Section]), not extend this widget
/// to accept a list.
final class MetricRow extends StatelessWidget {
  const MetricRow({
    required this.label,
    required this.value,
    this.unit,
    this.tone = MetricTone.neutral,
    super.key,
  });

  final String label;
  final String value;
  final String? unit;
  final MetricTone tone;

  Color _valueColor() {
    switch (tone) {
      case MetricTone.neutral:
        return AppColors.ink;
      case MetricTone.positive:
        return AppColors.pine;
      case MetricTone.negative:
        return AppColors.rust;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: AppTypography.label.copyWith(color: AppColors.inkMuted),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(text: value),
              if (unit != null)
                TextSpan(text: ' $unit', style: AppTypography.label),
            ],
          ),
          style: AppTypography.metric.copyWith(color: _valueColor()),
        ),
      ],
    );
  }
}
