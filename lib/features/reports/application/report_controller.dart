import 'dart:async';

import '../../daily_logs/data/daily_log_repository.dart';
import '../../daily_logs/domain/daily_log_models.dart';
import '../../finance/data/finance_repository.dart';
import '../../finance/domain/finance_models.dart';
import '../../flocks/data/flock_repository.dart';
import '../../flocks/domain/flock_calculations.dart';
import '../../flocks/domain/flock_models.dart';
import '../domain/report_models.dart';

final class ReportController {
  const ReportController({
    required this.flockRepository,
    required this.dailyLogRepository,
    required this.financeRepository,
  });

  final FlockRepository flockRepository;
  final DailyLogRepository dailyLogRepository;
  final FinanceRepository financeRepository;

  /// Composes the flock's daily-log stream and its period-scoped finance
  /// summary stream into a single [ReportState] stream that re-emits whenever
  /// *either* source changes — so the reports screen stays live for both a
  /// daily-log write and a finance-only write while it is on screen.
  ///
  /// Each source is subscribed once and its latest value cached; a new
  /// [ReportState] is emitted every time a source pushes, but only after both
  /// have produced their initial value, so the first emission is a complete
  /// snapshot (never a half-populated one). Consecutive identical states are
  /// collapsed with [Stream.distinct] (see [ReportState.==]). The subscriptions
  /// are torn down via [StreamController.onCancel] when the listener goes away.
  ///
  /// The reporting [ReportRange] is computed once, from `now` sampled at
  /// subscribe time; changing the period re-subscribes with a fresh `now`.
  Stream<ReportState> watchReport({
    ReportPeriod period = ReportPeriod.monthly,
    DateTime? now,
    DateTime? customStart,
    DateTime? customEnd,
  }) {
    final range = ReportRange.forPeriod(
      period,
      now: now,
      customStart: customStart,
      customEnd: customEnd,
    );

    final subscriptions = <StreamSubscription<void>>[];
    late final StreamController<ReportState> controller;
    var disposed = false;

    Flock? flock;
    var logs = const <DailyLog>[];
    FinanceSummary? financeSummary;
    var logsReady = false;
    var financeReady = false;

    void emit() {
      if (controller.isClosed || disposed) return;
      if (!logsReady || !financeReady) return;
      final scoped = logs
          .where((log) => range.contains(log.date))
          .toList(growable: false);
      final totalFeedKg = scoped.fold<double>(0, (total, log) => total + log.feedKg);
      final liveWeightGainKg = scoped.fold<double>(
        0,
        (total, log) => total + (log.liveWeightGainKg ?? 0),
      );
      controller.add(
        ReportState(
          period: period,
          range: range,
          flock: flock,
          metrics: calculateFlockMetrics(
            initialBirds: flock!.initialBirds,
            mortalityCounts: scoped.map((log) => log.mortalityCount),
            totalFeedKg: totalFeedKg,
            liveWeightGainKg: liveWeightGainKg > 0 ? liveWeightGainKg : null,
          ),
          dailyRecordCount: scoped.length,
          totalMortality: scoped.fold<int>(0, (total, log) => total + log.mortalityCount),
          totalFeedKg: totalFeedKg,
          totalWaterLiters: scoped.fold<double>(0, (total, log) => total + log.waterLiters),
          financeSummary: financeSummary,
        ),
      );
    }

    Future<void> start() async {
      flock = await flockRepository.active();
      // The listener may have cancelled during the `await` above, before any
      // subscription existed for `onCancel` to tear down. Bail out here so we
      // never subscribe the two Drift streams into a dead controller.
      if (disposed) return;
      if (flock == null) {
        if (!controller.isClosed) {
          controller.add(ReportState(period: period, range: range));
          await controller.close();
        }
        return;
      }

      subscriptions.add(
        dailyLogRepository.watch(flock!.id).listen(
          (value) {
            logs = value;
            logsReady = true;
            emit();
          },
          onError: controller.addError,
        ),
      );
      subscriptions.add(
        financeRepository
            .watchSummary(
              flock!.id,
              start: range.start,
              // ReportRange.end is exclusive; watchSummary's isBetweenValues is
              // inclusive, so step back one millisecond to keep the boundary
              // semantics identical to ReportRange.contains.
              end: range.end.subtract(const Duration(milliseconds: 1)),
            )
            .listen(
          (value) {
            financeSummary = value;
            financeReady = true;
            emit();
          },
          onError: controller.addError,
        ),
      );
    }

    controller = StreamController<ReportState>(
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
        // suspension point between that guard and adding both subscriptions,
        // so by the time it could add any, this flag is set.
        disposed = true;
        for (final subscription in subscriptions) {
          await subscription.cancel();
        }
      },
    );

    return controller.stream.distinct();
  }
}
