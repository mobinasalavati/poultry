import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/features/daily_logs/application/daily_log_controller.dart';
import 'package:poultryfarm/features/daily_logs/data/daily_log_repository.dart';
import 'package:poultryfarm/features/daily_logs/domain/daily_log_models.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';

void main() {
  test(
    'editing restores previous mortality to the available live count',
    () async {
      final repository = _FakeDailyLogRepository(
        logs: [
          DailyLog(
            flockId: const FlockId('flock-1'),
            date: DateTime.utc(2026, 1, 2),
            mortalityCount: 8,
            feedKg: 10,
            waterLiters: 20,
          ),
        ],
      );
      final controller = DailyLogController(repository);
      DailyLogDraft draft(int mortality) => DailyLogDraft(
        flockId: const FlockId('flock-1'),
        date: DateTime.utc(2026, 1, 2),
        mortalityCount: mortality,
        feedKg: 10,
        waterLiters: 20,
      );
      await controller.saveDailyLog(currentLiveBirds: 2, draft: draft(9));
      expect(repository.saved!.mortalityCount, 9);
      await expectLater(
        controller.saveDailyLog(currentLiveBirds: 2, draft: draft(11)),
        throwsArgumentError,
      );
    },
  );
  test('saves a valid daily log through the repository', () async {
    final repository = _FakeDailyLogRepository();
    final controller = DailyLogController(repository);
    final draft = DailyLogDraft(
      flockId: FlockId('flock-1'),
      date: DateTime.utc(2026, 1, 2),
      mortalityCount: 2,
      feedKg: 10,
      waterLiters: 20,
    );

    await controller.saveDailyLog(currentLiveBirds: 100, draft: draft);

    expect(repository.saved, same(draft));
  });

  test('rejects mortality greater than current live birds', () async {
    final controller = DailyLogController(_FakeDailyLogRepository());

    expect(
      () => controller.saveDailyLog(
        currentLiveBirds: 10,
        draft: DailyLogDraft(
          flockId: FlockId('flock-1'),
          date: DateTime.utc(2026, 1, 2),
          mortalityCount: 11,
          feedKg: 1,
          waterLiters: 1,
        ),
      ),
      throwsArgumentError,
    );
  });

  test('refreshes derived metrics from persisted daily logs', () async {
    final repository = _FakeDailyLogRepository(
      logs: [
        DailyLog(
          flockId: FlockId('flock-1'),
          date: DateTime.utc(2026, 1, 2),
          mortalityCount: 2,
          feedKg: 10,
          waterLiters: 20,
          liveWeightGainKg: 5,
        ),
      ],
    );
    final controller = DailyLogController(repository);

    final metrics = await controller
        .watchMetrics(flockId: const FlockId('flock-1'), initialBirds: 100)
        .first;

    expect(metrics.liveBirds, 98);
    expect(metrics.cumulativeMortality, 2);
    expect(metrics.fcr, 2);
  });
}

final class _FakeDailyLogRepository implements DailyLogRepository {
  _FakeDailyLogRepository({this.logs = const []});

  final List<DailyLog> logs;
  DailyLogDraft? saved;

  @override
  Future<DailyLog?> forDate(FlockId flockId, DateTime date) async {
    for (final log in logs) {
      if (log.flockId == flockId && log.date == date) return log;
    }
    return null;
  }

  @override
  Future<void> upsert(DailyLogDraft draft) async => saved = draft;

  @override
  Stream<List<DailyLog>> watch(
    FlockId flockId, {
    DateTime? start,
    DateTime? end,
  }) => Stream.value(logs);
}
