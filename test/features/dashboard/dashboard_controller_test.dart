import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/database/app_database.dart' show AppDatabase;
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/features/dashboard/application/dashboard_controller.dart';
import 'package:poultryfarm/features/sales/data/sales_repository.dart';
import 'package:poultryfarm/features/sales/data/stock_repository.dart';
import 'package:poultryfarm/features/sales/domain/sale_models.dart';
import 'package:poultryfarm/features/daily_logs/application/daily_log_controller.dart';
import 'package:poultryfarm/features/daily_logs/data/daily_log_repository.dart';
import 'package:poultryfarm/features/daily_logs/domain/daily_log_models.dart';
import 'package:poultryfarm/features/finance/data/finance_repository.dart';
import 'package:poultryfarm/features/finance/data/counterparty_repository.dart';
import 'package:poultryfarm/features/finance/data/settlement_repository.dart';
import 'package:poultryfarm/features/flocks/data/flock_repository.dart';
import 'package:poultryfarm/features/schedules/data/schedule_repository.dart';
import 'package:poultryfarm/features/schedules/domain/schedule_models.dart';
import 'package:poultryfarm/features/farms/domain/farm_models.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';
import '../../support/database.dart' show seedFarm;

const _farm1 = FarmId('farm-1');

void main() {
  late AppDatabase database;
  late DashboardController controller;

  setUp(() async {
    database = AppDatabase(NativeDatabase.memory());
    await seedFarm(database);
    final flockRepository = DriftFlockRepository(database);
    controller = DashboardController(
      stockRepository: DriftStockRepository(database),
      salesRepository: DriftSalesRepository(database),
      counterpartyRepository: DriftCounterpartyRepository(database),
      settlementRepository: DriftSettlementRepository(database),
      flockRepository: flockRepository,
      dailyLogController: DailyLogController(DriftDailyLogRepository(database)),
      financeRepository: DriftFinanceRepository(database),
      scheduleRepository: DriftScheduleRepository(database),
    );
  });

  tearDown(() => database.close());

  test(
    'day changes do not replace a failed log read with cached status',
    () async {
      await DriftFlockRepository(database).create(
        FlockDraft(
          farmId: const FarmId('farm-1'),
          name: 'گله',
          initialBirds: 100,
          arrivalDate: DateTime.utc(2026, 1, 1),
        ),
      );
      final logs = StreamController<List<DailyLog>>();
      final days = StreamController<DateTime>();
      final states = <DashboardState>[];
      final errors = <Object>[];
      final local = DashboardController(
      stockRepository: DriftStockRepository(database),
      salesRepository: DriftSalesRepository(database),
      counterpartyRepository: DriftCounterpartyRepository(database),
      settlementRepository: DriftSettlementRepository(database),
        flockRepository: DriftFlockRepository(database),
        dailyLogController: DailyLogController(
          _ControlledLogRepository(logs.stream),
        ),
        financeRepository: DriftFinanceRepository(database),
        scheduleRepository: DriftScheduleRepository(database),
      );
      final subscription = local
          .watchDashboard(farmId: _farm1, dayChanges: days.stream)
          .listen(states.add, onError: errors.add);
      addTearDown(() async {
        await subscription.cancel();
        await logs.close();
        await days.close();
      });
      logs.add([]);
      await _waitFor(() => states.isNotEmpty);
      logs.addError(StateError('read failed'));
      await _waitFor(() => errors.isNotEmpty);
      final count = states.length;
      days.add(DateTime.utc(2026, 1, 3));
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(states, hasLength(count));
      logs.add([]);
      await _waitFor(() => states.length > count);
    },
  );

  test('today status follows saved logs and the UTC day boundary', () async {
    final flock = await DriftFlockRepository(database).create(
      FlockDraft(
        farmId: const FarmId('farm-1'),
        name: 'گله',
        initialBirds: 100,
        arrivalDate: DateTime.utc(2026, 1, 1),
      ),
    );
    final clock = StreamController<DateTime>();
    addTearDown(clock.close);
    final states = <DashboardState>[];
    final subscription = controller
        .watchDashboard(farmId: _farm1, 
          now: () => DateTime.utc(2026, 1, 2),
          dayChanges: clock.stream,
        )
        .listen(states.add);
    addTearDown(subscription.cancel);
    await _waitFor(() => states.isNotEmpty);
    expect(states.last.loggedToday, isFalse);
    await DriftDailyLogRepository(database).upsert(
      DailyLogDraft(
        flockId: flock.id,
        date: DateTime.utc(2026, 1, 2),
        mortalityCount: 4,
        feedKg: 10,
        waterLiters: 20,
      ),
    );
    await _waitFor(() => states.last.loggedToday);
    expect(states.last.metrics!.liveBirds, 96);
    clock.add(DateTime.utc(2026, 1, 3));
    await _waitFor(() => !states.last.loggedToday);
  });

  group('farm scope', () {
    const farmA = FarmId('farm-1');
    const farmB = FarmId('farm-b');
    late Flock flockA;
    late Flock flockB;

    setUp(() async {
      await seedFarm(database, id: farmB.value, name: 'مرغداری ب');
      final repository = DriftFlockRepository(database);
      flockA = await repository.create(
        FlockDraft(
          farmId: farmA,
          name: 'گله الف',
          initialBirds: 100,
          arrivalDate: DateTime.utc(2026, 1, 1),
        ),
      );
      flockB = await repository.create(
        FlockDraft(
          farmId: farmB,
          name: 'گله ب',
          initialBirds: 200,
          arrivalDate: DateTime.utc(2026, 1, 1),
        ),
      );
    });

    Future<void> logFor(Flock flock, int mortality, int day) {
      return DriftDailyLogRepository(database).upsert(
        DailyLogDraft(
          flockId: flock.id,
          date: DateTime.utc(2026, 1, day),
          mortalityCount: mortality,
          feedKg: 10,
          waterLiters: 20,
        ),
      );
    }

    test('a farm only sees its own active flock, logs and schedules', () async {
      await logFor(flockA, 4, 2);
      await logFor(flockB, 7, 2);
      final schedules = DriftScheduleRepository(database);
      await schedules.save(
        ScheduleDraft(
          flockId: flockA.id,
          kind: ScheduleKind.medication,
          title: 'واکسن الف',
          scheduledAt: DateTime.utc(2026, 1, 3),
        ),
      );
      await schedules.save(
        ScheduleDraft(
          flockId: flockB.id,
          kind: ScheduleKind.medication,
          title: 'واکسن ب',
          scheduledAt: DateTime.utc(2026, 1, 3),
        ),
      );

      final state = await controller.watchDashboard(farmId: farmA).first;

      expect(state.activeFlock?.id, flockA.id);
      expect(state.metrics?.cumulativeMortality, 4);
      expect(state.metrics?.liveBirds, 96);
      expect(state.urgentSchedules.map((item) => item.title), ['واکسن الف']);

      // The oldest farm is A, so the null-farm shim would also pass above;
      // asking for B proves the farm id is what selects the flock.
      final other = await controller.watchDashboard(farmId: farmB).first;
      expect(other.activeFlock?.id, flockB.id);
      expect(other.metrics?.cumulativeMortality, 7);
      expect(other.urgentSchedules.map((item) => item.title), ['واکسن ب']);
    });

    test('writes to the other farm never appear', () async {
      final states = <DashboardState>[];
      final subscription = controller
          .watchDashboard(farmId: farmA)
          .listen(states.add);
      addTearDown(subscription.cancel);
      await _waitFor(() => states.isNotEmpty);

      await logFor(flockB, 7, 2);
      await Future<void>.delayed(const Duration(milliseconds: 100));
      await logFor(flockA, 5, 2);
      await _waitFor(() => states.last.metrics?.cumulativeMortality == 5);

      for (final state in states) {
        expect(state.activeFlock?.id, flockA.id);
        expect(state.metrics?.cumulativeMortality, isNot(7));
        expect(state.metrics?.liveBirds, isNot(193));
      }
      expect(states.last.metrics?.liveBirds, 95);
    });
  });

  test('returns onboarding state when no flock is active', () async {
    final state = await controller.watchDashboard(farmId: _farm1).first;

    expect(state.activeFlock, isNull);
    expect(state.metrics, isNull);
  });

  test('aggregates active flock state and pending schedules', () async {
    final flock = await DriftFlockRepository(database).create(
      FlockDraft(
        farmId: const FarmId('farm-1'),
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

    final state = await controller.watchDashboard(farmId: _farm1).first;

    expect(state.activeFlock?.id, flock.id);
    expect(state.metrics?.liveBirds, 100);
    expect(state.urgentSchedules, hasLength(1));
  });

  test('dashboard emits again when a daily log is saved', () async {
    final flock = await DriftFlockRepository(database).create(
      FlockDraft(
        farmId: const FarmId('farm-1'),
        name: 'گله',
        initialBirds: 100,
        arrivalDate: DateTime.utc(2026, 1, 1),
      ),
    );

    final emissions = <DashboardState>[];
    final subscription = controller.watchDashboard(farmId: _farm1).listen(emissions.add);
    addTearDown(subscription.cancel);

    await _waitFor(() => emissions.isNotEmpty);
    expect(emissions.first.metrics?.cumulativeMortality, 0);

    await DriftDailyLogRepository(database).upsert(
      DailyLogDraft(
        flockId: flock.id,
        date: DateTime.utc(2026, 1, 2),
        mortalityCount: 4,
        feedKg: 0,
        waterLiters: 0,
      ),
    );

    // Wait on the asserted value itself, not a count, so a stray straggler
    // emission cannot satisfy the wait with a stale state.
    await _waitFor(() => emissions.last.metrics?.cumulativeMortality == 4);
    expect(emissions.last.metrics!.cumulativeMortality, 4);
  });

  test(
    'dashboard recomputes liveBirds after correcting the initial bird count',
    () async {
      final flockRepository = DriftFlockRepository(database);
      final flock = await flockRepository.create(
        FlockDraft(
          farmId: const FarmId('farm-1'),
          name: 'گله',
          initialBirds: 100,
          arrivalDate: DateTime.utc(2026, 1, 1),
        ),
      );

      final emissions = <DashboardState>[];
      final subscription = controller.watchDashboard(farmId: _farm1).listen(emissions.add);
      addTearDown(subscription.cancel);

      await _waitFor(() => emissions.isNotEmpty);
      expect(emissions.first.metrics?.liveBirds, 100);

      // Same flock id, only the bird count corrected — watchMetrics must be
      // rebuilt with the new count, not left on the stale cached value (the
      // C1-style regression this test pins).
      await flockRepository.updateInitialBirds(flock.id, 150);

      await _waitFor(() => emissions.last.metrics?.liveBirds == 150);
      expect(emissions.last.activeFlock?.initialBirds, 150);
    },
  );

  test('completing a flock falls back to the empty state, and a new flock is '
      'picked up on the same subscription', () async {
    final flockRepository = DriftFlockRepository(database);
    final first = await flockRepository.create(
      FlockDraft(
        farmId: const FarmId('farm-1'),
        name: 'گله اول',
        initialBirds: 100,
        arrivalDate: DateTime.utc(2026, 1, 1),
      ),
    );

    final emissions = <DashboardState>[];
    var closed = false;
    final subscription = controller.watchDashboard(farmId: _farm1).listen(
      emissions.add,
      onDone: () => closed = true,
    );
    addTearDown(subscription.cancel);

    await _waitFor(
      () => emissions.isNotEmpty && emissions.last.activeFlock?.id == first.id,
    );

    // The plan's headline flow: the farmer completes the cycle. The dashboard
    // must stop showing the closed flock as active — the C1 regression.
    await DriftSalesRepository(database).create(
      SaleDraft(
        flockId: first.id,
        date: DateTime.utc(2026, 1, 20),
        birds: 100,
        totalAmount: const MoneyRial(1000000),
      ),
    );
    await flockRepository.complete(first.id, DateTime.utc(2026, 2, 1));
    await _waitFor(() => emissions.last.activeFlock == null);
    expect(emissions.last.metrics, isNull);
    expect(emissions.last.financeSummary, isNull);
    expect(emissions.last.urgentSchedules, isEmpty);
    expect(
      closed,
      isFalse,
      reason:
          '"no active flock" must be a state, not a terminal event — a '
          'closed stream is what made the next flock invisible',
    );

    // ...and the next cycle must appear without the screen re-subscribing.
    final second = await flockRepository.create(
      FlockDraft(
        farmId: const FarmId('farm-1'),
        name: 'گله دوم',
        initialBirds: 250,
        arrivalDate: DateTime.utc(2026, 2, 2),
      ),
    );
    await _waitFor(() => emissions.last.activeFlock?.id == second.id);

    expect(emissions.last.activeFlock?.name, 'گله دوم');
    // The inner streams re-subscribed against the NEW flock: metrics are
    // derived from its own initialBirds, not the completed flock's.
    expect(emissions.last.metrics?.liveBirds, 250);
    expect(emissions.last.financeSummary, isNotNull);
    expect(closed, isFalse);
  }, timeout: const Timeout(Duration(seconds: 20)));

  test(
    'rapid active-flock changes leave only the newest flock subscribed',
    () async {
      final flockA = _fakeFlock('flock-a', 'گله الف', 100);
      final flockB = _fakeFlock('flock-b', 'گله ب', 200);
      final flockC = _fakeFlock('flock-c', 'گله ج', 300);
      final flockRepository = _ControllableFlockRepository(flockA);
      addTearDown(flockRepository.dispose);
      final scheduleSpy = _CountingScheduleRepository(
        DriftScheduleRepository(database),
      );
      final localController = DashboardController(
      stockRepository: DriftStockRepository(database),
      salesRepository: DriftSalesRepository(database),
      counterpartyRepository: DriftCounterpartyRepository(database),
      settlementRepository: DriftSettlementRepository(database),
        flockRepository: flockRepository,
        dailyLogController: DailyLogController(
          DriftDailyLogRepository(database),
        ),
        financeRepository: DriftFinanceRepository(database),
        scheduleRepository: scheduleSpy,
      );

      final emissions = <DashboardState>[];
      final subscription = localController.watchDashboard(farmId: _farm1).listen(
        emissions.add,
      );
      addTearDown(subscription.cancel);

      await _waitFor(
        () =>
            emissions.isNotEmpty && emissions.last.activeFlock?.id == flockA.id,
      );

      // Three outer emissions back to back, with no await between them, so the
      // second and third arrive while the previous resubscribe is still
      // awaiting its subscription cancellations.
      flockRepository.setActive(flockB);
      flockRepository.setActive(null);
      flockRepository.setActive(flockC);

      await _waitFor(() => emissions.last.activeFlock?.id == flockC.id);
      expect(emissions.last.metrics?.liveBirds, 300);

      // Nothing from the superseded generations may land afterwards.
      final settled = emissions.length;
      await Future<void>.delayed(const Duration(milliseconds: 300));
      expect(emissions.length, settled);
      expect(emissions.last.activeFlock?.id, flockC.id);
    },
    timeout: const Timeout(Duration(seconds: 20)),
  );

  test(
    'cancelling before the flock query resolves leaves nothing subscribed',
    () async {
      final flock = await DriftFlockRepository(database).create(
        FlockDraft(
          farmId: const FarmId('farm-1'),
          name: 'گله',
          initialBirds: 100,
          arrivalDate: DateTime.utc(2026, 1, 1),
        ),
      );

      final scheduleSpy = _CountingScheduleRepository(
        DriftScheduleRepository(database),
      );
      final localController = DashboardController(
      stockRepository: DriftStockRepository(database),
      salesRepository: DriftSalesRepository(database),
      counterpartyRepository: DriftCounterpartyRepository(database),
      settlementRepository: DriftSettlementRepository(database),
        flockRepository: DriftFlockRepository(database),
        dailyLogController: DailyLogController(
          DriftDailyLogRepository(database),
        ),
        financeRepository: DriftFinanceRepository(database),
        scheduleRepository: scheduleSpy,
      );

      final emissions = <DashboardState>[];
      final subscription = localController.watchDashboard(farmId: _farm1).listen(
        emissions.add,
      );
      // Cancel synchronously, before `flockRepository.watchActiveFor()` can push
      // its first value — i.e. while the only live subscription is the outer
      // one and no inner Drift stream has been subscribed yet.
      await subscription.cancel();

      // Let the outer stream's pending first event (if any) drain.
      await Future<void>.delayed(const Duration(milliseconds: 100));

      // A later write must not revive a controller nobody is listening to.
      await DriftDailyLogRepository(database).upsert(
        DailyLogDraft(
          flockId: flock.id,
          date: DateTime.utc(2026, 1, 2),
          mortalityCount: 4,
          feedKg: 0,
          waterLiters: 0,
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 100));

      expect(
        scheduleSpy.watchActiveCalls,
        0,
        reason:
            'watchDashboard subscribed a Drift stream after the '
            'listener had already cancelled',
      );
      expect(emissions, isEmpty);
    },
  );

  group('sold birds', () {
    late Flock flock;
    late DriftSalesRepository sales;

    setUp(() async {
      flock = await DriftFlockRepository(database).create(
        FlockDraft(
          farmId: _farm1,
          name: 'گله',
          initialBirds: 100,
          arrivalDate: DateTime.utc(2026, 1, 1),
        ),
      );
      sales = DriftSalesRepository(
        database,
        now: () => DateTime.utc(2026, 2, 1),
      );
    });

    Future<Sale> sell(int birds) => sales.create(
      SaleDraft(
        flockId: flock.id,
        date: DateTime.utc(2026, 1, 10),
        birds: birds,
        totalAmount: const MoneyRial(1000),
      ),
    );

    test('live birds drop after a sale', () async {
      final states = <DashboardState>[];
      final subscription = controller
          .watchDashboard(farmId: _farm1)
          .listen(states.add);
      addTearDown(subscription.cancel);
      await _waitFor(() => states.isNotEmpty);
      expect(states.last.metrics!.liveBirds, 100);

      await sell(30);

      await _waitFor(() => states.last.metrics!.liveBirds == 70);
    });

    test('live birds rise again after the sale is deleted', () async {
      final sale = await sell(30);
      final states = <DashboardState>[];
      final subscription = controller
          .watchDashboard(farmId: _farm1)
          .listen(states.add);
      addTearDown(subscription.cancel);
      await _waitFor(
        () => states.isNotEmpty && states.last.metrics!.liveBirds == 70,
      );

      await sales.delete(sale.id);

      await _waitFor(() => states.last.metrics!.liveBirds == 100);
    });

    test('a log edit after a sale keeps the sale subtracted', () async {
      await sell(30);
      final states = <DashboardState>[];
      final subscription = controller
          .watchDashboard(farmId: _farm1)
          .listen(states.add);
      addTearDown(subscription.cancel);
      await _waitFor(
        () => states.isNotEmpty && states.last.metrics!.liveBirds == 70,
      );

      await DriftDailyLogRepository(database).upsert(
        DailyLogDraft(
          flockId: flock.id,
          date: DateTime.utc(2026, 1, 12),
          mortalityCount: 4,
          feedKg: 1,
          waterLiters: 1,
        ),
      );

      await _waitFor(() => states.last.metrics!.liveBirds == 66);
      // Never an intermediate state that forgot the sale.
      expect(states.map((s) => s.metrics!.liveBirds), isNot(contains(96)));
    });
  });
}

final class _ControlledLogRepository implements DailyLogRepository {
  _ControlledLogRepository(this.stream);
  final Stream<List<DailyLog>> stream;
  @override
  Stream<List<DailyLog>> watch(
    FlockId flockId, {
    DateTime? start,
    DateTime? end,
  }) => stream;
  @override
  Future<DailyLog?> forDate(FlockId flockId, DateTime date) async => null;
  @override
  Future<void> upsert(DailyLogDraft draft) async => throw UnimplementedError();
}

Flock _fakeFlock(String id, String name, int initialBirds) => Flock(
  farmId: const FarmId('farm-1'),
  id: FlockId(id),
  name: name,
  initialBirds: initialBirds,
  arrivalDate: DateTime.utc(2026, 1, 1),
  status: FlockStatus.active,
);

/// A [FlockRepository] whose "which flock is active" stream a test drives
/// directly, so the outer subscription can be pushed several times in one
/// event-loop turn — which is what exercises the resubscribe re-entrancy
/// guard. Only [watchActive]/[active] are meaningful.
final class _ControllableFlockRepository implements FlockRepository {
  @override
  Future<Flock?> byId(FlockId id) async =>
      (await historyFor(const FarmId('farm-1'))).where((flock) => flock.id == id).firstOrNull;
  @override
  Stream<Flock?> watchById(FlockId id) => Stream.fromFuture(byId(id));
  _ControllableFlockRepository(this._current) {
    _controller.add(_current);
  }

  final _controller = StreamController<Flock?>();
  Flock? _current;

  void setActive(Flock? flock) {
    _current = flock;
    _controller.add(flock);
  }

  Future<void> dispose() => _controller.close();

  @override
  Stream<Flock?> watchActiveFor(FarmId farmId) => _controller.stream;

  @override
  Future<Flock?> activeFor(FarmId farmId) async => _current;

  @override
  Future<Flock> create(FlockDraft draft) async => throw UnimplementedError();

  @override
  Future<void> complete(FlockId flockId, DateTime closedAt) async {}
  @override
  Future<CloseoutPreview> closeoutPreview(FlockId flockId) async =>
      throw UnimplementedError();

  @override
  Future<void> updateArrivalDate(FlockId flockId, DateTime arrivalDate) async {}

  @override
  Future<void> updateInitialBirds(FlockId flockId, int initialBirds) async {}

  @override
  Future<List<Flock>> historyFor(FarmId farmId) async =>
      _current == null ? const [] : [_current!];

  @override
  Future<FlockCloseout?> closeoutFor(FlockId flockId) async => null;
}

/// Delegating [ScheduleRepository] that counts how many times [watchActive]
/// is invoked, so a test can assert the composed stream never subscribes its
/// sources after an early cancel.
final class _CountingScheduleRepository implements ScheduleRepository {
  _CountingScheduleRepository(this._inner);

  final ScheduleRepository _inner;
  int watchActiveCalls = 0;

  @override
  Stream<List<ScheduleItem>> watchActive(FlockId flockId) {
    watchActiveCalls++;
    return _inner.watchActive(flockId);
  }

  @override
  Future<ScheduleItem> save(ScheduleDraft draft) => _inner.save(draft);

  @override
  Future<void> complete(ScheduleItemId id) => _inner.complete(id);

  @override
  Future<void> cancel(ScheduleItemId id) => _inner.cancel(id);
}

/// Polls [condition] until it is true, failing fast if it never becomes true so
/// a non-reactive stream fails the test instead of hanging the suite.
Future<void> _waitFor(
  bool Function() condition, {
  Duration timeout = const Duration(seconds: 5),
}) async {
  final deadline = DateTime.now().add(timeout);
  while (!condition()) {
    if (DateTime.now().isAfter(deadline)) {
      fail('Timed out waiting for the dashboard stream to emit');
    }
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}
