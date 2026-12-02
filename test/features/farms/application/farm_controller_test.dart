import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/database/app_database.dart'
    hide Farm, Flock, FlockCloseout;
import 'package:poultryfarm/features/farms/application/farm_controller.dart';
import 'package:poultryfarm/features/farms/data/farm_repository.dart';
import 'package:poultryfarm/features/farms/domain/farm_models.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';

import '../../../support/database.dart';

void main() {
  late AppDatabase database;
  late FarmController controller;

  setUp(() {
    database = newTestDatabase();
    controller = FarmController(DriftFarmRepository(database));
  });

  tearDown(() => database.close());

  test('create, rename, archive, reactivate and delete round-trip through '
      'the repository', () async {
    final farm = await controller.create(
      const FarmDraft(name: ' الف ', kind: FarmKind.owned),
    );
    expect(farm.name, 'الف');
    expect((await controller.byId(farm.id))?.id, farm.id);

    await controller.update(farm.id, name: 'ب', kind: FarmKind.rented);
    final renamed = (await controller.all()).single;
    expect(renamed.name, 'ب');
    expect(renamed.kind, FarmKind.rented);

    await controller.archive(farm.id);
    expect((await controller.byId(farm.id))?.status, FarmStatus.archived);

    await controller.reactivate(farm.id);
    expect((await controller.byId(farm.id))?.status, FarmStatus.active);

    await controller.archive(farm.id);
    await controller.delete(farm.id);
    expect(await controller.byId(farm.id), isNull);
  });

  test('watchAll and watchOverviews expose the repository streams', () async {
    final farm = await controller.create(
      const FarmDraft(name: 'الف', kind: FarmKind.owned),
    );

    expect((await controller.watchAll().first).single.id, farm.id);
    final overview = (await controller.watchOverviews().first).single;
    expect(overview.farm.id, farm.id);
    expect(overview.activeFlock, isNull);
  });

  test('notificationLabelForFlock is null with a single farm', () async {
    final farm = await controller.create(
      const FarmDraft(name: 'الف', kind: FarmKind.owned),
    );
    final flockId = await seedActiveFlock(database, farmId: farm.id.value);
    expect(
      await controller.notificationLabelForFlock(FlockId(flockId)),
      isNull,
    );
  });
}
