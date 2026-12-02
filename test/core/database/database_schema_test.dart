import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/database/app_database.dart';
import '../../support/database.dart';

void main() {
  late AppDatabase database;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() => database.close());

  test('schema contains flock and daily log tables', () async {
    final tables = await database
        .customSelect(
          "SELECT name FROM sqlite_master WHERE type = 'table'",
        )
        .get();
    final names = tables.map((row) => row.read<String>('name')).toSet();

    expect(names, contains('flocks'));
    expect(names, contains('daily_flock_logs'));
  });

  test('the same flock and date cannot have duplicate daily logs', () async {
    await seedFarm(database);
    await database.into(database.flocks).insert(
          FlocksCompanion.insert(
            farmId: 'farm-1',
            id: 'flock-1',
            name: 'گله اول',
            initialBirds: 100,
            arrivalDate: DateTime.utc(2026, 1, 1),
            status: 'active',
            createdAt: DateTime.utc(2026, 1, 1),
            updatedAt: DateTime.utc(2026, 1, 1),
          ),
        );

    final log = DailyFlockLogsCompanion.insert(
      id: 'log-1',
      flockId: 'flock-1',
      logDate: DateTime.utc(2026, 1, 2),
      mortalityCount: 1,
      feedKg: 2,
      waterLiters: 3,
      lastEditedAt: DateTime.utc(2026, 1, 2),
    );
    await database.into(database.dailyFlockLogs).insert(log);

    await expectLater(
      database.into(database.dailyFlockLogs).insert(
            log.copyWith(id: const Value('log-2')),
          ),
      throwsA(anything),
    );
  });

  test('creating a second active flock is rejected transactionally', () async {
    await seedFarm(database);
    await database.createActiveFlock(
      FlocksCompanion.insert(
        farmId: 'farm-1',
        id: 'flock-1',
        name: 'گله اول',
        initialBirds: 100,
        arrivalDate: DateTime.utc(2026, 1, 1),
        status: 'active',
        createdAt: DateTime.utc(2026, 1, 1),
        updatedAt: DateTime.utc(2026, 1, 1),
      ),
    );

    await expectLater(
      database.createActiveFlock(
        FlocksCompanion.insert(
          farmId: 'farm-1',
          id: 'flock-2',
          name: 'گله دوم',
          initialBirds: 100,
          arrivalDate: DateTime.utc(2026, 2, 1),
          status: 'active',
          createdAt: DateTime.utc(2026, 2, 1),
          updatedAt: DateTime.utc(2026, 2, 1),
        ),
      ),
      throwsA(isA<StateError>()),
    );
  });
}
