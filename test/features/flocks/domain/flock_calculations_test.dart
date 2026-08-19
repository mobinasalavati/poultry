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
}
