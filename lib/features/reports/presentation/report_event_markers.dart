import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app/app_strings.dart';
import '../../../app/design/tokens.dart';
import '../../../core/format/persian_numerals.dart';
import '../application/report_karnameh_text.dart';
import '../domain/report_event_models.dart';

/// The bucket under horizontal offset [dx] of a row [width] wide split into
/// [bucketCount] equal slots, clamped to the valid range.
int bucketIndexAtX(double dx, double width, int bucketCount) {
  if (bucketCount <= 0 || width <= 0) return 0;
  final index = (dx / (width / bucketCount)).floor();
  return index.clamp(0, bucketCount - 1);
}

ShapeBorder _shapeOf(ReportEventKind kind) => switch (kind) {
  ReportEventKind.arrival => const CircleBorder(),
  ReportEventKind.closeout => RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(AppSpacing.xs),
  ),
  ReportEventKind.sale => const StarBorder.polygon(sides: 4),
  ReportEventKind.medication => const StarBorder.polygon(sides: 6),
  ReportEventKind.highMortality => const StarBorder.polygon(sides: 3),
};

Color _fillOf(ReportEventKind kind) => switch (kind) {
  ReportEventKind.arrival => AppColors.chartSeries1,
  ReportEventKind.closeout => AppColors.chartSeries2,
  ReportEventKind.sale => AppColors.chartSeries3,
  ReportEventKind.medication => AppColors.chartSeries4,
  ReportEventKind.highMortality => AppColors.rust,
};

/// A marker: a shape that is distinct per kind plus its letter (the letter is
/// dropped when [size] is too small to read). Purely visual.
class ReportEventGlyph extends StatelessWidget {
  const ReportEventGlyph({required this.kind, required this.size, super.key});

  final ReportEventKind kind;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        width: size,
        height: size,
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: _fillOf(kind),
            shape: _shapeOf(kind),
          ),
          child: size < AppSpacing.md
              ? null
              : Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.xs / 2),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        reportEventLetter(kind),
                        style: AppTypography.label.copyWith(
                          color: AppColors.paperRaised,
                        ),
                      ),
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}

/// A display-only row of event markers aligned with the chart bars: slot `i`
/// is `[i·W/n, (i+1)·W/n)`. One tap target reports the tapped bucket.
class ReportEventMarkerRow extends StatelessWidget {
  const ReportEventMarkerRow({
    required this.events,
    required this.bucketCount,
    required this.onTap,
    super.key,
  });

  final List<ReportEvent> events;
  final int bucketCount;
  final void Function(int bucket) onTap;

  @override
  Widget build(BuildContext context) {
    final kindsByBucket = <int, Set<ReportEventKind>>{};
    for (final event in events) {
      if (event.bucket < 0 || event.bucket >= bucketCount) continue;
      kindsByBucket.putIfAbsent(event.bucket, () => {}).add(event.kind);
    }
    final firstBucket = kindsByBucket.keys.isEmpty
        ? 0
        : kindsByBucket.keys.reduce(math.min);
    return Directionality(
      textDirection: TextDirection.ltr,
      child: SizedBox(
        width: double.infinity,
        child: Semantics(
          button: true,
          label:
              '${AppStrings.reportsEventsRowLabelPrefix}'
              '${toPersianDigits('${events.length}')}',
          onTap: () => onTap(firstBucket),
          excludeSemantics: true,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final slot = bucketCount > 0 ? width / bucketCount : 0.0;
              final side = math.min(AppSpacing.lg, slot);
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: (details) => onTap(
                  bucketIndexAtX(details.localPosition.dx, width, bucketCount),
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: AppSpacing.targetMin,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (var i = 0; i < bucketCount; i++)
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              for (final kind in ReportEventKind.values)
                                if (kindsByBucket[i]?.contains(kind) ?? false)
                                  ReportEventGlyph(kind: kind, size: side),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
