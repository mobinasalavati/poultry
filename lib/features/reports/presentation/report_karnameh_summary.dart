import 'package:flutter/material.dart';

import '../../../app/app_strings.dart';
import '../../../app/design/tokens.dart';
import '../application/report_karnameh_text.dart';
import '../domain/report_event_models.dart';

/// The karnameh «تعداد» line: how many days were recorded, and how many sales,
/// medications and expenses the period holds.
///
/// A [Wrap] of [Text]s. The separator is appended to the end of the preceding
/// segment, never a child of its own, so a wrapped line never starts with it.
/// The missing-days segment is drawn in the warning colour but is also worded.
class ReportKarnamehSummaryLine extends StatelessWidget {
  const ReportKarnamehSummaryLine({
    required this.summary,
    required this.isAllFarms,
    required this.isDaily,
    super.key,
  });

  final KarnamehSummary summary;
  final bool isAllFarms;
  final bool isDaily;

  @override
  Widget build(BuildContext context) {
    final segments = karnamehSummarySegments(summary, isAllFarms: isAllFarms);
    final style = AppTypography.body.copyWith(color: AppColors.ink);
    return Wrap(
      children: [
        Text(karnamehSummaryPrefix(isDaily: isDaily), style: style),
        for (var i = 0; i < segments.length; i++)
          _segment(segments[i], last: i == segments.length - 1, style: style),
      ],
    );
  }

  Widget _segment(
    KarnamehSegment segment, {
    required bool last,
    required TextStyle style,
  }) {
    final text = last
        ? segment.text
        : '${segment.text}${AppStrings.reportsKarnamehSeparator}';
    if (!segment.warning) return Text(text, style: style);
    return Text.rich(
      TextSpan(
        text: text,
        style: style.copyWith(color: AppColors.rust),
      ),
    );
  }
}
