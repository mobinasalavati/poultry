import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/database/app_database.dart';
import 'package:poultryfarm/core/messages.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/features/sales/data/sales_repository.dart';
import 'package:poultryfarm/features/sales/domain/sale_models.dart';
import 'package:poultryfarm/features/daily_logs/data/daily_log_repository.dart';
import 'package:poultryfarm/features/daily_logs/domain/daily_log_models.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';
import '../../../support/database.dart';

void main() {
  late AppDatabase database;
  late DailyLogRepository repository;

  setUp(() async {
    database = AppDatabase(NativeDatabase.memory());
    repository = DriftDailyLogRepository(database);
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

  test('two saves on the same calendar day update one row', () async {
    // morning and afternoon of the SAME local day, with real times of day
    final morning = DateTime(2026, 1, 2, 9, 15);
    final afternoon = DateTime(2026, 1, 2, 14, 40);
    final first = DailyLogDraft(
      flockId: const FlockId('flock-1'),
      date: morning,
      mortalityCount: 1,
      feedKg: 2,
      waterLiters: 3,
    );
    final second = DailyLogDraft(
      flockId: const FlockId('flock-1'),
      date: afternoon,
      mortalityCount: 3,
      feedKg: 4,
      waterLiters: 5,
    );

    await repository.upsert(first);
    await repository.upsert(second);

    final rows = await database.select(database.dailyFlockLogs).get();
    expect(rows, hasLength(1));
    expect(rows.single.mortalityCount, 3);
    expect(await repository.forDate(const FlockId('flock-1'), afternoon), isNotNull);
    expect(await repository.forDate(const FlockId('flock-1'), morning), isNotNull);
  });

  group('stock guard', () {
    const flockId = FlockId('flock-1');

    DailyLogDraft log(int day, int dead) => DailyLogDraft(
          flockId: flockId,
          date: DateTime.utc(2026, 1, day),
          mortalityCount: dead,
          feedKg: 1,
          waterLiters: 1,
        );

    Future<void> sell(int birds, int day) => DriftSalesRepository(
          database,
          now: () => DateTime.utc(2026, 2, 1),
        ).create(
          SaleDraft(
            flockId: flockId,
            date: DateTime.utc(2026, 1, day),
            birds: birds,
            totalAmount: const MoneyRial(1000),
          ),
        );

    test('a mortality entry that makes a later sale day negative is rejected '
        'and not stored', () async {
      await sell(60, 5);

      await expectLater(
        repository.upsert(log(3, 50)),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            CoreMessages.errorStockNegative,
          ),
        ),
      );

      expect(await repository.forDate(flockId, DateTime.utc(2026, 1, 3)), isNull);
    });

    test('a mortality entry that exactly uses the remaining birds is stored',
        () async {
      await sell(60, 5);

      await repository.upsert(log(3, 40));

      expect(await repository.forDate(flockId, DateTime.utc(2026, 1, 3)), isNotNull);
    });

    test('raising an existing log beyond the stock keeps the old value',
        () async {
      await sell(60, 5);
      await repository.upsert(log(3, 10));

      await expectLater(repository.upsert(log(3, 50)), throwsA(isA<StateError>()));

      final stored = await repository.forDate(flockId, DateTime.utc(2026, 1, 3));
      expect(stored?.mortalityCount, 10);
    });
  });
}
