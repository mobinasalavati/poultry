import '../../flocks/domain/flock_models.dart';

enum ScheduleKind { health, medication, payment, custom }

enum ScheduleStatus { pending, completed, skipped, cancelled }

final class ScheduleItemId {
  const ScheduleItemId(this.value);

  final String value;

  @override
  bool operator ==(Object other) =>
      other is ScheduleItemId && other.value == value;

  @override
  int get hashCode => value.hashCode;
}

final class ScheduleDraft {
  const ScheduleDraft({
    required this.flockId,
    required this.kind,
    required this.title,
    required this.scheduledAt,
  });

  final FlockId flockId;
  final ScheduleKind kind;
  final String title;
  final DateTime scheduledAt;
}

final class ScheduleItem {
  const ScheduleItem({
    required this.id,
    required this.flockId,
    required this.kind,
    required this.title,
    required this.scheduledAt,
    required this.status,
    this.completedAt,
  });

  final ScheduleItemId id;
  final FlockId flockId;
  final ScheduleKind kind;
  final String title;
  final DateTime scheduledAt;
  final ScheduleStatus status;
  final DateTime? completedAt;
}
