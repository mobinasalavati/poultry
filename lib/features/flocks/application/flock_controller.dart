import '../../schedules/application/schedule_controller.dart';
import '../../schedules/domain/schedule_generator.dart';
import '../../schedules/domain/schedule_models.dart';
import '../data/flock_repository.dart';
import '../domain/flock_models.dart';

final class FlockController {
  FlockController(this.repository, {this.scheduleController});

  final FlockRepository repository;
  final ScheduleController? scheduleController;

  Future<Flock> createActiveFlock(FlockDraft draft) async {
    final flock = await repository.create(draft);
    final scheduleController = this.scheduleController;
    if (scheduleController != null) {
      try {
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

  Future<void> completeActiveFlock(FlockCloseout closeout) =>
      repository.complete(closeout);
}
