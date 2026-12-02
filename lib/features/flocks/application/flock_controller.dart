import '../../../core/date/day_key.dart';
import '../../../core/notifications/notification_permissions.dart';
import '../../schedules/application/schedule_controller.dart';
import '../../schedules/domain/schedule_generator.dart';
import '../../schedules/domain/schedule_models.dart';
import '../data/flock_repository.dart';
import '../domain/flock_models.dart';

final class FlockController {
  FlockController(
    this.repository, {
    this.scheduleController,
    this.requestPermission = requestNotificationPermission,
  });

  final FlockRepository repository;
  final ScheduleController? scheduleController;

  /// Asks for OS notification permission when a flock's default reminders are
  /// first created — the contextual moment to prompt, and the point Android 13+
  /// otherwise silently drops every scheduled reminder. Never throws.
  /// Injectable so tests don't reach the platform channel.
  final Future<bool> Function() requestPermission;

  Future<Flock> createActiveFlock(FlockDraft draft) async {
    final flock = await repository.create(draft);
    final scheduleController = this.scheduleController;
    if (scheduleController != null) {
      try {
        await requestPermission();
        final drafts = generateDefaultSchedule(
          arrivalDate: flock.arrivalDate,
          template: ScheduleTemplate.defaultBroiler(),
        );
        for (final draft in drafts) {
          await scheduleController.add(
            ScheduleDraft(
              flockId: flock.id,
              kind: draft.kind,
              title: draft.title,
              scheduledAt: draft.scheduledAt,
            ),
          );
        }
      } catch (_) {
        // Best-effort: a schedule-generation failure must not fail flock
        // creation. The flock is the record that matters (plan Step 5).
      }
    }
    return flock;
  }

  Future<CloseoutPreview> closeoutPreview(FlockId flockId) =>
      repository.closeoutPreview(flockId);

  /// Closes the cycle on [pickedDate]. The Jalali picker returns local
  /// midnight, so the calendar day is read as written ([calendarDay]) before
  /// it reaches the repository's UTC-day rules.
  Future<void> completeActiveFlock(FlockId flockId, DateTime pickedDate) =>
      repository.complete(flockId, calendarDay(pickedDate));

  Future<void> updateArrivalDate(FlockId flockId, DateTime arrivalDate) =>
      repository.updateArrivalDate(flockId, arrivalDate);

  Future<void> updateInitialBirds(FlockId flockId, int initialBirds) =>
      repository.updateInitialBirds(flockId, initialBirds);
}
