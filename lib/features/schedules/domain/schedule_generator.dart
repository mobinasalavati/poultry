import 'schedule_models.dart';

final class ScheduleTemplateEntry {
  const ScheduleTemplateEntry({
    required this.offsetDays,
    required this.kind,
    required this.title,
  });

  final int offsetDays;
  final ScheduleKind kind;
  final String title;
}

final class ScheduleTemplate {
  const ScheduleTemplate(this.entries);

  final List<ScheduleTemplateEntry> entries;

  factory ScheduleTemplate.defaultBroiler() {
    return const ScheduleTemplate([
      ScheduleTemplateEntry(
        offsetDays: 1,
        kind: ScheduleKind.health,
        title: 'بازدید سلامت',
      ),
      ScheduleTemplateEntry(
        offsetDays: 7,
        kind: ScheduleKind.medication,
        title: 'بررسی واکسن',
      ),
      ScheduleTemplateEntry(
        offsetDays: 14,
        kind: ScheduleKind.health,
        title: 'بررسی وزن‌گیری',
      ),
    ]);
  }
}

List<ScheduleDraft> generateDefaultSchedule({
  required DateTime arrivalDate,
  required ScheduleTemplate template,
}) {
  final normalizedArrival = DateTime.utc(
    arrivalDate.year,
    arrivalDate.month,
    arrivalDate.day,
  );
  return template.entries
      .map(
        (entry) => ScheduleDraft(
          kind: entry.kind,
          title: entry.title,
          scheduledAt: normalizedArrival.add(Duration(days: entry.offsetDays)),
        ),
      )
      .toList(growable: false);
}

bool isOverdue(ScheduleItem item, DateTime now) {
  return item.status == ScheduleStatus.pending &&
      item.scheduledAt.isBefore(now);
}
