import 'dart:async';

import '../../daily_logs/application/daily_log_controller.dart';
import '../../daily_logs/domain/daily_log_models.dart';
import '../../../core/date/day_key.dart';
import '../../farms/domain/farm_models.dart';
import '../../finance/data/finance_repository.dart';
import '../../finance/domain/finance_models.dart';
import '../../flocks/data/flock_repository.dart';
import '../../flocks/domain/flock_models.dart';
import '../../schedules/application/schedule_controller.dart';
import '../../schedules/data/schedule_repository.dart';
import '../../schedules/domain/schedule_models.dart';

final class DashboardState {
  const DashboardState({
    this.activeFlock,
    this.metrics,
    this.urgentSchedules = const [],
    this.financeSummary,
    this.backupRecommended = false,
    this.loggedToday = false,
  });

  final Flock? activeFlock;
  final FlockMetrics? metrics;
  final List<ScheduleItem> urgentSchedules;
  final FinanceSummary? financeSummary;
  final bool backupRecommended;
  final bool loggedToday;
}

final class DashboardController {
  const DashboardController({
    required this.flockRepository,
    required this.dailyLogController,
    required this.financeRepository,
    required this.scheduleRepository,
    this.scheduleController,
  });

  final FlockRepository flockRepository;
  final DailyLogController dailyLogController;
  final FinanceRepository financeRepository;
  final ScheduleRepository scheduleRepository;
  final ScheduleController? scheduleController;

