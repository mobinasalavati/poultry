import 'dart:async';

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

  /// Composes the three underlying Drift `.watch()` streams (flock metrics,
  /// finance summary, active schedules) into a single [DashboardState] stream
  /// that re-emits whenever *any* of them changes.
  ///
  /// Each source is subscribed once and its latest value cached; a new
  /// [DashboardState] is emitted every time a source pushes, but only after
  /// all three have produced their initial value, so the first emission is a
  /// complete snapshot (never a half-populated one). The subscriptions are
  /// torn down via [StreamController.onCancel] when the listener goes away.
  Stream<DashboardState> watchDashboard() {
    final subscriptions = <StreamSubscription<void>>[];
    late final StreamController<DashboardState> controller;
    var disposed = false;

    Flock? activeFlock;
    FlockMetrics? metrics;
    FinanceSummary? financeSummary;
    var schedules = const <ScheduleItem>[];
    var metricsReady = false;
    var financeReady = false;
    var schedulesReady = false;

    void emit() {
      if (controller.isClosed || disposed) return;
      if (!metricsReady || !financeReady || !schedulesReady) return;
      controller.add(
        DashboardState(
          activeFlock: activeFlock,
          metrics: metrics,
          financeSummary: financeSummary,
          urgentSchedules: schedules,
        ),
      );
    }

    Future<void> start() async {
      activeFlock = await flockRepository.active();
      // The listener may have cancelled during the `await` above, before any
      // subscription existed for `onCancel` to tear down. Bail out here so we
      // never subscribe the three Drift streams into a dead controller.
      if (disposed) return;
      if (activeFlock == null) {
        if (!controller.isClosed) {
          controller.add(const DashboardState());
          await controller.close();
        }
        return;
      }

      subscriptions.add(
        dailyLogController
            .watchMetrics(
              flockId: activeFlock!.id,
              initialBirds: activeFlock!.initialBirds,
            )
            .listen(
          (value) {
            metrics = value;
            metricsReady = true;
            emit();
          },
          onError: controller.addError,
        ),
      );
      subscriptions.add(
        financeRepository.watchSummary(activeFlock!.id).listen(
          (value) {
            financeSummary = value;
            financeReady = true;
            emit();
          },
          onError: controller.addError,
        ),
      );
      subscriptions.add(
        scheduleRepository.watchActive(activeFlock!.id).listen(
          (value) {
            schedules = value;
            schedulesReady = true;
            emit();
          },
          onError: controller.addError,
        ),
      );
    }

    controller = StreamController<DashboardState>(
      onListen: () {
        start().catchError(
          (Object error, StackTrace stackTrace) {
            if (!controller.isClosed) controller.addError(error, stackTrace);
          },
        );
      },
      onCancel: () async {
        // Set before the loop so a `start()` still suspended at its own
        // `await` bails out at the `disposed` guard instead of subscribing
        // into a controller nobody is listening to. `start()` has no
        // suspension point between that guard and adding all three
        // subscriptions, so by the time it could add any, this flag is set.
        disposed = true;
        for (final subscription in subscriptions) {
          await subscription.cancel();
        }
      },
    );

    return controller.stream;
  }
}
