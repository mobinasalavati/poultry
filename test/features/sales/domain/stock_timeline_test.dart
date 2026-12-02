import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/features/sales/domain/stock_timeline.dart';

DateTime day(int d) => DateTime.utc(2026, 12, d);

void main() {
  group('firstNegativeStockDay', () {
    test('no events is fine', () {
      expect(
        firstNegativeStockDay(
          initialBirds: 100,
          mortalityByDay: const {},
          soldByDay: const {},
        ),
        isNull,
      );
    });

    test('a day on which mortality plus sales exceed stock is reported even '
        'when each fits alone', () {
      expect(
        firstNegativeStockDay(
          initialBirds: 100,
          mortalityByDay: {day(5): 5},
          soldByDay: {day(5): 96},
        ),
        day(5),
      );
    });

    test('ending exactly at zero is allowed', () {
      expect(
        firstNegativeStockDay(
          initialBirds: 100,
          mortalityByDay: {day(2): 10},
          soldByDay: {day(5): 90},
        ),
        isNull,
      );
    });

    test('an early change makes a later day negative', () {
      expect(
        firstNegativeStockDay(
          initialBirds: 100,
          mortalityByDay: {day(1): 50},
          soldByDay: {day(3): 60},
        ),
        day(3),
      );
    });

    test('a sale on the arrival day is allowed', () {
      expect(
        firstNegativeStockDay(
          initialBirds: 100,
          mortalityByDay: const {},
          soldByDay: {day(1): 100},
        ),
        isNull,
      );
    });

    test('the earliest negative day wins', () {
      expect(
        firstNegativeStockDay(
          initialBirds: 10,
          mortalityByDay: {day(4): 20},
          soldByDay: {day(2): 11},
        ),
        day(2),
      );
    });
  });

  group('cycleSoldBirds', () {
    test('sales win when there are any', () {
      expect(cycleSoldBirds(salesBirds: 70, closeoutSoldBirds: 90), 70);
    });

    test('a legacy closed flock falls back to its closeout', () {
      expect(cycleSoldBirds(salesBirds: 0, closeoutSoldBirds: 90), 90);
    });

    test('nothing sold is zero', () {
      expect(cycleSoldBirds(salesBirds: 0, closeoutSoldBirds: null), 0);
    });
  });
}