  /// Composes four underlying Drift `.watch()` streams — *which flock is
  /// active*, plus that flock's metrics, finance summary and active schedules
  /// — into a single [DashboardState] stream that re-emits whenever any of
  /// them changes.
  ///
  /// `flockRepository.watchActive()` is the outer/primary subscription: the
  /// active flock is a live value, not a snapshot taken once at subscribe
  /// time, so completing a flock or creating a new one is reflected without
  /// the screen re-subscribing. Whenever it emits a *different* flock (by id,
  /// including the `null ↔ flock` transitions) the three inner subscriptions
  /// are torn down and re-subscribed against the new flock; a re-emission of
  /// the *same* flock id only refreshes the cached [Flock] and re-emits, so
  /// the inner streams are not needlessly restarted.
  ///
  /// Each inner source's latest value is cached; a new [DashboardState] is
  /// emitted every time one pushes, but only after all three have produced
  /// their initial value, so every emission for a given flock is a complete
  /// snapshot (never a half-populated one). When no flock is active the
  /// stream emits `const DashboardState()` and **stays open** — "no active
  /// flock right now" is not a terminal state. All subscriptions are torn
  /// down via [StreamController.onCancel] when the listener goes away.
  ///
  /// With [farmId] the outer subscription is that farm's active flock
  /// (`watchActiveFor`), so a farm only ever sees its own flock, logs and
  /// schedules. Drift invalidates streams per table, so a write for another
  /// farm may re-emit an identical state; consumers compare content.
  Stream<DashboardState> watchDashboard({
    // TRANSITIONAL(multi-farm): removed in Task 6 — `required`; null keeps the
    // single-farm `watchActive()` behaviour.
    FarmId? farmId,
    DateTime Function()? now,
    Stream<DateTime>? dayChanges,
  }) {
    var currentDay = utcDayKey((now ?? DateTime.now)());
    var logs = <DailyLog>[];
    StreamSubscription<DateTime>? daySubscription;
    StreamSubscription<Flock?>? flockSubscription;
    var innerSubscriptions = <StreamSubscription<void>>[];
    late final StreamController<DashboardState> controller;
    var disposed = false;

    // Bumped on every outer emission that actually swaps the flock. Captured
    // before each `await` and re-checked after it, and captured by every
    // inner listener, so a resubscribe that is still in flight cannot be
    // raced by a newer one and a stale inner callback cannot overwrite
    // fresher data. Same bail-out-after-await idiom as the `disposed` flag.
    var generation = 0;
    var receivedFirstFlock = false;

    Flock? activeFlock;
    FlockMetrics? metrics;
    FinanceSummary? financeSummary;
    var schedules = const <ScheduleItem>[];
    var flockReady = false;
    var metricsReady = false;
    var financeReady = false;
    var schedulesReady = false;

    void emit() {
      if (controller.isClosed || disposed) return;
      if (!flockReady || !metricsReady || !financeReady || !schedulesReady) {
        return;
      }
      controller.add(
        DashboardState(
          activeFlock: activeFlock,
          metrics: metrics,
          loggedToday: logs.any((log) => utcDayKey(log.date) == currentDay),
          financeSummary: financeSummary,
          urgentSchedules: schedules,
        ),
      );
    }

    void subscribeInner(Flock flock, int forGeneration) {
      innerSubscriptions.add(
        dailyLogController
            .watchLogs(flock.id)
            .listen(
              (value) {
                if (disposed || generation != forGeneration) return;
                logs = value;
                metrics = dailyLogController.metricsForLogs(
                  value,
                  flock.initialBirds,
                );
                metricsReady = true;
                emit();
              },
              onError: (Object error, StackTrace stack) {
                if (disposed || generation != forGeneration) return;
                metricsReady = false;
                controller.addError(error, stack);
              },
            ),
      );
      innerSubscriptions.add(
        financeRepository
            .watchSummary(flock.id)
            .listen(
              (value) {
                if (disposed || generation != forGeneration) return;
                financeSummary = value;
                financeReady = true;
                emit();
              },
              onError: (Object error, StackTrace stack) {
                if (disposed || generation != forGeneration) return;
                financeReady = false;
                controller.addError(error, stack);
              },
            ),
      );
      innerSubscriptions.add(
        scheduleRepository
            .watchActive(flock.id)
            .listen(
              (value) {
                if (disposed || generation != forGeneration) return;
                schedules = value;
                schedulesReady = true;
                emit();
              },
              onError: (Object error, StackTrace stack) {
                if (disposed || generation != forGeneration) return;
                schedulesReady = false;
                controller.addError(error, stack);
              },
            ),
      );
    }

    Future<void> onActiveFlockChanged(Flock? flock) async {
      flockReady = true;
      if (disposed || controller.isClosed) return;
      // Comparing ids covers the null transitions too (`null == FlockId` and
      // `FlockId == null` are both false), so only the very first emission
      // needs the extra flag to avoid being mistaken for "unchanged null".
      final previousFlock = activeFlock;
      final sameFlock = receivedFirstFlock && previousFlock?.id == flock?.id;
      // watchMetrics is called with `flock.initialBirds` below, so a
      // same-flock edit that changes it (correcting a miscount) must still
      // restart the metrics subscription — the fast path below only covers
      // edits (e.g. arrival date) that no inner stream is built from.
      final sameInitialBirds =
          previousFlock?.initialBirds == flock?.initialBirds;
      receivedFirstFlock = true;
      activeFlock = flock;
      if (sameFlock && sameInitialBirds) {
        // Same cycle, an edited row that no inner stream depends on: refresh
        // the cached flock and re-emit without restarting the three inner
        // streams.
        emit();
        return;
      }

      final thisGeneration = ++generation;
      final stale = innerSubscriptions;
      innerSubscriptions = <StreamSubscription<void>>[];
      metrics = null;
      logs = [];
      financeSummary = null;
      schedules = const <ScheduleItem>[];
      metricsReady = false;
      financeReady = false;
      schedulesReady = false;
      for (final subscription in stale) {
        await subscription.cancel();
      }
      // A newer flock (or a cancel) may have arrived while the cancellations
      // above were in flight; that newer run owns the state from here on.
      if (disposed || controller.isClosed || generation != thisGeneration) {
        return;
      }

      if (flock == null) {
        controller.add(const DashboardState());
        return;
      }
      subscribeInner(flock, thisGeneration);
    }

    controller = StreamController<DashboardState>(
      onListen: () {
        daySubscription = dayChanges?.listen((day) {
          currentDay = utcDayKey(day);
          emit();
        }, onError: controller.addError);
        void addError(Object error, StackTrace stackTrace) {
          flockReady = false;
          if (!controller.isClosed) controller.addError(error, stackTrace);
        }

        try {
          final activeFlocks = farmId == null
              ? flockRepository.watchActive()
              : flockRepository.watchActiveFor(farmId);
          flockSubscription = activeFlocks.listen(
            (flock) => onActiveFlockChanged(flock).catchError(addError),
            onError: addError,
          );
        } catch (error, stackTrace) {
          addError(error, stackTrace);
        }
      },
      onCancel: () async {
        // Set before the cancellations so an `onActiveFlockChanged` still
        // suspended at its own `await` bails out at the `disposed` guard
        // instead of subscribing into a controller nobody is listening to.
        disposed = true;
        await daySubscription?.cancel();
        await flockSubscription?.cancel();
        for (final subscription in innerSubscriptions) {
          await subscription.cancel();
        }
      },
    );

    return controller.stream;
  }
}
