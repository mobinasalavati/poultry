import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/database/app_database.dart'
    show AppDatabase, DailyFlockLogsCompanion, FlocksCompanion;
import 'package:poultryfarm/core/messages.dart';
import 'package:poultryfarm/core/notifications/notification_scheduler.dart';
import 'package:poultryfarm/features/flocks/application/flock_controller.dart';
import 'package:poultryfarm/features/flocks/data/flock_repository.dart';
import 'package:poultryfarm/features/farms/domain/farm_models.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';
import 'package:poultryfarm/features/schedules/application/schedule_controller.dart';
import 'package:poultryfarm/features/schedules/data/schedule_repository.dart';
import 'package:poultryfarm/features/schedules/domain/schedule_models.dart';
import '../../../support/database.dart';

void main() {
  group('closing', () {
    late AppDatabase database;
    late FlockController controller;

    setUp(() async {
      database = AppDatabase(NativeDatabase.memory());
      await seedFarm(database);
      await seedActiveFlock(
        database,
        initialBirds: 100,
        arrivalDate: DateTime.utc(2026, 1, 1),
      );
      controller = FlockController(
        DriftFlockRepository(database, now: () => DateTime.utc(2026, 2, 1)),
      );
    });

    tearDown(() => database.close());

    Future<void> allDeadOn(int day) =>
        database.into(database.dailyFlockLogs).insert(
          DailyFlockLogsCompanion.insert(
            id: 'log-$day',
            flockId: 'flock-1',
            logDate: DateTime.utc(2026, 1, day),
            mortalityCount: 100,
            feedKg: 0,
            waterLiters: 0,
            lastEditedAt: DateTime.utc(2026, 1, day),
          ),
        );

    test('a date picked as local midnight closes on that calendar day',
        () async {
      await allDeadOn(25);

      // The Jalali picker hands back local midnight; on a UTC+3:30 phone the
      // UTC instant is still the 24th, which would precede the 25th's log.
      await controller.completeActiveFlock(
        const FlockId('flock-1'),
        DateTime(2026, 1, 25),
      );

      final closeout = await controller.repository.closeoutFor(
        const FlockId('flock-1'),
      );
      expect(closeout?.closedAt, DateTime.utc(2026, 1, 25));
    });

    test('the repository rejection reaches the caller', () async {
      await expectLater(
        controller.completeActiveFlock(
          const FlockId('flock-1'),
          DateTime(2026, 1, 25),
        ),
        throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'message',
            CoreMessages.errorCloseoutBirdsRemain,
          ),
        ),
      );
    });

    test('the preview comes from the repository', () async {
      final preview = await controller.closeoutPreview(
        const FlockId('flock-1'),
      );

      expect(preview.liveBirds, 100);
      expect(preview.earliestCloseDate, DateTime.utc(2026, 1, 1));
    });
  });

  test('creates an active flock through the repository', () async {
    final repository = _FakeFlockRepository();
    final controller = FlockController(repository);

    final flock = await controller.createActiveFlock(
      const FlockDraft(farmId: FarmId('farm-1'), name: 'گله', initialBirds: 100),
    );

    expect(flock.status, FlockStatus.active);
    expect(repository.createdDraft?.name, 'گله');
  });

  test('propagates second-active-flock rejection', () async {
    final repository = _FakeFlockRepository()..rejectCreate = true;
    final controller = FlockController(repository);

    expect(
      () => controller.createActiveFlock(
        const FlockDraft(farmId: FarmId('farm-1'), name: 'گله دوم', initialBirds: 100),
      ),
      throwsStateError,
    );
  });

  test(
      'flock creation generates the default schedule '
      '(3 pending items at arrival +1/+7/+14 days)', () async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    await seedFarm(database);
    await database.createActiveFlock(
      FlocksCompanion.insert(
        farmId: 'farm-1',
        id: 'flock-1',
        name: 'گله',
        initialBirds: 100,
        arrivalDate: DateTime.utc(2026, 3, 1),
        status: 'active',
        createdAt: DateTime.utc(2026, 3, 1),
        updatedAt: DateTime.utc(2026, 3, 1),
      ),
    );

    final scheduleRepository = DriftScheduleRepository(database);
    final notificationService = _FakeNotificationService();
    final scheduleController = ScheduleController(
      repository: scheduleRepository,
      scheduler: NotificationScheduler(notificationService),
    );
    final flockRepository = _FakeFlockRepository()
      ..arrivalDate = DateTime.utc(2026, 3, 1);
    final controller = FlockController(
      flockRepository,
      scheduleController: scheduleController,
      requestPermission: () async => true,
    );

    await controller.createActiveFlock(
      const FlockDraft(farmId: FarmId('farm-1'), name: 'گله', initialBirds: 100),
    );

    final items =
        await scheduleRepository.watchActive(const FlockId('flock-1')).first;
    expect(items, hasLength(3));
    expect(
      items.map((item) => item.scheduledAt.toUtc()).toList(),
      [
        DateTime.utc(2026, 3, 2),
        DateTime.utc(2026, 3, 8),
        DateTime.utc(2026, 3, 15),
      ],
    );
    expect(
      items.every((item) => item.status == ScheduleStatus.pending),
      isTrue,
    );
    expect(notificationService.scheduled, hasLength(3));
  });

  test('a schedule failure does not fail flock creation', () async {
    final scheduleController = ScheduleController(
      repository: _ThrowingScheduleRepository(),
      scheduler: NotificationScheduler(_FakeNotificationService()),
    );
    final repository = _FakeFlockRepository();
    final controller = FlockController(
      repository,
      scheduleController: scheduleController,
      requestPermission: () async => true,
    );

    final flock = await controller.createActiveFlock(
      const FlockDraft(farmId: FarmId('farm-1'), name: 'گله', initialBirds: 100),
    );

    expect(flock.status, FlockStatus.active);
    expect(repository.createdDraft?.name, 'گله');
  });

  test('creates the flock when no scheduleController is wired', () async {
    final repository = _FakeFlockRepository();
    final controller = FlockController(repository);

    final flock = await controller.createActiveFlock(
      const FlockDraft(farmId: FarmId('farm-1'), name: 'گله', initialBirds: 100),
    );

    expect(flock.status, FlockStatus.active);
    expect(repository.createdDraft?.name, 'گله');
  });
}

