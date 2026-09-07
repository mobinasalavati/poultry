import 'dart:math' as math;

import 'flock_models.dart';

int liveBirds({
  required int initialBirds,
  required Iterable<int> mortalityCounts,
}) {
  final cumulativeMortality = mortalityCounts.fold<int>(
    0,
    (total, count) => total + count,
  );
  return math.max(0, initialBirds - cumulativeMortality);
}

double? fcr({
  required double totalFeedKg,
  required double? liveWeightGainKg,
}) {
  if (totalFeedKg < 0 || liveWeightGainKg == null || liveWeightGainKg <= 0) {
    return null;
  }
  return totalFeedKg / liveWeightGainKg;
}

/// Cost per sold kilogram, or null when [soldKg] is missing or not positive.
double? costPerKg({required int totalExpensesRial, required double? soldKg}) {
  if (soldKg == null || soldKg <= 0) return null;
  return totalExpensesRial / soldKg;
}

/// Cost per sold bird, or null when [soldBirds] is not positive.
double? costPerBird({required int totalExpensesRial, required int soldBirds}) {
  if (soldBirds <= 0) return null;
  return totalExpensesRial / soldBirds;
}

FlockMetrics calculateFlockMetrics({
  required int initialBirds,
  required Iterable<int> mortalityCounts,
  required double totalFeedKg,
  required double? liveWeightGainKg,
}) {
  final mortality = mortalityCounts.fold<int>(
    0,
    (total, count) => total + count,
  );
  final birds = liveBirds(
    initialBirds: initialBirds,
    mortalityCounts: mortalityCounts,
  );

  return FlockMetrics(
    liveBirds: birds,
    cumulativeMortality: math.max(0, mortality),
    feedPerLiveBirdKg: birds > 0 ? totalFeedKg / birds : 0,
    fcr: fcr(
      totalFeedKg: totalFeedKg,
      liveWeightGainKg: liveWeightGainKg,
    ),
  );
}
