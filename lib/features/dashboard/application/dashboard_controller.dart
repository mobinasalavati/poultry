import '../../daily_logs/application/daily_log_controller.dart';
import '../../finance/data/finance_repository.dart';
import '../../finance/domain/finance_models.dart';
import '../../flocks/data/flock_repository.dart';
import '../../flocks/domain/flock_models.dart';
import '../../schedules/data/schedule_repository.dart';
import '../../schedules/domain/schedule_models.dart';

final class DashboardState {
  const DashboardState({
    this.activeFlock,
    this.metrics,
    this.urgentSchedules = const [],
    this.financeSummary,
    this.backupRecommended = false,
  });

  final Flock? activeFlock;
  final FlockMetrics? metrics;
  final List<ScheduleItem> urgentSchedules;
  final FinanceSummary? financeSummary;
  final bool backupRecommended;
}

final class DashboardController {
  const DashboardController({
    required this.flockRepository,
    required this.dailyLogController,
    required this.financeRepository,
    required this.scheduleRepository,
  });

  final FlockRepository flockRepository;
  final DailyLogController dailyLogController;
  final FinanceRepository financeRepository;
  final ScheduleRepository scheduleRepository;

  Stream<DashboardState> watchDashboard() async* {
    final activeFlock = await flockRepository.active();
    if (activeFlock == null) {
      yield const DashboardState();
      return;
    }

    final metrics = await dailyLogController
        .watchMetrics(
          flockId: activeFlock.id,
          initialBirds: activeFlock.initialBirds,
        )
        .first;
    final financeSummary = await financeRepository
        .watchSummary(activeFlock.id)
        .first;
    final schedules = await scheduleRepository
        .watchActive(activeFlock.id)
        .first;

    yield DashboardState(
      activeFlock: activeFlock,
      metrics: metrics,
      financeSummary: financeSummary,
      urgentSchedules: schedules,
    );
  }
}
