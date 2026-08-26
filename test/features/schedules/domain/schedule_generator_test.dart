import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/features/schedules/domain/schedule_generator.dart';
import 'package:poultryfarm/features/schedules/domain/schedule_models.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';

void main() {
  test('generates deterministic default broiler schedule offsets', () {
    final items = generateDefaultSchedule(
      arrivalDate: DateTime.utc(2026, 1, 1),
      template: ScheduleTemplate.defaultBroiler(),
    );

    expect(items, isNotEmpty);
    expect(items.first.scheduledAt, DateTime.utc(2026, 1, 2));
    expect(items.first.kind, ScheduleKind.health);
    expect(items.first.title, 'بازدید سلامت');
  });

  test('classifies only pending past items as overdue', () {
    final past = ScheduleItem(
      id: const ScheduleItemId('past'),
      flockId: const FlockId('flock-1'),
      kind: ScheduleKind.medication,
      title: 'دارو',
      scheduledAt: DateTime.utc(2026, 1, 1),
      status: ScheduleStatus.pending,
    );
    final completed = ScheduleItem(
      id: const ScheduleItemId('completed'),
      flockId: const FlockId('flock-1'),
      kind: ScheduleKind.medication,
      title: 'دارو',
      scheduledAt: DateTime.utc(2026, 1, 1),
      status: ScheduleStatus.completed,
    );

    expect(isOverdue(past, DateTime.utc(2026, 1, 2)), isTrue);
    expect(isOverdue(completed, DateTime.utc(2026, 1, 2)), isFalse);
  });
}
