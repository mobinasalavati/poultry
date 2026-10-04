import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/features/reports/domain/report_chart_layout.dart';

void main() {
  group('mortalityYAxis', () {
    // headroom = ceil(max * 1.2); interval = ceil(headroom / 4);
    // ticks = 0, interval, 2*interval ... up to the first multiple >= headroom.
    final cases = <int, ({int interval, List<int> ticks})>{
      1: (interval: 1, ticks: [0, 1, 2]),
      2: (interval: 1, ticks: [0, 1, 2, 3]),
      3: (interval: 1, ticks: [0, 1, 2, 3, 4]),
      7: (interval: 3, ticks: [0, 3, 6, 9]),
      9: (interval: 3, ticks: [0, 3, 6, 9, 12]),
    };
    for (final entry in cases.entries) {
      test('max ${entry.key}', () {
        final axis = mortalityYAxis(entry.key);
        expect(axis.interval, entry.value.interval);
        expect(axis.ticks, entry.value.ticks);
        expect(axis.maxY, entry.value.ticks.last);
      });
    }

    test('a non-positive max falls back to a harmless 0..1 axis', () {
      expect(mortalityYAxis(0).ticks, [0, 1]);
      expect(mortalityYAxis(-5).ticks, [0, 1]);
    });

    test('invariants hold for every max up to 2000', () {
      for (var max = 1; max <= 2000; max++) {
        final axis = mortalityYAxis(max);
        expect(axis.ticks.first, 0, reason: 'max $max');
        expect(axis.ticks.last, greaterThanOrEqualTo(max), reason: 'max $max');
        expect(axis.ticks.length, lessThanOrEqualTo(5), reason: 'max $max');
        for (var i = 1; i < axis.ticks.length; i++) {
          expect(axis.ticks[i] - axis.ticks[i - 1], axis.interval);
        }
      }
    });
  });

  group('financeYTicks', () {
    String rial(int v) => '$v';
    String tomanLike(int v) => '${v ~/ 10}';

    test('keeps 0, the midpoint and the max when labels differ', () {
      expect(financeYTicks(maxRial: 100, format: tomanLike), [0, 50, 100]);
    });

    test('tiny maxima never repeat a label', () {
      // 1 rial: midpoint 0 would repeat the "0" label.
      expect(financeYTicks(maxRial: 1, format: rial), [0, 1]);
      // 2 rial: midpoint 1 is a distinct label.
      expect(financeYTicks(maxRial: 2, format: rial), [0, 1, 2]);
      // 15 rial displayed in toman: midpoint 7 -> "0", same as the zero tick.
      expect(financeYTicks(maxRial: 15, format: tomanLike), [0, 15]);
    });

    test('0 and the max are always kept, even if their labels coincide', () {
      // 4 rial in toman is "0" -> "0": nothing sensible to drop but the middle.
      expect(financeYTicks(maxRial: 4, format: tomanLike), [0, 4]);
    });
  });

  group('chartBarRodWidth', () {
    test('uses the maximum width while the budget allows', () {
      expect(chartBarRodWidth(1, maxWidth: 10, budget: 120), 10);
      expect(chartBarRodWidth(12, maxWidth: 10, budget: 120), 10);
    });

    test('shrinks proportionally past that', () {
      expect(chartBarRodWidth(24, maxWidth: 10, budget: 120), 5);
      expect(chartBarRodWidth(30, maxWidth: 6, budget: 180), 6);
      expect(chartBarRodWidth(60, maxWidth: 6, budget: 180), 3);
    });

    test('never goes below the minimum width', () {
      expect(chartBarRodWidth(500, maxWidth: 10, budget: 120), 1.5);
    });

    test('zero buckets returns the maximum width', () {
      expect(chartBarRodWidth(0, maxWidth: 10, budget: 120), 10);
    });
  });
}
