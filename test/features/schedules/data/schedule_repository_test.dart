import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/database/app_database.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';
import 'package:poultryfarm/features/schedules/data/schedule_repository.dart';
import 'package:poultryfarm/features/schedules/domain/schedule_models.dart';
import '../../../support/database.dart';

void main() {
  late AppDatabase database;
  late ScheduleRepository repository;
  const flockId = FlockId('flock-1');

  setUp(() async {
    database = AppDatabase(NativeDatabase.memory());
    repository = DriftScheduleRepository(database);
    await seedFarm(database);
    await database.createActiveFlock(
      FlocksCompanion.insert(
        farmId: 'farm-1',
        id: flockId.value,
        name: 'گله اول',
        initialBirds: 100,
        arrivalDate: DateTime.utc(2026, 1, 1),
        status: 'active',
        createdAt: DateTime.utc(2026, 1, 1),
        updatedAt: DateTime.utc(2026, 1, 1),
      ),
    );
  });

  tearDown(() => database.close());

  test('saves and completes a schedule item', () async {
    final item = await repository.save(
      ScheduleDraft(
        flockId: flockId,
        kind: ScheduleKind.medication,
        title: 'واکسن',
        scheduledAt: DateTime.utc(2026, 1, 5, 8),
      ),
    );

    expect(item.status, ScheduleStatus.pending);
    await repository.complete(item.id);

    final saved = await repository.watchActive(flockId).first;
    expect(saved, isEmpty);
  });
}
