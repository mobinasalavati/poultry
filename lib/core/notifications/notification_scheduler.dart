import 'dart:convert';

import '../../features/schedules/domain/schedule_models.dart';
import 'notification_service.dart';

export 'notification_service.dart';

final class NotificationScheduler {
  const NotificationScheduler(this.service);

  final NotificationService service;

  Future<void> scheduleReminder(ScheduleItem item) {
    return service.schedule(
      id: stableNotificationId(item.id),
      title: item.title,
      scheduledAt: item.scheduledAt,
    );
  }

  Future<void> cancelReminder(ScheduleItem item) {
    return service.cancel(stableNotificationId(item.id));
  }

  Future<void> rescheduleAll(Iterable<ScheduleItem> items) async {
    for (final item in items) {
      if (item.status == ScheduleStatus.pending) {
        await scheduleReminder(item);
      }
    }
  }
}

int stableNotificationId(ScheduleItemId id) {
  var hash = 2166136261;
  for (final byte in utf8.encode(id.value)) {
    hash ^= byte;
    hash = (hash * 16777619) & 0x7fffffff;
  }
  return hash == 0 ? 1 : hash;
}
