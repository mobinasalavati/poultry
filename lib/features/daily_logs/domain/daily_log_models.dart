import '../../flocks/domain/flock_models.dart';

final class DailyLogDraft {
  const DailyLogDraft({
    this.flockId,
    this.date,
    required this.mortalityCount,
    required this.feedKg,
    required this.waterLiters,
    this.temperatureCelsius,
    this.liveWeightGainKg,
  });

  final FlockId? flockId;
  final DateTime? date;
  final int mortalityCount;
  final double feedKg;
  final double waterLiters;
  final double? temperatureCelsius;
  final double? liveWeightGainKg;
}

final class DailyLog {
  const DailyLog({
    required this.flockId,
    required this.date,
    required this.mortalityCount,
    required this.feedKg,
    required this.waterLiters,
    this.temperatureCelsius,
    this.liveWeightGainKg,
  });

  final FlockId flockId;
  final DateTime date;
  final int mortalityCount;
  final double feedKg;
  final double waterLiters;
  final double? temperatureCelsius;
  final double? liveWeightGainKg;

  @override
  bool operator ==(Object other) =>
      other is DailyLog &&
      other.flockId == flockId &&
      other.date == date &&
      other.mortalityCount == mortalityCount &&
      other.feedKg == feedKg &&
      other.waterLiters == waterLiters &&
      other.temperatureCelsius == temperatureCelsius &&
      other.liveWeightGainKg == liveWeightGainKg;

  @override
  int get hashCode => Object.hash(
        flockId,
        date,
        mortalityCount,
        feedKg,
        waterLiters,
        temperatureCelsius,
        liveWeightGainKg,
      );
}
