import 'dart:async';
import 'dart:math' as math;

import '../../daily_logs/data/daily_log_repository.dart';
import '../../daily_logs/domain/daily_log_models.dart';
import '../../farms/data/farm_repository.dart';
import '../../finance/data/finance_repository.dart';
import '../../../core/money/money.dart';
import '../../finance/domain/finance_models.dart';
import '../../flocks/data/flock_repository.dart';
import '../../flocks/domain/flock_calculations.dart';
import '../../flocks/domain/flock_models.dart';
import '../../sales/data/stock_repository.dart';
import '../../sales/domain/stock_timeline.dart';
import '../data/all_farms_report_source.dart';
import '../domain/report_chart_data.dart';
import '../domain/report_event_models.dart';
import '../domain/report_financial_calculations.dart';
import '../domain/report_financial_models.dart';
import '../domain/report_karnameh_calculations.dart';
import '../domain/report_models.dart';

final class ReportController {
  const ReportController({
    required this.flockRepository,
    required this.dailyLogRepository,
    required this.financeRepository,
    required this.farmRepository,
    required this.allFarmsSource,
    required this.stockRepository,
    this.clock,
  });

  /// Supplies the cycle's sold birds for the live-bird line.
  final StockRepository stockRepository;
  final FlockRepository flockRepository;
  final DailyLogRepository dailyLogRepository;
  final FinanceRepository financeRepository;
  final FarmRepository farmRepository;
  final AllFarmsReportSource allFarmsSource;

  /// "Today" for the balance date; null means [DateTime.now]. Never derived
  /// from the screen's anchor day, which for an earlier month is that month's
  /// first day.
  final DateTime Function()? clock;

