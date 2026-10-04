import 'dart:math' as math;

/// Y-axis layout for the mortality trend chart, shared by the Reports screen
/// and its PDF export so both draw identical ticks.
///
/// Mortality is a bird count, so every tick is a whole number. [ticks] runs
/// from 0 in steps of [interval] up to the first multiple that clears the
/// headroom-padded maximum, so the axis ends exactly on a labelled tick (no
/// extra, non-multiple label squeezed in at the top).
final class MortalityYAxis {
  const MortalityYAxis({required this.interval, required this.ticks});

  final int interval;
  final List<int> ticks;

  /// The top of the axis: always equal to the last tick.
  int get maxY => ticks.last;
}

/// Builds the [MortalityYAxis] for a series whose largest bucket is
/// [maxCount]. Headroom is `ceil(maxCount * 1.2)` and the interval is
/// `ceil(headroom / 4)` (so at most five ticks), computed in integer
/// arithmetic to avoid floating-point surprises such as `3 * 1.2`.
///
/// A non-positive [maxCount] (callers show an empty state instead of a chart
/// then) returns a harmless `0..1` axis rather than throwing.
MortalityYAxis mortalityYAxis(int maxCount) {
  if (maxCount <= 0) return const MortalityYAxis(interval: 1, ticks: [0, 1]);
  final headroom = (maxCount * 6 + 4) ~/ 5; // ceil(maxCount * 1.2)
  final interval = (headroom + 3) ~/ 4; // ceil(headroom / 4), >= 1
  final tickCount = (headroom + interval - 1) ~/ interval; // ceil
  return MortalityYAxis(
    interval: interval,
    ticks: [for (var i = 0; i <= tickCount; i++) i * interval],
  );
}

/// Y ticks (canonical rial) for the PDF finance chart: 0, the midpoint and
/// [maxRial]. [format] renders a rial amount exactly as the axis will print
/// it; the midpoint is dropped when its printed label equals that of 0 or of
/// [maxRial] (tiny maxima, or toman display of single rials). 0 and [maxRial]
/// are always kept, even if their own labels happen to coincide.
///
/// [maxRial] must be positive (callers show an empty state otherwise).
List<int> financeYTicks({
  required int maxRial,
  required String Function(int rial) format,
}) {
  assert(maxRial > 0, 'financeYTicks needs a positive maximum');
  final mid = maxRial ~/ 2;
  final midLabel = format(mid);
  final keepMid =
      mid > 0 &&
      mid < maxRial &&
      midLabel != format(0) &&
      midLabel != format(maxRial);
  return [0, if (keepMid) mid, maxRial];
}

/// Width of one bar in a grouped bar chart with [bucketCount] buckets:
/// `budget / bucketCount`, clamped to [minWidth]..[maxWidth] ([minWidth] wins
/// if the two conflict). Few buckets keep the design width; many buckets (a
/// long custom range) shrink the bars instead of overlapping them.
///
/// [budget] is the total width available to one *series* across all buckets,
/// i.e. the formula divides by [bucketCount] only. A caller that draws several
/// rods per bucket group must divide its per-group budget by the rods per
/// group itself before calling.
double chartBarRodWidth(
  int bucketCount, {
  required double maxWidth,
  required double budget,
  double minWidth = 1.5,
}) {
  if (bucketCount <= 0) return maxWidth;
  return math.max(minWidth, math.min(maxWidth, budget / bucketCount));
}
