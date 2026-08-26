import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/notifications/notification_scheduler.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';
import 'package:poultryfarm/features/schedules/domain/schedule_models.dart';

void main() {
  test('uses a stable platform ID for a schedule item', () {
    final item = ScheduleItem(
      id: ScheduleItemId('schedule-1'),
      flockId: FlockId('flock-1'),
      kind: ScheduleKind.medication,
      title: 'واکسن',
      scheduledAt: DateTime.utc(2026, 1, 3, 8),
      status: ScheduleStatus.pending,
    );

    expect(stableNotificationId(item.id), stableNotificationId(item.id));
    expect(stableNotificationId(item.id), greaterThan(0));
  });

  test('schedules, cancels, and reschedules active items', () async {
    final service = _FakeNotificationService();
    final scheduler = NotificationScheduler(service);
    final item = ScheduleItem(
      id: ScheduleItemId('schedule-1'),
      flockId: FlockId('flock-1'),
      kind: ScheduleKind.medication,
      title: 'واکسن',
      scheduledAt: DateTime.utc(2026, 1, 3, 8),
      status: ScheduleStatus.pending,
    );

    await scheduler.scheduleReminder(item);
    expect(service.scheduled, hasLength(1));
    await scheduler.cancelReminder(item);
    expect(service.cancelled, contains(stableNotificationId(item.id)));
    await scheduler.rescheduleAll([item]);
    expect(service.scheduled, hasLength(2));
  });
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
  }) async => scheduled.add(id);
}