  /// Composes *which flock is active* with that flock's daily-log stream and
  /// its period-scoped finance summary stream into a single [ReportState]
  /// stream that re-emits whenever any of them changes — so the reports
  /// screen stays live for a daily-log write, a finance-only write, and a
  /// change of active flock, all while it is on screen.
  ///
  /// The farm's `watchActiveFor` (or the cycle's `watchById`) is the outer/primary subscription: the
  /// reported flock is a live value, not a snapshot taken once at subscribe
  /// time, so completing a flock or creating a new one is reflected without
  /// the screen re-subscribing. Whenever it emits a *different* flock (by id,
  /// including the `null ↔ flock` transitions) the two inner subscriptions
  /// are torn down and re-subscribed against the new flock; a re-emission of
  /// the *same* flock id only refreshes the cached [Flock] and re-emits.
  ///
  /// Each inner source's latest value is cached; a new [ReportState] is
  /// emitted every time one pushes, but only after both have produced their
  /// initial value, so every emission for a given flock is a complete
  /// snapshot (never a half-populated one). When no flock is active the
  /// stream emits an empty [ReportState] and **stays open** — "no active
  /// flock right now" is not a terminal state. Consecutive identical states
  /// are collapsed with [Stream.distinct] (see [ReportState.==]). The
  /// subscriptions are torn down via [StreamController.onCancel] when the
  /// listener goes away.
  ///
  /// The reporting [ReportRange] is computed once, from `now` sampled at
  /// subscribe time; changing the period re-subscribes with a fresh `now`.
  ///
  /// [scope] picks what is reported:
  ///  * [FarmReportScope] without a flock id — that farm's active flock
  ///    (`watchActiveFor`); with one — that cycle (`watchById`), which must
  ///    belong to the farm or the stream errors with [ArgumentError].
  ///  * [AllFarmsReportScope] — every flock of every farm summed; `flock` and
  ///    `metrics` stay null and the summary is folded from the in-range
  ///    entries.
  Stream<ReportState> watchReport({
    required ReportScope scope,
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

    // Sampled once, beside the range (never taken from `now`).
    final today = (clock ?? DateTime.now)();

    final isAllFarms = scope is AllFarmsReportScope;
    StreamSubscription<Flock?>? flockSubscription;
    var innerSubscriptions = <StreamSubscription<void>>[];
    // The allocation and flock-farm streams are global, not per flock, so they
    // live outside the flock generation.
    final globalSubscriptions = <StreamSubscription<void>>[];
    late final StreamController<ReportState> controller;
    var disposed = false;

    // Bumped on every outer emission that actually swaps the flock. Captured
    // before each `await` and re-checked after it, and captured by every
    // inner listener, so a resubscribe that is still in flight cannot be
    // raced by a newer one and a stale inner callback cannot overwrite
    // fresher data. Same bail-out-after-await idiom as the `disposed` flag.
    var generation = 0;
    var receivedFirstFlock = false;

    Flock? flock;
    String? farmName;
    var logs = const <DailyLog>[];
    FinanceSummary? financeSummary;
    var financeEntries = const <FinancialEntry>[];
    var logsReady = false;
    var financeReady = false;
    var financeEntriesReady = false;
    var allocations = const <ReportAllocation>[];
    var flockFarms = const <ReportFlockFarm>[];
    var allocationsReady = false;
    var karnamehSales = const <ReportSale>[];
    var karnamehMedications = const <ReportMedicationDone>[];
    var karnamehCloseouts = const <ReportCloseout>[];
    var karnamehSalesReady = false;
    var karnamehMedicationsReady = false;
    var karnamehCloseoutsReady = false;
    // Only the all-farms report names farms.
    var flockFarmsReady = !isAllFarms;
    // Cycle-wide sold birds (live) and the legacy close-out snapshot (read
    // once per flock). The all-farms report has no flock, so both stay ready.
    var soldBirds = 0;
    int? closeoutSoldBirds;
    var soldReady = isAllFarms;
    var closeoutReady = isAllFarms;

    void emit() {
      if (controller.isClosed || disposed) return;
      if (!logsReady ||
          !financeReady ||
          !financeEntriesReady ||
          !allocationsReady ||
          !karnamehSalesReady ||
          !karnamehMedicationsReady ||
          !karnamehCloseoutsReady ||
          !flockFarmsReady ||
          !soldReady ||
          !closeoutReady) {
        return;
      }
      final scoped = logs
          .where((log) => range.contains(log.date))
          .toList(growable: false);
      final scopedFinanceEntries = financeEntries
          .where((entry) => range.contains(entry.entryDate))
          .toList(growable: false);
      final totalFeedKg = scoped.fold<double>(
        0,
        (total, log) => total + log.feedKg,
      );
      final liveWeightGainKg = scoped.fold<double>(
        0,
        (total, log) => total + (log.liveWeightGainKg ?? 0),
      );
      final reportedFlock = flock;
      final karnamehFlocks = isAllFarms
          ? flockFarms
          : [
              if (reportedFlock != null)
                ReportFlockFarm(
                  flockId: reportedFlock.id,
                  farmId: reportedFlock.farmId,
                  farmName: farmName ?? '',
                  arrivalDate: reportedFlock.arrivalDate,
                  initialBirds: reportedFlock.initialBirds,
                ),
            ];
      final summary = isAllFarms
          ? _summarize(scopedFinanceEntries)
          : financeSummary;
      controller.add(
        ReportState(
          period: period,
          range: range,
          flock: reportedFlock,
          // Birds are per flock, so the all-farms report has no metrics.
          metrics: reportedFlock == null
              ? null
              : calculateFlockMetrics(
                  initialBirds: reportedFlock.initialBirds,
                  mortalityCounts: scoped.map((log) => log.mortalityCount),
                  totalFeedKg: totalFeedKg,
                  liveWeightGainKg: liveWeightGainKg > 0
                      ? liveWeightGainKg
                      : null,
                ),
          liveBirds: reportedFlock == null
              ? null
              : math.max(
                  0,
                  reportedFlock.initialBirds -
                      logs.fold<int>(
                        0,
                        (total, log) => total + log.mortalityCount,
                      ) -
                      cycleSoldBirds(
                        salesBirds: soldBirds,
                        closeoutSoldBirds: closeoutSoldBirds,
                      ),
                ),
          farmName: farmName,
          isAllFarms: isAllFarms,
          dailyRecordCount: scoped.length,
          totalMortality: scoped.fold<int>(
            0,
            (total, log) => total + log.mortalityCount,
          ),
          totalFeedKg: totalFeedKg,
          totalWaterLiters: scoped.fold<double>(
            0,
            (total, log) => total + log.waterLiters,
          ),
          financeSummary: summary,
          financeEntries: scopedFinanceEntries,
          dailyLogs: scoped,
          financials: buildReportFinancials(
            entries: financeEntries,
            allocations: allocations,
            range: range,
            unit: bucketUnitFor(period),
            asOf: reportAsOf(range, today),
            flockFarms: isAllFarms ? flockFarms : null,
          ),
          karnameh: buildReportKarnameh(
            flocks: karnamehFlocks,
            logs: logs,
            sales: karnamehSales,
            medications: karnamehMedications,
            closeouts: karnamehCloseouts,
            entries: financeEntries,
            recordedDays: scoped.length,
            range: range,
            unit: bucketUnitFor(period),
            today: today,
          ),
        ),
      );
    }

    void subscribeInner(Flock active, int forGeneration) {
      innerSubscriptions.add(
        dailyLogRepository.watch(active.id).listen((value) {
          if (disposed || generation != forGeneration) return;
          logs = value;
          logsReady = true;
          emit();
        }, onError: controller.addError),
      );
      innerSubscriptions.add(
        financeRepository
            .watchSummary(
              active.id,
              start: range.start,
              // ReportRange.end is exclusive; watchSummary's isBetweenValues is
              // inclusive, so step back one millisecond to keep the boundary
              // semantics identical to ReportRange.contains.
              end: range.end.subtract(const Duration(milliseconds: 1)),
            )
            .listen((value) {
              if (disposed || generation != forGeneration) return;
              financeSummary = value;
              financeReady = true;
              emit();
            }, onError: controller.addError),
      );
      innerSubscriptions.add(
        stockRepository.watchSoldBirds(active.id).listen((value) {
          if (disposed || generation != forGeneration) return;
          soldBirds = value;
          soldReady = true;
          emit();
        }, onError: controller.addError),
      );
      // A flock closed before sales existed has no sale rows; its close-out
      // snapshot is the only record of how many birds left.
      flockRepository
          .closeoutFor(active.id)
          .then((closeout) {
            if (disposed || generation != forGeneration) return;
            closeoutSoldBirds = closeout?.soldBirds;
            closeoutReady = true;
            emit();
          })
          .catchError((Object error, StackTrace stack) {
            if (disposed || generation != forGeneration) return;
            controller.addError(error, stack);
          });
      innerSubscriptions.add(
        financeRepository.watchEntries(active.id).listen((value) {
          if (disposed || generation != forGeneration) return;
          financeEntries = value;
          financeEntriesReady = true;
          emit();
        }, onError: controller.addError),
      );
    }

    void subscribeAllocations(AllFarmsReportSource source) {
      globalSubscriptions.add(
        source.watchAllocations().listen((value) {
          if (disposed) return;
          allocations = value;
          allocationsReady = true;
          emit();
        }, onError: controller.addError),
      );
    }

    void subscribeKarnamehSources(AllFarmsReportSource source) {
      globalSubscriptions.add(
        source.watchSales().listen((value) {
          if (disposed) return;
          karnamehSales = value;
          karnamehSalesReady = true;
          emit();
        }, onError: controller.addError),
      );
      globalSubscriptions.add(
        source.watchMedicationsDone().listen((value) {
          if (disposed) return;
          karnamehMedications = value;
          karnamehMedicationsReady = true;
          emit();
        }, onError: controller.addError),
      );
      globalSubscriptions.add(
        source.watchCloseouts().listen((value) {
          if (disposed) return;
          karnamehCloseouts = value;
          karnamehCloseoutsReady = true;
          emit();
        }, onError: controller.addError),
      );
    }

    void subscribeAllFarms(AllFarmsReportSource source) {
      // The summary is folded from the entries in `emit`, so there is no
      // separate summary stream to wait for.
      financeReady = true;
      innerSubscriptions.add(
        source.watchLogs().listen((value) {
          if (disposed) return;
          logs = value;
          logsReady = true;
          emit();
        }, onError: controller.addError),
      );
      innerSubscriptions.add(
        source.watchEntries().listen((value) {
          if (disposed) return;
          financeEntries = value;
          financeEntriesReady = true;
          emit();
        }, onError: controller.addError),
      );
      subscribeAllocations(source);
      subscribeKarnamehSources(source);
      globalSubscriptions.add(
        source.watchFlockFarms().listen((value) {
          if (disposed) return;
          flockFarms = value;
          flockFarmsReady = true;
          emit();
        }, onError: controller.addError),
      );
    }

    Future<void> onActiveFlockChanged(Flock? active) async {
      if (disposed || controller.isClosed) return;
      if (scope is FarmReportScope &&
          active != null &&
          active.farmId != scope.farmId) {
        throw ArgumentError.value(
          scope.flockId?.value,
          'flockId',
          'does not belong to farm ${scope.farmId.value}',
        );
      }
      // Comparing ids covers the null transitions too (`null == FlockId` and
      // `FlockId == null` are both false), so only the very first emission
      // needs the extra flag to avoid being mistaken for "unchanged null".
      final sameFlock = receivedFirstFlock && flock?.id == active?.id;
      receivedFirstFlock = true;
      flock = active;
      if (sameFlock) {
        // Same cycle, possibly an edited row: refresh the cached flock and
        // re-emit without restarting the two inner streams.
        emit();
        return;
      }

      final thisGeneration = ++generation;
      final stale = innerSubscriptions;
      innerSubscriptions = <StreamSubscription<void>>[];
      logs = const <DailyLog>[];
      financeSummary = null;
      financeEntries = const <FinancialEntry>[];
      logsReady = false;
      financeReady = false;
      financeEntriesReady = false;
      soldBirds = 0;
      closeoutSoldBirds = null;
      soldReady = false;
      closeoutReady = false;
      for (final subscription in stale) {
        await subscription.cancel();
      }
      // A newer flock (or a cancel) may have arrived while the cancellations
      // above were in flight; that newer run owns the state from here on.
      if (disposed || controller.isClosed || generation != thisGeneration) {
        return;
      }

      if (active == null) {
        controller.add(
          ReportState(period: period, range: range, farmName: farmName),
        );
        return;
      }
      subscribeInner(active, thisGeneration);
    }

    controller = StreamController<ReportState>(
      onListen: () {
        void addError(Object error, StackTrace stackTrace) {
          if (!controller.isClosed) controller.addError(error, stackTrace);
        }

        void followFlocks(Stream<Flock?> flocks) {
          flockSubscription = flocks.listen(
            (active) => onActiveFlockChanged(active).catchError(addError),
            onError: addError,
          );
        }

        Future<void> start() async {
          switch (scope) {
            case AllFarmsReportScope():
              subscribeAllFarms(allFarmsSource);
            case FarmReportScope(:final farmId, :final flockId):
              farmName = (await farmRepository.byId(farmId))?.name;
              if (disposed) return;
              subscribeAllocations(allFarmsSource);
              subscribeKarnamehSources(allFarmsSource);
              followFlocks(
                flockId == null
                    ? flockRepository.watchActiveFor(farmId)
                    : flockRepository.watchById(flockId),
              );
          }
        }

        // Everything before the first `await` runs synchronously, so the
        // all-farms path subscribes synchronously.
        start().catchError(addError);
      },
      onCancel: () async {
        // Set before the cancellations so an `onActiveFlockChanged` still
        // suspended at its own `await` bails out at the `disposed` guard
        // instead of subscribing into a controller nobody is listening to.
        disposed = true;
        await flockSubscription?.cancel();
        for (final subscription in innerSubscriptions) {
          await subscription.cancel();
        }
        for (final subscription in globalSubscriptions) {
          await subscription.cancel();
        }
      },
    );

    return controller.stream.distinct();
  }

  FinanceSummary _summarize(List<FinancialEntry> entries) {
    var income = 0;
    var expenses = 0;
    for (final entry in entries) {
      switch (entry.direction) {
        case FinanceDirection.income:
          income += entry.amount.value;
        case FinanceDirection.expense:
          expenses += entry.amount.value;
      }
    }
    return FinanceSummary(
      totalExpenses: MoneyRial(expenses),
      totalIncome: MoneyRial(income),
    );
  }
}
