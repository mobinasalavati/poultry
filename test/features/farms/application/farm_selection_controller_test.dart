import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/database/app_database.dart'
    hide Farm, Flock, FlockCloseout;
import 'package:poultryfarm/core/messages.dart';
import 'package:poultryfarm/features/farms/application/farm_selection_controller.dart';
import 'package:poultryfarm/features/farms/data/farm_repository.dart';
import 'package:poultryfarm/features/farms/data/farm_selection_store.dart';
import 'package:poultryfarm/features/farms/domain/farm_models.dart';

import '../../../support/database.dart';

void main() {
  late AppDatabase database;
  late DriftFarmRepository farms;
  late DriftFarmSelectionStore store;
  final controllers = <FarmSelectionController>[];

  setUp(() async {
    database = newTestDatabase();
    farms = DriftFarmRepository(database);
    store = DriftFarmSelectionStore(database);
    await database
        .into(database.appProfiles)
        .insert(
          AppProfilesCompanion.insert(
            id: 'profile-1',
            displayName: 'پروفایل',
            createdAt: DateTime.utc(2026, 1, 1),
            updatedAt: DateTime.utc(2026, 1, 1),
          ),
        );
  });

  tearDown(() async {
    for (final controller in controllers) {
      await controller.dispose();
    }
    controllers.clear();
    await database.close();
  });

  FarmSelectionController newController() {
    final controller = FarmSelectionController(farms: farms, store: store);
    controllers.add(controller);
    return controller;
  }

  Future<Farm> createFarm(String name) =>
      farms.create(FarmDraft(name: name, kind: FarmKind.owned));

  /// Waits (bounded) until the controller's current farm satisfies [test].
  Future<void> until(
    FarmSelectionController controller,
    bool Function(Farm?) test,
  ) {
    return controller
        .watchCurrent()
        .firstWhere(test)
        .timeout(const Duration(seconds: 5));
  }

  test('starts on the stored farm', () async {
    await createFarm('الف');
    final b = await createFarm('ب');
    await store.write(b.id);

    final controller = newController();
    await controller.start();

    expect(controller.current?.id, b.id);
  });

  test('falls back to the oldest active farm when the stored one is archived '
      'or missing', () async {
    final a = await createFarm('الف');
    final b = await createFarm('ب');
    await farms.archive(b.id);

    await store.write(b.id);
    final archived = newController();
    await archived.start();
    expect(archived.current?.id, a.id);
    expect(await store.read(), a.id, reason: 'fallback is persisted');

    await store.write(const FarmId('ghost'));
    final missing = newController();
    await missing.start();
    expect(missing.current?.id, a.id);
  });

  test('is null with no farm, and picks up the first farm created', () async {
    final controller = newController();
    await controller.start();
    expect(controller.current, isNull);

    final a = await createFarm('الف');
    await until(controller, (farm) => farm?.id == a.id);
    expect(await store.read(), a.id);
  });

  test('is null when every farm is archived and recovers when one is '
      'reactivated', () async {
    final a = await createFarm('الف');
    final controller = newController();
    await controller.start();
    expect(controller.current?.id, a.id);

    await farms.archive(a.id);
    await until(controller, (farm) => farm == null);

    await farms.reactivate(a.id);
    await until(controller, (farm) => farm?.id == a.id);
  });

  test('select persists and a new controller instance resumes it', () async {
    await createFarm('الف');
    final b = await createFarm('ب');
    final first = newController();
    await first.start();

    await first.select(b.id);
    expect(first.current?.id, b.id);
    expect(await store.read(), b.id);

    final second = newController();
    await second.start();
    expect(second.current?.id, b.id);
  });

  test(
    'select on an archived or unknown farm throws errorFarmNotFound',
    () async {
      await createFarm('الف');
      final b = await createFarm('ب');
      await farms.archive(b.id);
      final controller = newController();
      await controller.start();

      for (final id in [b.id, const FarmId('ghost')]) {
        await expectLater(
          controller.select(id),
          throwsA(
            isA<StateError>().having(
              (e) => e.message,
              'message',
              CoreMessages.errorFarmNotFound,
            ),
          ),
        );
      }
    },
  );

  test('rename of the current farm re-emits the new name', () async {
    final a = await createFarm('الف');
    final controller = newController();
    await controller.start();

    await farms.update(a.id, name: 'نام تازه');
    await until(controller, (farm) => farm?.name == 'نام تازه');
    expect(controller.current?.id, a.id);
  });

  test('archiving the current farm moves selection to the next active farm '
      'and persists it', () async {
    final a = await createFarm('الف');
    final b = await createFarm('ب');
    final controller = newController();
    await controller.start();
    expect(controller.current?.id, a.id);

    await farms.archive(a.id);
    await until(controller, (farm) => farm?.id == b.id);
    expect(await store.read(), b.id);
  });

  test('watchCurrent replays the current value to a new listener', () async {
    final a = await createFarm('الف');
    final controller = newController();
    await controller.start();

    final replayed = await controller.watchCurrent().first.timeout(
      const Duration(seconds: 5),
    );
    expect(replayed?.id, a.id);
  });

  test('start is idempotent', () async {
    final a = await createFarm('الف');
    final controller = newController();
    await Future.wait([controller.start(), controller.start()]);
    await controller.start();
    expect(controller.current?.id, a.id);
  });

  test('after a restore replaces every farm the controller adopts the '
      'restored lastSelectedFarmId instead of overwriting it with the '
      'oldest farm', () async {
    final a = await createFarm('الف');
    final controller = newController();
    await controller.start();
    expect(controller.current?.id, a.id);

    // A backup restore: one transaction that replaces every farm and the
    // stored selection. The restored selection is the *second* farm, not the
    // oldest one.
    await database.transaction(() async {
      await database.delete(database.farms).go();
      final now = DateTime.utc(2026, 2, 1);
      for (final (id, name) in [
        ('restored-1', 'بازیابی ۱'),
        ('restored-2', 'بازیابی ۲'),
      ]) {
        await database
            .into(database.farms)
            .insert(
              FarmsCompanion.insert(
                id: id,
                name: name,
                kind: 'owned',
                status: 'active',
                createdAt: now,
                updatedAt: now,
              ),
            );
      }
      await (database.update(database.appProfiles)).write(
        const AppProfilesCompanion(lastSelectedFarmId: Value('restored-2')),
      );
    });

    await until(controller, (farm) => farm?.id.value == 'restored-2');
    expect(await store.read(), const FarmId('restored-2'));
  });

  group('DriftFarmSelectionStore', () {
    test('write is a no-op without a profile row', () async {
      await database.delete(database.appProfiles).go();
      await store.write(const FarmId('x'));
      expect(await store.read(), isNull);
    });

    test('write(null) clears the selection', () async {
      await store.write(const FarmId('x'));
      expect(await store.read(), const FarmId('x'));
      await store.write(null);
      expect(await store.read(), isNull);
    });
  });
}
