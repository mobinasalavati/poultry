import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/features/daily_logs/domain/daily_log_models.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';

void main() {
  group('DailyLog equality', () {
    test('two logs with identical field values are equal and hash equal', () {
      final a = DailyLog(
        flockId: const FlockId('flock-1'),
        date: DateTime.utc(2026, 1, 10),
        mortalityCount: 3,
        feedKg: 12.5,
        waterLiters: 20,
        temperatureCelsius: 24.5,
        liveWeightGainKg: 1.2,
      );
      final b = DailyLog(
        flockId: const FlockId('flock-1'),
        date: DateTime.utc(2026, 1, 10),
        mortalityCount: 3,
        feedKg: 12.5,
        waterLiters: 20,
        temperatureCelsius: 24.5,
        liveWeightGainKg: 1.2,
      );

      expect(a, b);
      expect(a.hashCode, b.hashCode);
    });

    test('logs with nullable fields left unset are equal', () {
      final a = DailyLog(
        flockId: const FlockId('flock-1'),
        date: DateTime.utc(2026, 1, 10),
        mortalityCount: 0,
        feedKg: 10,
        waterLiters: 15,
      );
      final b = DailyLog(
        flockId: const FlockId('flock-1'),
        date: DateTime.utc(2026, 1, 10),
        mortalityCount: 0,
        feedKg: 10,
        waterLiters: 15,
      );

      expect(a, b);
      expect(a.hashCode, b.hashCode);
    });

    test('a difference in any single field makes logs unequal', () {
      final base = DailyLog(
        flockId: const FlockId('flock-1'),
        date: DateTime.utc(2026, 1, 10),
        mortalityCount: 3,
        feedKg: 12.5,
        waterLiters: 20,
        temperatureCelsius: 24.5,
        liveWeightGainKg: 1.2,
      );

      expect(
        base,
        isNot(
          DailyLog(
            flockId: const FlockId('flock-2'),
            date: base.date,
            mortalityCount: base.mortalityCount,
            feedKg: base.feedKg,
            waterLiters: base.waterLiters,
            temperatureCelsius: base.temperatureCelsius,
            liveWeightGainKg: base.liveWeightGainKg,
          ),
        ),
      );
      expect(
        base,
        isNot(
          DailyLog(
            flockId: base.flockId,
            date: DateTime.utc(2026, 1, 11),
            mortalityCount: base.mortalityCount,
            feedKg: base.feedKg,
            waterLiters: base.waterLiters,
            temperatureCelsius: base.temperatureCelsius,
            liveWeightGainKg: base.liveWeightGainKg,
          ),
        ),
      );
      expect(
        base,
        isNot(
          DailyLog(
            flockId: base.flockId,
            date: base.date,
            mortalityCount: 9,
            feedKg: base.feedKg,
            waterLiters: base.waterLiters,
            temperatureCelsius: base.temperatureCelsius,
            liveWeightGainKg: base.liveWeightGainKg,
          ),
        ),
      );
      expect(
        base,
        isNot(
          DailyLog(
            flockId: base.flockId,
            date: base.date,
            mortalityCount: base.mortalityCount,
            feedKg: 99,
            waterLiters: base.waterLiters,
            temperatureCelsius: base.temperatureCelsius,
            liveWeightGainKg: base.liveWeightGainKg,
          ),
        ),
      );
      expect(
        base,
        isNot(
          DailyLog(
            flockId: base.flockId,
            date: base.date,
            mortalityCount: base.mortalityCount,
            feedKg: base.feedKg,
            waterLiters: 99,
            temperatureCelsius: base.temperatureCelsius,
            liveWeightGainKg: base.liveWeightGainKg,
          ),
        ),
      );
      expect(
        base,
        isNot(
          DailyLog(
            flockId: base.flockId,
            date: base.date,
            mortalityCount: base.mortalityCount,
            feedKg: base.feedKg,
            waterLiters: base.waterLiters,
            temperatureCelsius: 30,
            liveWeightGainKg: base.liveWeightGainKg,
          ),
        ),
      );
      expect(
        base,
        isNot(
          DailyLog(
            flockId: base.flockId,
            date: base.date,
            mortalityCount: base.mortalityCount,
            feedKg: base.feedKg,
            waterLiters: base.waterLiters,
            temperatureCelsius: base.temperatureCelsius,
            liveWeightGainKg: 9,
          ),
        ),
      );
    });
  });
}
