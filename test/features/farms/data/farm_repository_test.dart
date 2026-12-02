import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/database/app_database.dart'
    hide Farm, Flock, FlockCloseout;
import 'package:poultryfarm/core/messages.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/features/farms/data/farm_repository.dart';
import 'package:poultryfarm/features/sales/data/sales_repository.dart';
import 'package:poultryfarm/features/sales/domain/sale_models.dart';
import 'package:poultryfarm/features/farms/domain/farm_models.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';

import '../../../support/database.dart';

void main() {
  late AppDatabase database;
  late DriftFarmRepository repository;

  setUp(() {
    database = newTestDatabase();
    repository = DriftFarmRepository(database);
  });

  tearDown(() => database.close());

  Future<Farm> createFarm(String name, {FarmKind kind = FarmKind.owned}) =>
      repository.create(FarmDraft(name: name, kind: kind));

  Future<void> completeFlock(String flockId) async {
    await (database.update(database.flocks)..where((f) => f.id.equals(flockId)))
        .write(const FlocksCompanion(status: Value('completed')));
  }

  Matcher argumentError(String message) => throwsA(
    isA<ArgumentError>().having((e) => e.message, 'message', message),
  );
  Matcher stateError(String message) =>
      throwsA(isA<StateError>().having((e) => e.message, 'message', message));

  group('create', () {
    test('normalizes the name and stores an active farm', () async {
      final farm = await createFarm('  شمال   یک ');

      expect(farm.name, 'شمال یک');
      expect(farm.status, FarmStatus.active);
      expect(farm.kind, FarmKind.owned);
      expect((await repository.byId(farm.id))?.name, 'شمال یک');
    });

    test('rejects a blank name', () async {
      await expectLater(
        createFarm('   '),
        argumentError(CoreMessages.errorFarmNameRequired),
      );
    });

    test('rejects the unspecified kind', () async {
      await expectLater(
        createFarm('الف', kind: FarmKind.unspecified),
        argumentError(CoreMessages.errorFarmKindRequired),
      );
    });

    test('rejects a duplicate normalized name among active farms', () async {
      await createFarm('شمال');
      await expectLater(
        createFarm(' شمال '),
        argumentError(CoreMessages.errorFarmNameDuplicate),
      );
    });

    test('allows the name of an archived farm', () async {
      final first = await createFarm('شمال');
      await repository.archive(first.id);

      final second = await createFarm('شمال');
      expect(second.id, isNot(first.id));
    });
  });

  group('update', () {
    test('renames and changes kind keeping the id and flock links', () async {
      final farm = await createFarm('قدیم');
      await seedActiveFlock(database, farmId: farm.id.value);

      await repository.update(farm.id, name: ' جدید ', kind: FarmKind.rented);

      final updated = await repository.byId(farm.id);
      expect(updated?.name, 'جدید');
      expect(updated?.kind, FarmKind.rented);
      final flock = await database.select(database.flocks).getSingle();
      expect(flock.farmId, farm.id.value);
    });

    test('rejects a rename that collides with another active farm', () async {
      await createFarm('الف');
      final b = await createFarm('ب');

      await expectLater(
        repository.update(b.id, name: 'الف'),
        argumentError(CoreMessages.errorFarmNameDuplicate),
      );
    });

    test('keeping its own name is not a collision', () async {
      final a = await createFarm('الف');
      await repository.update(a.id, name: 'الف', kind: FarmKind.rented);
      expect((await repository.byId(a.id))?.kind, FarmKind.rented);
    });

    test('an unknown farm is reported', () async {
      await expectLater(
        repository.update(const FarmId('missing'), name: 'x'),
        stateError(CoreMessages.errorFarmNotFound),
      );
    });
  });

  group('archive / reactivate / delete', () {
    test('archive is refused while a flock is active', () async {
      final farm = await createFarm('الف');
      await seedActiveFlock(database, farmId: farm.id.value);

      await expectLater(
        repository.archive(farm.id),
        stateError(CoreMessages.errorFarmArchiveActiveFlock),
      );
    });

    test(
      'archive succeeds once every flock is completed and history stays',
      () async {
        final farm = await createFarm('الف');
        final flockId = await seedActiveFlock(database, farmId: farm.id.value);
        await completeFlock(flockId);

        await repository.archive(farm.id);

        expect((await repository.byId(farm.id))?.status, FarmStatus.archived);
        expect(await database.select(database.flocks).get(), hasLength(1));
      },
    );

    test('reactivate is refused when an active farm has the name', () async {
      final first = await createFarm('الف');
      await repository.archive(first.id);
      await createFarm('الف');

      await expectLater(
        repository.reactivate(first.id),
        argumentError(CoreMessages.errorFarmNameDuplicate),
      );
    });

    test('reactivate makes an archived farm active again', () async {
      final farm = await createFarm('الف');
      await repository.archive(farm.id);
      await repository.reactivate(farm.id);
      expect((await repository.byId(farm.id))?.status, FarmStatus.active);
    });

    test('delete works only for a farm without flocks', () async {
      final empty = await createFarm('خالی');
      final used = await createFarm('دارای گله');
      await seedActiveFlock(database, farmId: used.id.value);

      await repository.delete(empty.id);
      expect(await repository.byId(empty.id), isNull);

      await expectLater(
        repository.delete(used.id),
        stateError(CoreMessages.errorFarmDeleteHasFlocks),
      );
      expect(await repository.byId(used.id), isNotNull);
    });
  });

  test('all returns farms oldest first and watchAll follows changes', () async {
    final a = await createFarm('الف');
    final b = await createFarm('ب');

    expect((await repository.all()).map((f) => f.id), [a.id, b.id]);

    final names = repository
        .watchAll()
        .map((farms) => farms.map((f) => f.name).toList())
        .firstWhere((names) => names.length == 3);
    await createFarm('ج');
    expect(await names, ['الف', 'ب', 'ج']);
  });

  group('watchOverviews', () {
    test('computes live birds and flock count', () async {
      final farm = await createFarm('الف');
      final flockId = await seedActiveFlock(
        database,
        farmId: farm.id.value,
        initialBirds: 100,
      );
      for (final (day, dead) in [(2, 3), (3, 2)]) {
        await database
            .into(database.dailyFlockLogs)
            .insert(
              DailyFlockLogsCompanion.insert(
                id: 'log-$day',
                flockId: flockId,
                logDate: DateTime.utc(2026, 1, day),
                mortalityCount: dead,
                feedKg: 1,
                waterLiters: 1,
                lastEditedAt: DateTime.utc(2026, 1, day),
              ),
            );
      }

      final overview = (await repository.watchOverviews().first).single;
      expect(overview.farm.id, farm.id);
      expect(overview.activeFlock?.id, FlockId(flockId));
      expect(overview.liveBirds, 95);
      expect(overview.flockCount, 1);
    });

    test('a farm without an active flock has null live birds', () async {
      final farm = await createFarm('الف');
      final flockId = await seedActiveFlock(database, farmId: farm.id.value);
      await completeFlock(flockId);

      final overview = (await repository.watchOverviews().first).single;
      expect(overview.farm.id, farm.id);
      expect(overview.activeFlock, isNull);
      expect(overview.liveBirds, isNull);
      expect(overview.flockCount, 1);
    });

    test('re-emits after a daily log write', () async {
      final farm = await createFarm('الف');
      final flockId = await seedActiveFlock(
        database,
        farmId: farm.id.value,
        initialBirds: 100,
      );
      final updated = repository.watchOverviews().firstWhere(
        (o) => o.single.liveBirds == 90,
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));

      await database
          .into(database.dailyFlockLogs)
          .insert(
            DailyFlockLogsCompanion.insert(
              id: 'log-1',
              flockId: flockId,
              logDate: DateTime.utc(2026, 1, 2),
              mortalityCount: 10,
              feedKg: 1,
              waterLiters: 1,
              lastEditedAt: DateTime.utc(2026, 1, 2),
            ),
          );
      expect((await updated).single.liveBirds, 90);
    });

    Future<void> sell(String flockId, int birds) => DriftSalesRepository(
      database,
      now: () => DateTime.utc(2026, 2, 1),
    ).create(
      SaleDraft(
        flockId: FlockId(flockId),
        date: DateTime.utc(2026, 1, 5),
        birds: birds,
        totalAmount: const MoneyRial(1000),
      ),
    );

    test('the overview live-bird count subtracts sold birds', () async {
      final farm = await createFarm('الف');
      final flockId = await seedActiveFlock(
        database,
        farmId: farm.id.value,
        initialBirds: 100,
      );
      await sell(flockId, 30);

      final overview = (await repository.watchOverviews().first).single;
      expect(overview.liveBirds, 70);
    });

    test('the overview stream re-emits after a sale, only for the sold '
        'farm', () async {
      final farmA = await createFarm('الف');
      final farmB = await createFarm('ب');
      final flockA = await seedActiveFlock(
        database,
        id: 'flock-a',
        farmId: farmA.id.value,
        initialBirds: 100,
      );
      await seedActiveFlock(
        database,
        id: 'flock-b',
        farmId: farmB.id.value,
        initialBirds: 200,
      );
      final updated = repository.watchOverviews().firstWhere(
        (o) => o.firstWhere((x) => x.farm.id == farmA.id).liveBirds == 60,
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));

      await sell(flockA, 40);

      final result = await updated;
      expect(result.firstWhere((o) => o.farm.id == farmA.id).liveBirds, 60);
      expect(result.firstWhere((o) => o.farm.id == farmB.id).liveBirds, 200);
    });
  });

  group('notificationLabelForFlock', () {
    test('is the farm name with two active farms and null after archiving '
        'one', () async {
      final a = await createFarm('الف');
      final b = await createFarm('ب');
      final flockId = await seedActiveFlock(database, farmId: a.id.value);
      final id = FlockId(flockId);

      expect(await repository.notificationLabelForFlock(id), 'الف');

      await repository.archive(b.id);
      expect(await repository.notificationLabelForFlock(id), isNull);
    });

    test('is null with a single farm', () async {
      final a = await createFarm('الف');
      final flockId = await seedActiveFlock(database, farmId: a.id.value);
      expect(
        await repository.notificationLabelForFlock(FlockId(flockId)),
        isNull,
      );
    });

    test('is null for an unknown flock', () async {
      await createFarm('الف');
      await createFarm('ب');
      expect(
        await repository.notificationLabelForFlock(const FlockId('nope')),
        isNull,
      );
    });
  });
}
