import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
// `Flock` is hidden too (alongside `FlockCloseout`) so the domain model wins:
// the generated Drift row class of the same name is never used here.
import 'package:poultryfarm/core/database/app_database.dart'
    hide Flock, FlockCloseout;
import 'package:poultryfarm/core/messages.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/features/daily_logs/data/daily_log_repository.dart';
import 'package:poultryfarm/features/daily_logs/domain/daily_log_models.dart';
import 'package:poultryfarm/features/farms/domain/farm_models.dart';
import 'package:poultryfarm/features/sales/data/sales_repository.dart';
import 'package:poultryfarm/features/sales/domain/sale_models.dart';
import 'package:poultryfarm/features/flocks/data/flock_repository.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';

import '../../../support/database.dart' show seedFarm;

void main() {
  late AppDatabase database;
  late FlockRepository repository;

  setUp(() async {
    database = AppDatabase(NativeDatabase.memory());
    repository = DriftFlockRepository(database);
    await seedFarm(database);
  });

  tearDown(() => database.close());

  /// Sells [birds] of [flockId] so the flock can be closed.
  Future<void> sell(
    FlockId flockId,
    int birds, {
    double? kg,
    DateTime? date,
    int amount = 1000000,
  }) => DriftSalesRepository(database, now: () => DateTime.utc(2026, 6, 1))
      .create(
        SaleDraft(
          flockId: flockId,
          date: date ?? DateTime.utc(2026, 1, 20),
          birds: birds,
          totalWeightKg: kg,
          totalAmount: MoneyRial(amount),
        ),
      );

  group('farm scoping', () {
    const farmA = FarmId('farm-1');
    const farmB = FarmId('farm-b');

    Future<Flock> createIn(FarmId farm, String name) => repository.create(
          FlockDraft(
            name: name,
            initialBirds: 100,
            arrivalDate: DateTime.utc(2026, 1, 1),
            farmId: farm,
          ),
        );

    setUp(() async {
      await seedFarm(database, id: farmB.value, name: 'مرغداری ب');
    });

    test('activeFor returns only the requested farm active flock', () async {
      final a = await createIn(farmA, 'گله الف');
      final b = await createIn(farmB, 'گله ب');

      expect((await repository.activeFor(farmA))?.id, a.id);
      expect((await repository.activeFor(farmB))?.id, b.id);
      expect((await repository.activeFor(farmA))?.farmId, farmA);
    });

    test('two farms can each have an active flock but not two in one farm',
        () async {
      await createIn(farmA, 'گله الف');
      await createIn(farmB, 'گله ب');

      await expectLater(
        createIn(farmA, 'گله دوم الف'),
        throwsA(isA<StateError>()),
      );
    });

    test('historyFor excludes other farms', () async {
      final a = await createIn(farmA, 'گله الف');
      await createIn(farmB, 'گله ب');

      final history = await repository.historyFor(farmA);
      expect(history.map((f) => f.id), [a.id]);
    });

    test('byId finds a flock of any farm and null for an unknown id',
        () async {
      final b = await createIn(farmB, 'گله ب');

      expect((await repository.byId(b.id))?.farmId, farmB);
      expect(await repository.byId(const FlockId('missing')), isNull);
    });

    test('watchActiveFor never emits a flock of another farm and stays quiet '
        'on unrelated flock writes', () async {
      final a = await createIn(farmA, 'گله الف');
      final emissions = <Flock?>[];
      final subscription = repository.watchActiveFor(farmA).listen(
            emissions.add,
          );
      addTearDown(subscription.cancel);
      await _waitFor(() => emissions.isNotEmpty);
      expect(emissions.last?.id, a.id);
      final settled = emissions.length;

      // A write to the flocks table that belongs to farm B only.
      await createIn(farmB, 'گله ب');
      await Future<void>.delayed(const Duration(milliseconds: 100));

      expect(emissions.every((f) => f == null || f.farmId == farmA), isTrue);
      // `.distinct()` swallows the identical re-emission Drift would produce.
      expect(emissions.length, settled);
    });

    test('watchById emits the flock and updates when it is edited',
        () async {
      final a = await createIn(farmA, 'گله الف');
      final emissions = <Flock?>[];
      final subscription = repository.watchById(a.id).listen(emissions.add);
      addTearDown(subscription.cancel);
      await _waitFor(() => emissions.isNotEmpty);
      expect(emissions.last?.initialBirds, 100);

      await repository.updateInitialBirds(a.id, 250);
      await _waitFor(() => emissions.last?.initialBirds == 250);
    });
  });

  test('creates and returns an active flock', () async {
    final flock = await repository.create(
      FlockDraft(
        farmId: const FarmId('farm-1'),
        name: 'گله بهاره',
        initialBirds: 1000,
        arrivalDate: DateTime.utc(2026, 1, 1),
      ),
    );

    expect(flock.name, 'گله بهاره');
    expect(flock.initialBirds, 1000);
    expect(flock.status, FlockStatus.active);
    final active = await repository.activeFor(const FarmId('farm-1'));
    expect(active?.id, flock.id);
    expect(active?.name, flock.name);
    expect(active?.initialBirds, flock.initialBirds);
    expect(active?.status, FlockStatus.active);
  });

  test('watchActiveFor re-emits when which flock is active changes', () async {
    final emissions = <Flock?>[];
    var closed = false;
    final subscription = repository.watchActiveFor(const FarmId('farm-1')).listen(
          emissions.add,
          onDone: () => closed = true,
        );
    addTearDown(subscription.cancel);

    // No flock yet: null, and the stream stays open waiting for one.
    await _waitFor(() => emissions.isNotEmpty);
    expect(emissions.last, isNull);

    final first = await repository.create(
      FlockDraft(
        farmId: const FarmId('farm-1'),
        name: 'گله اول',
        initialBirds: 100,
        arrivalDate: DateTime.utc(2026, 1, 1),
      ),
    );
    await _waitFor(() => emissions.last?.id == first.id);

    await sell(first.id, 100);
    await repository.complete(first.id, DateTime.utc(2026, 2, 1));
    await _waitFor(() => emissions.last == null);

    final second = await repository.create(
      FlockDraft(
        farmId: const FarmId('farm-1'),
        name: 'گله دوم',
        initialBirds: 200,
        arrivalDate: DateTime.utc(2026, 2, 2),
      ),
    );
    await _waitFor(() => emissions.last?.id == second.id);

    expect(emissions.last?.name, 'گله دوم');
    expect(emissions.last?.status, FlockStatus.active);
    expect(
      closed,
      isFalse,
      reason: 'watchActive must treat "no active flock" as a value, not a '
          'terminal state',
    );
  });

  test('completion removes active status but retains history', () async {
    final flock = await repository.create(
      FlockDraft(
        farmId: const FarmId('farm-1'),
        name: 'گله زمستانه',
        initialBirds: 500,
        arrivalDate: DateTime.utc(2026, 1, 1),
      ),
    );

    await sell(flock.id, 500, kg: 900);
    await repository.complete(flock.id, DateTime.utc(2026, 2, 1));

    expect(await repository.activeFor(const FarmId('farm-1')), isNull);
    expect((await repository.historyFor(const FarmId('farm-1'))), hasLength(1));
    expect((await repository.historyFor(const FarmId('farm-1'))).single.status, FlockStatus.completed);
  });

  test('closeoutFor returns the record after complete succeeds', () async {
    final flock = await repository.create(
      FlockDraft(
        farmId: const FarmId('farm-1'),
        name: 'گله پاییزه',
        initialBirds: 800,
        arrivalDate: DateTime.utc(2026, 1, 1),
      ),
    );

    await sell(flock.id, 800, kg: 1500.5);
    await repository.complete(flock.id, DateTime.utc(2026, 2, 1));

    final closeout = await repository.closeoutFor(flock.id);
    expect(closeout, isNotNull);
    expect(closeout!.flockId, flock.id);
    expect(closeout.soldBirds, 800);
    expect(closeout.soldKg, 1500.5);
    expect(closeout.closedAt, DateTime.utc(2026, 2, 1));
  });

  test('updateArrivalDate corrects an already-active flock\'s start date', () async {
    final flock = await repository.create(
      FlockDraft(
        farmId: const FarmId('farm-1'),
        name: 'گله میان‌چرخه',
        initialBirds: 5000,
        arrivalDate: DateTime.utc(2026, 1, 20),
      ),
    );

    // A farmer installing the app mid-cycle: the flock is really 20 days
    // older than the date recorded at creation time.
    final correctedArrival = DateTime.utc(2026, 1, 1);
    await repository.updateArrivalDate(flock.id, correctedArrival);

    final active = await repository.activeFor(const FarmId('farm-1'));
    expect(active?.id, flock.id);
    expect(active?.arrivalDate, correctedArrival);
    // Everything else about the flock is untouched.
    expect(active?.name, flock.name);
    expect(active?.initialBirds, flock.initialBirds);
    expect(active?.status, FlockStatus.active);
  });

  test('updateInitialBirds corrects an already-active flock\'s bird count', () async {
    final flock = await repository.create(
      FlockDraft(
        farmId: const FarmId('farm-1'),
        name: 'گله میان‌چرخه',
        initialBirds: 1000,
        arrivalDate: DateTime.utc(2026, 1, 1),
      ),
    );

    await repository.updateInitialBirds(flock.id, 950);

    final active = await repository.activeFor(const FarmId('farm-1'));
    expect(active?.id, flock.id);
    expect(active?.initialBirds, 950);
    // Everything else about the flock is untouched.
    expect(active?.name, flock.name);
    expect(active?.arrivalDate, flock.arrivalDate);
    expect(active?.status, FlockStatus.active);
  });

  test('updateInitialBirds rejects a non-positive count', () async {
    final flock = await repository.create(
      FlockDraft(
        farmId: const FarmId('farm-1'),
        name: 'گله میان‌چرخه',
        initialBirds: 1000,
        arrivalDate: DateTime.utc(2026, 1, 1),
      ),
    );

    expect(
      () => repository.updateInitialBirds(flock.id, 0),
      throwsArgumentError,
    );
  });

  test('closeoutFor returns null for a flock that has never been completed', () async {
    final flock = await repository.create(
      FlockDraft(
        farmId: const FarmId('farm-1'),
        name: 'گله تابستانه',
        initialBirds: 600,
        arrivalDate: DateTime.utc(2026, 1, 1),
      ),
    );

    expect(await repository.closeoutFor(flock.id), isNull);
  });

  group('edits that must respect sales and mortality', () {
    late Flock flock;
    late DriftSalesRepository sales;
    late DriftDailyLogRepository logs;

    setUp(() async {
      flock = await repository.create(
        FlockDraft(
          name: 'گله',
          initialBirds: 100,
          arrivalDate: DateTime.utc(2026, 1, 1),
          farmId: const FarmId('farm-1'),
        ),
      );
      sales = DriftSalesRepository(
        database,
        now: () => DateTime.utc(2026, 2, 1),
      );
      logs = DriftDailyLogRepository(database);
    });

    Future<void> sell(int birds, int day) => sales.create(
          SaleDraft(
            flockId: flock.id,
            date: DateTime.utc(2026, 1, day),
            birds: birds,
            totalAmount: const MoneyRial(1000),
          ),
        );

    Future<void> die(int dead, int day) => logs.upsert(
          DailyLogDraft(
            flockId: flock.id,
            date: DateTime.utc(2026, 1, day),
            mortalityCount: dead,
            feedKg: 1,
            waterLiters: 1,
          ),
        );

    test('initial birds cannot be corrected below birds already sold and dead',
        () async {
      await sell(60, 5);
      await die(10, 3);

      await expectLater(
        repository.updateInitialBirds(flock.id, 65),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            CoreMessages.errorStockNegative,
          ),
        ),
      );
      expect((await repository.byId(flock.id))?.initialBirds, 100);

      await repository.updateInitialBirds(flock.id, 70);
      expect((await repository.byId(flock.id))?.initialBirds, 70);
    });

    test('the arrival date cannot move past existing logs or sales', () async {
      await sell(10, 5);
      await die(1, 3);

      await expectLater(
        repository.updateArrivalDate(flock.id, DateTime.utc(2026, 1, 4)),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            CoreMessages.errorArrivalAfterRecords,
          ),
        ),
      );
      expect(
        (await repository.byId(flock.id))?.arrivalDate,
        DateTime.utc(2026, 1, 1),
      );

      // On the day of the earliest record, and earlier, is fine.
      await repository.updateArrivalDate(flock.id, DateTime.utc(2026, 1, 3));
      await repository.updateArrivalDate(flock.id, DateTime.utc(2025, 12, 20));
      expect(
        (await repository.byId(flock.id))?.arrivalDate,
        DateTime.utc(2025, 12, 20),
      );
    });

    test('the arrival date moves freely when nothing is recorded', () async {
      await repository.updateArrivalDate(flock.id, DateTime.utc(2026, 1, 20));
      expect(
        (await repository.byId(flock.id))?.arrivalDate,
        DateTime.utc(2026, 1, 20),
      );
    });
  });

  group('closing a cycle from its sales', () {
    const farm = FarmId('farm-1');

    Future<Flock> newFlock({int birds = 1000, DateTime? arrival}) =>
        repository.create(
          FlockDraft(
            farmId: farm,
            name: 'گله پایان',
            initialBirds: birds,
            arrivalDate: arrival ?? DateTime.utc(2026, 1, 1),
          ),
        );

    Future<void> addMortality(FlockId flockId, int d, int dead) =>
        database.into(database.dailyFlockLogs).insert(
          DailyFlockLogsCompanion.insert(
            id: 'log-$d',
            flockId: flockId.value,
            logDate: DateTime.utc(2026, 1, d),
            mortalityCount: dead,
            feedKg: 0,
            waterLiters: 0,
            lastEditedAt: DateTime.utc(2026, 1, d),
          ),
        );

    Future<void> addExpense(FlockId flockId, int amount) =>
        database.into(database.financialEntries).insert(
          FinancialEntriesCompanion.insert(
            id: 'exp-$amount',
            flockId: flockId.value,
            category: 'خوراک',
            amountRial: amount,
            direction: 'expense',
            entryDate: DateTime.utc(2026, 1, 5),
            paymentMethod: 'cash',
            createdAt: DateTime.utc(2026, 1, 5),
          ),
        );

    Future<int> count(String table) async {
      final row = await database
          .customSelect('SELECT COUNT(*) AS c FROM $table')
          .getSingle();
      return row.read<int>('c');
    }

    Future<int> incomeSum() async {
      final row = await database
          .customSelect(
            "SELECT COALESCE(SUM(amount_rial), 0) AS s FROM financial_entries "
            "WHERE direction = 'income'",
          )
          .getSingle();
      return row.read<int>('s');
    }

    test('closing derives sold birds and weight from the sales', () async {
      final flock = await newFlock();
      await sell(flock.id, 600, kg: 1000);
      await sell(flock.id, 400, kg: 800, date: DateTime.utc(2026, 1, 22));

      await repository.complete(flock.id, DateTime.utc(2026, 1, 25));

      final closeout = await repository.closeoutFor(flock.id);
      expect(closeout!.soldBirds, 1000);
      expect(closeout.soldKg, 1800);
      expect(closeout.closedAt, DateTime.utc(2026, 1, 25));
      expect(
        (await repository.byId(flock.id))?.status,
        FlockStatus.completed,
      );
    });

    test('weight stays unknown when any sale lacks it', () async {
      final flock = await newFlock();
      await sell(flock.id, 600, kg: 1000);
      await sell(flock.id, 400, date: DateTime.utc(2026, 1, 22));

      await repository.complete(flock.id, DateTime.utc(2026, 1, 25));

      final closeout = await repository.closeoutFor(flock.id);
      expect(closeout!.soldBirds, 1000);
      expect(closeout.soldKg, isNull);
    });

    test('closing creates no income', () async {
      final flock = await newFlock();
      await sell(flock.id, 1000, kg: 1500, amount: 9000000);
      final entriesBefore = await count('financial_entries');
      final incomeBefore = await incomeSum();

      await repository.complete(flock.id, DateTime.utc(2026, 1, 25));

      expect(await count('financial_entries'), entriesBefore);
      expect(await incomeSum(), incomeBefore);
      expect(incomeBefore, 9000000);
      final stored = await database.select(database.flockCloseouts).getSingle();
      expect(stored.incomeRial, isNull);
    });

    test('a flock with live birds cannot close', () async {
      final flock = await newFlock();
      await sell(flock.id, 900);

      await expectLater(
        repository.complete(flock.id, DateTime.utc(2026, 1, 25)),
        throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'message',
            CoreMessages.errorCloseoutBirdsRemain,
          ),
        ),
      );

      expect((await repository.byId(flock.id))?.status, FlockStatus.active);
      expect(await repository.closeoutFor(flock.id), isNull);
    });

    test('closing before the last log or sale is rejected', () async {
      final flock = await newFlock(birds: 100);
      await sell(flock.id, 90, date: DateTime.utc(2026, 1, 20));
      await addMortality(flock.id, 25, 10);

      await expectLater(
        repository.complete(flock.id, DateTime.utc(2026, 1, 24)),
        throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'message',
            CoreMessages.errorCloseoutBeforeLastRecord,
          ),
        ),
      );
      expect((await repository.byId(flock.id))?.status, FlockStatus.active);
    });

    test('closing on the day of the last record is allowed', () async {
      final flock = await newFlock(birds: 100);
      await sell(flock.id, 90, date: DateTime.utc(2026, 1, 20));
      await addMortality(flock.id, 25, 10);

      await repository.complete(flock.id, DateTime.utc(2026, 1, 25));

      expect(
        (await repository.byId(flock.id))?.status,
        FlockStatus.completed,
      );
    });

    test('closing before the arrival day is rejected', () async {
      final flock = await newFlock(
        birds: 100,
        arrival: DateTime.utc(2026, 1, 10),
      );
      await addMortality(flock.id, 10, 100);

      await expectLater(
        repository.complete(flock.id, DateTime.utc(2026, 1, 9)),
        throwsA(isA<StateError>()),
      );
    });

    test('a flock whose birds all died can close with no sales', () async {
      final flock = await newFlock(birds: 100);
      await addMortality(flock.id, 10, 100);

      await repository.complete(flock.id, DateTime.utc(2026, 1, 10));

      final closeout = await repository.closeoutFor(flock.id);
      expect(closeout!.soldBirds, 0);
      expect(closeout.soldKg, isNull);
    });

    test('a completed flock cannot close twice', () async {
      final flock = await newFlock(birds: 100);
      await sell(flock.id, 100);
      await repository.complete(flock.id, DateTime.utc(2026, 1, 25));

      await expectLater(
        repository.complete(flock.id, DateTime.utc(2026, 1, 26)),
        throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'message',
            CoreMessages.errorFlockNotActive,
          ),
        ),
      );
      expect(await count('flock_closeouts'), 1);
    });

    test('an unknown flock cannot close', () async {
      await expectLater(
        repository.complete(const FlockId('nope'), DateTime.utc(2026, 1, 25)),
        throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'message',
            CoreMessages.errorFlockNotFound,
          ),
        ),
      );
    });

    test('closing after today is rejected, today itself is allowed', () async {
      final clocked = DriftFlockRepository(
        database,
        now: () => DateTime.utc(2026, 2, 1, 9),
      );
      final flock = await newFlock(birds: 100);
      await sell(flock.id, 100);

      await expectLater(
        clocked.complete(flock.id, DateTime.utc(2026, 2, 2)),
        throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'message',
            CoreMessages.errorCloseoutInFuture,
          ),
        ),
      );
      await clocked.complete(flock.id, DateTime.utc(2026, 2, 1));
      expect(
        (await repository.byId(flock.id))?.status,
        FlockStatus.completed,
      );
    });

    test('a flock reaching zero birds through an adopted entry closes '
        'with no second income', () async {
      final flock = await newFlock(birds: 100);
      await database.into(database.financialEntries).insert(
        FinancialEntriesCompanion.insert(
          id: 'inc-1',
          flockId: flock.id.value,
          category: saleIncomeCategory,
          amountRial: 5000000,
          direction: 'income',
          entryDate: DateTime.utc(2026, 1, 8),
          paymentMethod: 'cash',
          createdAt: DateTime.utc(2026, 1, 8),
        ),
      );
      await DriftSalesRepository(
        database,
        now: () => DateTime.utc(2026, 6, 1),
      ).create(
        SaleDraft(
          flockId: flock.id,
          date: DateTime.utc(2026, 1, 20),
          birds: 100,
          totalAmount: const MoneyRial(5000000),
          adoptEntryId: 'inc-1',
        ),
      );

      await repository.complete(flock.id, DateTime.utc(2026, 1, 25));

      expect(await count('financial_entries'), 1);
      expect(await incomeSum(), 5000000);
    });

    test('the preview matches what closing stores, plus the money totals',
        () async {
      final flock = await newFlock(birds: 1000);
      await sell(flock.id, 600, kg: 1000, amount: 6000000);
      await sell(
        flock.id,
        300,
        kg: 500,
        date: DateTime.utc(2026, 1, 22),
        amount: 3000000,
      );
      await addMortality(flock.id, 23, 100);
      await addExpense(flock.id, 4000000);

      final preview = await repository.closeoutPreview(flock.id);

      expect(preview.liveBirds, 0);
      expect(preview.soldBirds, 900);
      expect(preview.soldKg, 1500);
      expect(preview.salesCount, 2);
      expect(preview.salesTotal.value, 9000000);
      expect(preview.totalIncome.value, 9000000);
      expect(preview.totalExpenses.value, 4000000);
      expect(preview.earliestCloseDate, DateTime.utc(2026, 1, 23));

      await repository.complete(flock.id, preview.earliestCloseDate);
      final closeout = await repository.closeoutFor(flock.id);
      expect(closeout!.soldBirds, preview.soldBirds);
      expect(closeout.soldKg, preview.soldKg);
    });

    test('the preview shows live birds and an unknown weight before any '
        'sale', () async {
      final flock = await newFlock(birds: 500);

      final preview = await repository.closeoutPreview(flock.id);

      expect(preview.liveBirds, 500);
      expect(preview.soldBirds, 0);
      expect(preview.soldKg, isNull);
      expect(preview.salesCount, 0);
      expect(preview.earliestCloseDate, DateTime.utc(2026, 1, 1));
    });
  });
}

/// Polls [condition] until true, failing fast (rather than hanging the suite)
/// if a watched query never produces the expected emission.
Future<void> _waitFor(
  bool Function() condition, {
  Duration timeout = const Duration(seconds: 5),
}) async {
  final deadline = DateTime.now().add(timeout);
  while (!condition()) {
    if (DateTime.now().isAfter(deadline)) {
      fail('Timed out waiting for watchActive to emit');
    }
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}
