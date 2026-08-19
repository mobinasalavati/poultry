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
}
