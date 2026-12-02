import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
// `Flock` is hidden too (alongside `FlockCloseout`) so the domain model wins:
// the generated Drift row class of the same name is never used here.
import 'package:poultryfarm/core/database/app_database.dart'
    hide Flock, FlockCloseout;
import 'package:poultryfarm/features/farms/domain/farm_models.dart';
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

    test('a draft without a farm lands in the oldest active farm', () async {
      final flock = await repository.create(
        FlockDraft(
          name: 'بدون مرغداری',
          initialBirds: 50,
          arrivalDate: DateTime.utc(2026, 1, 1),
        ),
      );
      expect(flock.farmId, farmA);
    });

    test('a draft without a farm fails when no active farm exists', () async {
      await database.delete(database.farms).go();
      await expectLater(
        repository.create(
          FlockDraft(name: 'x', initialBirds: 5),
        ),
        throwsA(isA<StateError>()),
      );
    });
  });

  test('creates and returns an active flock', () async {
    final flock = await repository.create(
      FlockDraft(
        name: 'گله بهاره',
        initialBirds: 1000,
        arrivalDate: DateTime.utc(2026, 1, 1),
      ),
    );

    expect(flock.name, 'گله بهاره');
    expect(flock.initialBirds, 1000);
    expect(flock.status, FlockStatus.active);
    final active = await repository.active();
    expect(active?.id, flock.id);
    expect(active?.name, flock.name);
    expect(active?.initialBirds, flock.initialBirds);
    expect(active?.status, FlockStatus.active);
  });

  test('watchActive re-emits when which flock is active changes', () async {
    final emissions = <Flock?>[];
    var closed = false;
    final subscription = repository.watchActive().listen(
          emissions.add,
          onDone: () => closed = true,
        );
    addTearDown(subscription.cancel);

    // No flock yet: null, and the stream stays open waiting for one.
    await _waitFor(() => emissions.isNotEmpty);
    expect(emissions.last, isNull);

    final first = await repository.create(
      FlockDraft(
        name: 'گله اول',
        initialBirds: 100,
        arrivalDate: DateTime.utc(2026, 1, 1),
      ),
    );
    await _waitFor(() => emissions.last?.id == first.id);

    await repository.complete(
      FlockCloseout(
        flockId: first.id,
        closedAt: DateTime.utc(2026, 2, 1),
        soldBirds: 90,
      ),
    );
    await _waitFor(() => emissions.last == null);

    final second = await repository.create(
      FlockDraft(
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
        name: 'گله زمستانه',
        initialBirds: 500,
        arrivalDate: DateTime.utc(2026, 1, 1),
      ),
    );

    await repository.complete(
      FlockCloseout(
        flockId: flock.id,
        closedAt: DateTime.utc(2026, 2, 1),
        soldBirds: 490,
        soldKg: 900,
      ),
    );

    expect(await repository.active(), isNull);
    expect((await repository.history()), hasLength(1));
    expect((await repository.history()).single.status, FlockStatus.completed);
  });

  test('closeoutFor returns the record after complete succeeds', () async {
    final flock = await repository.create(
      FlockDraft(
        name: 'گله پاییزه',
        initialBirds: 800,
        arrivalDate: DateTime.utc(2026, 1, 1),
      ),
    );

    await repository.complete(
      FlockCloseout(
        flockId: flock.id,
        closedAt: DateTime.utc(2026, 2, 1),
        soldBirds: 780,
        soldKg: 1500.5,
      ),
    );

    final closeout = await repository.closeoutFor(flock.id);
    expect(closeout, isNotNull);
    expect(closeout!.flockId, flock.id);
    expect(closeout.soldBirds, 780);
    expect(closeout.soldKg, 1500.5);
    expect(closeout.closedAt, DateTime.utc(2026, 2, 1));
  });

  test('updateArrivalDate corrects an already-active flock\'s start date', () async {
    final flock = await repository.create(
      FlockDraft(
        name: 'گله میان‌چرخه',
        initialBirds: 5000,
        arrivalDate: DateTime.utc(2026, 1, 20),
      ),
    );

    // A farmer installing the app mid-cycle: the flock is really 20 days
    // older than the date recorded at creation time.
    final correctedArrival = DateTime.utc(2026, 1, 1);
    await repository.updateArrivalDate(flock.id, correctedArrival);

    final active = await repository.active();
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
        name: 'گله میان‌چرخه',
        initialBirds: 1000,
        arrivalDate: DateTime.utc(2026, 1, 1),
      ),
    );

    await repository.updateInitialBirds(flock.id, 950);

    final active = await repository.active();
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
        name: 'گله تابستانه',
        initialBirds: 600,
        arrivalDate: DateTime.utc(2026, 1, 1),
      ),
    );

    expect(await repository.closeoutFor(flock.id), isNull);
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
