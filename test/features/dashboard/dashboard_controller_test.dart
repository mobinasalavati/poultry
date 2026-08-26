import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/database/app_database.dart';
import 'package:poultryfarm/features/dashboard/application/dashboard_controller.dart';
import 'package:poultryfarm/features/daily_logs/application/daily_log_controller.dart';
import 'package:poultryfarm/features/daily_logs/data/daily_log_repository.dart';
import 'package:poultryfarm/features/finance/data/finance_repository.dart';
import 'package:poultryfarm/features/flocks/data/flock_repository.dart';
import 'package:poultryfarm/features/schedules/data/schedule_repository.dart';
import 'package:poultryfarm/features/schedules/domain/schedule_models.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';

void main() {
  late AppDatabase database;
  late DashboardController controller;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    final flockRepository = DriftFlockRepository(database);
    controller = DashboardController(
      flockRepository: flockRepository,
      dailyLogController: DailyLogController(DriftDailyLogRepository(database)),
      financeRepository: DriftFinanceRepository(database),
      scheduleRepository: DriftScheduleRepository(database),
    );
  });

  tearDown(() => database.close());

  test('returns onboarding state when no flock is active', () async {
    final state = await controller.watchDashboard().first;

    expect(state.activeFlock, isNull);
    expect(state.metrics, isNull);
  });

  test('aggregates active flock state and pending schedules', () async {
    final flock = await DriftFlockRepository(database).create(
      FlockDraft(
        name: 'گله',
        initialBirds: 100,
        arrivalDate: DateTime.utc(2026, 1, 1),
      ),
    );
    await DriftScheduleRepository(database).save(
      ScheduleDraft(
        flockId: flock.id,
        kind: ScheduleKind.medication,
        title: 'واکسن',
        scheduledAt: DateTime.utc(2026, 1, 3),
      ),
    );

    final state = await controller.watchDashboard().first;

    expect(state.activeFlock?.id, flock.id);
    expect(state.metrics?.liveBirds, 100);
    expect(state.urgentSchedules, hasLength(1));
  });
}
