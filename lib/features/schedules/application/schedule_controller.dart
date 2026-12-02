import '../../../core/notifications/notification_scheduler.dart';
import '../../flocks/domain/flock_models.dart';
import '../data/schedule_repository.dart';
import '../domain/schedule_models.dart';

/// Ties persisting a schedule item to scheduling its platform notification.
///
/// The binding rule: **persist first, notify second.** A notification failure
/// is swallowed — the record stays saved, the method returns normally, and the
/// item is still shown in-app. A bad draft's `ArgumentError` is a programming
/// error and is allowed to propagate.
final class ScheduleController {
  const ScheduleController({
    required this.repository,
    required this.scheduler,
    this.farmLabelFor,
  });

  final ScheduleRepository repository;
  final NotificationScheduler scheduler;

  /// The farm name to prefix to a reminder for [FlockId]'s farm, or null for a
  /// plain title (one active farm, unknown flock). Its failure never blocks
  /// saving or scheduling.
  final Future<String?> Function(FlockId flockId)? farmLabelFor;

  /// Saves the item, then schedules its notification. A notification failure is
  /// swallowed: the item is still saved and returned, and shown in-app.
  Future<ScheduleItem> add(ScheduleDraft draft) async {
    final item = await repository.save(draft);
    try {
      await scheduler.scheduleReminder(
        item,
        farmName: await _farmLabel(draft.flockId),
      );
    } catch (_) {
      // Swallow: the item is saved and surfaced in-app regardless.
    }
    return item;
  }

  Future<String?> _farmLabel(FlockId? flockId) async {
    final lookup = farmLabelFor;
    if (lookup == null || flockId == null) return null;
    try {
      return await lookup(flockId);
    } catch (_) {
      return null; // a plain title beats no reminder
    }
  }

  /// Marks the item completed, then cancels its notification (failure swallowed).
  Future<void> complete(ScheduleItemId id) async {
    await repository.complete(id);
    try {
      await scheduler.service.cancel(stableNotificationId(id));
    } catch (_) {
      // Swallow: the item is completed regardless.
    }
  }

  /// Cancels the item, then cancels its notification (failure swallowed).
  Future<void> cancel(ScheduleItemId id) async {
    await repository.cancel(id);
    try {
      await scheduler.service.cancel(stableNotificationId(id));
    } catch (_) {
      // Swallow: the item is cancelled regardless.
    }
  }

  Stream<List<ScheduleItem>> watchActive(FlockId flockId) =>
      repository.watchActive(flockId);

  /// Re-schedules every pending item for the flock. Not yet wired to a call
  /// site — the intended triggers (after a backup restore, and on cold start)
  /// are deferred; see the "Maintenance notes" in
  /// `plans/016-schedules-and-notifications.md`. A per-item notification failure
  /// is swallowed and does not stop the rest.
  Future<void> rescheduleAll(FlockId flockId) async {
    final items = await repository.watchActive(flockId).first;
    for (final item in items) {
      try {
        await scheduler.scheduleReminder(item);
      } catch (_) {
        // Swallow: one item's failure must not abort the rest.
      }
    }
  }
}
