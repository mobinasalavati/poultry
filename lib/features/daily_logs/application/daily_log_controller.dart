import '../../flocks/domain/flock_calculations.dart';
import '../../flocks/domain/flock_models.dart';
import '../data/daily_log_repository.dart';
import '../domain/daily_log_models.dart';
import '../domain/daily_log_validators.dart';

final class DailyLogController {
  const DailyLogController(this.repository);

  final DailyLogRepository repository;

  Future<DailyLog?> loadForDate(FlockId flockId, DateTime date) =>
      repository.forDate(flockId, date);

  Stream<List<DailyLog>> watchLogs(FlockId flockId) =>
      repository.watch(flockId);

  Future<void> saveDailyLog({
    required int currentLiveBirds,
    required DailyLogDraft draft,
  }) async {
    final existing = draft.flockId != null && draft.date != null
        ? await repository.forDate(draft.flockId!, draft.date!)
        : null;
    final validation = validateDailyLog(
      currentLiveBirds: currentLiveBirds + (existing?.mortalityCount ?? 0),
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
    return watchLogs(flockId).map((logs) => metricsForLogs(logs, initialBirds));
  }

  FlockMetrics metricsForLogs(List<DailyLog> logs, int initialBirds) {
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
  }
}
