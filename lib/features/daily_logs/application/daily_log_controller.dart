import '../../flocks/domain/flock_calculations.dart';
import '../../flocks/domain/flock_models.dart';
import '../data/daily_log_repository.dart';
import '../domain/daily_log_models.dart';
import '../domain/daily_log_validators.dart';

final class DailyLogController {
  const DailyLogController(this.repository);

  final DailyLogRepository repository;

  Future<void> saveDailyLog({
    required int currentLiveBirds,
    required DailyLogDraft draft,
  }) async {
    final validation = validateDailyLog(
      currentLiveBirds: currentLiveBirds,
      draft: draft,
    );
    if (!validation.isValid) {
      throw ArgumentError(validation.errors.join(', '));
    }
    await repository.upsert(draft);
  }

  Stream<FlockMetrics> watchMetrics({
    required FlockId flockId,
    required int initialBirds,
  }) {
    return repository.watch(flockId).map((logs) {
      final feedKg = logs.fold<double>(0, (total, log) => total + log.feedKg);
      final liveWeightGainKg = logs.fold<double>(
        0,
        (total, log) => total + (log.liveWeightGainKg ?? 0),
      );
      return calculateFlockMetrics(
        initialBirds: initialBirds,
        mortalityCounts: logs.map((log) => log.mortalityCount),
        totalFeedKg: feedKg,
        liveWeightGainKg: liveWeightGainKg > 0 ? liveWeightGainKg : null,
      );
    });
  }
}
