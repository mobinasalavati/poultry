import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/features/flocks/domain/flock_calculations.dart';

void main() {
  test('live birds subtract cumulative mortality', () {
    expect(
      liveBirds(initialBirds: 1000, mortalityCounts: [2, 3, 5]),
      990,
    );
  });

  test('live birds never becomes negative', () {
    expect(liveBirds(initialBirds: 10, mortalityCounts: [15]), 0);
  });

  test('does not calculate FCR without positive live-weight gain', () {
    expect(fcr(totalFeedKg: 1000, liveWeightGainKg: null), isNull);
    expect(fcr(totalFeedKg: 1000, liveWeightGainKg: 0), isNull);
  });

  test('calculates FCR when live-weight gain is positive', () {
    expect(fcr(totalFeedKg: 1000, liveWeightGainKg: 500), 2);
  });

  test('calculates cost per kilogram when sold kg is positive', () {
    expect(
      costPerKg(totalExpensesRial: 1000000, soldKg: 500),
      2000,
    );
  });

  test('does not calculate cost per kilogram without positive sold kg', () {
    expect(costPerKg(totalExpensesRial: 1000000, soldKg: 0), isNull);
    expect(costPerKg(totalExpensesRial: 1000000, soldKg: null), isNull);
    expect(costPerKg(totalExpensesRial: 1000000, soldKg: -10), isNull);
  });

  test('calculates cost per bird when sold birds is positive', () {
    expect(
      costPerBird(totalExpensesRial: 1000000, soldBirds: 500),
      2000,
    );
  });

  test('does not calculate cost per bird without positive sold birds', () {
    expect(costPerBird(totalExpensesRial: 1000000, soldBirds: 0), isNull);
    expect(costPerBird(totalExpensesRial: 1000000, soldBirds: -10), isNull);
  });
}
