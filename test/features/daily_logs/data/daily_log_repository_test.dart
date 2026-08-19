import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/database/app_database.dart';
import 'package:poultryfarm/features/daily_logs/data/daily_log_repository.dart';
import 'package:poultryfarm/features/daily_logs/domain/daily_log_models.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';

void main() {
  late AppDatabase database;
  late DailyLogRepository repository;

  setUp(() async {
    database = AppDatabase(NativeDatabase.memory());
    repository = DriftDailyLogRepository(database);
    await database.createActiveFlock(
      FlocksCompanion.insert(
        id: 'flock-1',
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

  test('upsert replaces the daily log for the same flock and date', () async {
    final date = DateTime.utc(2026, 1, 2);
    final first = DailyLogDraft(
      flockId: const FlockId('flock-1'),
      date: date,
      mortalityCount: 1,
      feedKg: 2,
      waterLiters: 3,
    );
    final edited = DailyLogDraft(
      flockId: const FlockId('flock-1'),
      date: date,
      mortalityCount: 2,
      feedKg: 4,
      waterLiters: 5,
    );

    await repository.upsert(first);
    await repository.upsert(edited);

    final saved = await repository.forDate(const FlockId('flock-1'), date);
    expect(saved?.mortalityCount, 2);
    expect(saved?.feedKg, 4);

    final rows = await database.select(database.dailyFlockLogs).get();
    expect(rows, hasLength(1));
  });
}