final class _FakeFlockRepository implements FlockRepository {
  @override
  Future<Flock?> byId(FlockId id) async =>
      (await historyFor(const FarmId('farm-1'))).where((flock) => flock.id == id).firstOrNull;
  @override
  Stream<Flock?> watchById(FlockId id) => Stream.fromFuture(byId(id));
  FlockDraft? createdDraft;
  bool rejectCreate = false;
  DateTime arrivalDate = DateTime.utc(2026, 1, 1);

  @override
  Future<Flock> create(FlockDraft draft) async {
    if (rejectCreate) {
      throw StateError(CoreMessages.errorFlockAlreadyActive);
    }
    createdDraft = draft;
    return Flock(
      farmId: const FarmId('farm-1'),
      id: const FlockId('flock-1'),
      name: draft.name,
      initialBirds: draft.initialBirds,
      arrivalDate: draft.arrivalDate ?? arrivalDate,
      status: FlockStatus.active,
    );
  }

  @override
  Future<Flock?> activeFor(FarmId farmId) async => null;

  @override
  Stream<Flock?> watchActiveFor(FarmId farmId) => Stream.value(null);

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
  Future<List<Flock>> historyFor(FarmId farmId) async => const [];

  @override
  Future<FlockCloseout?> closeoutFor(FlockId flockId) async => null;
}

/// A [ScheduleRepository] whose [save] always throws, so a test can prove a
/// schedule-generation failure never fails flock creation.
final class _ThrowingScheduleRepository implements ScheduleRepository {
  @override
  Future<ScheduleItem> save(ScheduleDraft draft) async =>
      throw StateError('save failed');

  @override
  Stream<List<ScheduleItem>> watchActive(FlockId flockId) =>
      const Stream.empty();

  @override
  Future<void> complete(ScheduleItemId id) async {}

  @override
  Future<void> cancel(ScheduleItemId id) async {}
}

final class _FakeNotificationService implements NotificationService {
  final scheduled = <int>[];
  final cancelled = <int>[];

  @override
  Future<void> cancel(int id) async => cancelled.add(id);

  @override
  Future<void> schedule({
    required int id,
    required String title,
    required DateTime scheduledAt,
  }) async =>
      scheduled.add(id);
}
