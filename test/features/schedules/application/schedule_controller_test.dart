import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/database/app_database.dart';
import 'package:poultryfarm/core/notifications/notification_scheduler.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';
import 'package:poultryfarm/features/schedules/application/schedule_controller.dart';
import 'package:poultryfarm/features/schedules/data/schedule_repository.dart';
import 'package:poultryfarm/features/schedules/domain/schedule_models.dart';
import '../../../support/database.dart';

void main() {
  late AppDatabase database;
  late ScheduleRepository repository;
  late _FakeNotificationService service;
  late ScheduleController controller;
  const flockId = FlockId('flock-1');

  ScheduleDraft draft({
    String title = 'واکسن',
    DateTime? scheduledAt,
  }) =>
      ScheduleDraft(
        flockId: flockId,
        kind: ScheduleKind.medication,
        title: title,
        scheduledAt: scheduledAt ?? DateTime.utc(2026, 1, 5, 8),
      );

  Future<void> buildController({
    bool throwOnSchedule = false,
    bool throwOnCancel = false,
  }) async {
    service = _FakeNotificationService(
      throwOnSchedule: throwOnSchedule,
      throwOnCancel: throwOnCancel,
    );
    controller = ScheduleController(
      repository: repository,
      scheduler: NotificationScheduler(service),
    );
  }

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
    await buildController();
  });

  tearDown(() => database.close());

  test('add saves the item then schedules its notification', () async {
    final item = await controller.add(draft());

    expect(item.status, ScheduleStatus.pending);

    final active = await repository.watchActive(flockId).first;
    expect(active.map((i) => i.id), contains(item.id));

    expect(service.scheduled, contains(stableNotificationId(item.id)));
  });

  test('a throwing notification service still leaves the item saved', () async {
    await buildController(throwOnSchedule: true);

    final item = await controller.add(draft());

    expect(item.status, ScheduleStatus.pending);

    final active = await repository.watchActive(flockId).first;
    expect(active.map((i) => i.id), contains(item.id));

    expect(service.scheduled, isEmpty);
  });

  test('complete cancels the notification and drops the item', () async {
    final item = await controller.add(draft());

    await controller.complete(item.id);

    expect(service.cancelled, contains(stableNotificationId(item.id)));

    final active = await repository.watchActive(flockId).first;
    expect(active.map((i) => i.id), isNot(contains(item.id)));

    // A throwing cancel must not make complete throw, and still drops the item.
    final other = await controller.add(
      draft(title: 'واکسن دیگر', scheduledAt: DateTime.utc(2026, 1, 7, 8)),
    );
    await buildController(throwOnCancel: true);

    await expectLater(controller.complete(other.id), completes);

    final stillActive = await repository.watchActive(flockId).first;
    expect(stillActive.map((i) => i.id), isNot(contains(other.id)));
  });

  test('cancel cancels the notification and drops the item', () async {
    final item = await controller.add(draft());

    await controller.cancel(item.id);

    expect(service.cancelled, contains(stableNotificationId(item.id)));

    final active = await repository.watchActive(flockId).first;
    expect(active.map((i) => i.id), isNot(contains(item.id)));
  });

  test('rescheduleAll schedules only the still-pending items', () async {
    final first = await controller.add(draft(title: 'واکسن اول'));
    final second = await controller.add(
      draft(title: 'واکسن دوم', scheduledAt: DateTime.utc(2026, 1, 6, 8)),
    );

    await controller.complete(first.id);

    service.scheduled.clear();

    await controller.rescheduleAll(flockId);

    expect(service.scheduled, [stableNotificationId(second.id)]);
  });
}

final class _FakeNotificationService implements NotificationService {
  _FakeNotificationService({
    this.throwOnSchedule = false,
    this.throwOnCancel = false,
  });

  final bool throwOnSchedule;
  final bool throwOnCancel;
  final scheduled = <int>[];
  final cancelled = <int>[];

  @override
  Future<void> cancel(int id) async {
    if (throwOnCancel) {
      throw StateError('cancel failed');
    }
    cancelled.add(id);
  }

  @override
  Future<void> schedule({
    required int id,
    required String title,
    required DateTime scheduledAt,
  }) async {
    if (throwOnSchedule) {
      throw StateError('schedule failed');
    }
    scheduled.add(id);
  }
}
