import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart' as db;
import '../../../core/messages.dart';
import '../../flocks/domain/flock_models.dart';
import '../domain/schedule_models.dart';

abstract interface class ScheduleRepository {
  Future<ScheduleItem> save(ScheduleDraft draft);

  Stream<List<ScheduleItem>> watchActive(FlockId flockId);

  Future<void> complete(ScheduleItemId id);

  Future<void> cancel(ScheduleItemId id);
}

final class DriftScheduleRepository implements ScheduleRepository {
  DriftScheduleRepository(this.database, {Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  final db.AppDatabase database;
  final Uuid _uuid;

  @override
  Future<ScheduleItem> save(ScheduleDraft draft) async {
    final flockId = draft.flockId;
    if (flockId == null) {
      throw ArgumentError(CoreMessages.errorScheduleFlockRequired);
    }
    if (draft.title.trim().isEmpty) {
      throw ArgumentError(CoreMessages.errorScheduleTitleRequired);
    }
    final id = ScheduleItemId(_uuid.v4());
    final now = DateTime.now().toUtc();
    await database.into(database.scheduleItems).insert(
          db.ScheduleItemsCompanion.insert(
            id: id.value,
            flockId: flockId.value,
            kind: draft.kind.name,
            title: draft.title.trim(),
            scheduledAt: draft.scheduledAt.toUtc(),
            status: ScheduleStatus.pending.name,
            createdAt: now,
            updatedAt: now,
          ),
        );
    return ScheduleItem(
      id: id,
      flockId: flockId,
      kind: draft.kind,
      title: draft.title.trim(),
      scheduledAt: draft.scheduledAt.toUtc(),
      status: ScheduleStatus.pending,
    );
  }

  @override
  Stream<List<ScheduleItem>> watchActive(FlockId flockId) {
    return (database.select(database.scheduleItems)
          ..where(
            (item) =>
                item.flockId.equals(flockId.value) &
                item.status.equals(ScheduleStatus.pending.name),
          )
          ..orderBy([(item) => OrderingTerm.asc(item.scheduledAt)]))
        .watch()
        .map((rows) => rows.map(_toDomain).toList(growable: false));
  }

  @override
  Future<void> complete(ScheduleItemId id) {
    return _setStatus(id, ScheduleStatus.completed, completedAt: DateTime.now());
  }

  @override
  Future<void> cancel(ScheduleItemId id) {
    return _setStatus(id, ScheduleStatus.cancelled);
  }

  Future<void> _setStatus(
    ScheduleItemId id,
    ScheduleStatus status, {
    DateTime? completedAt,
  }) {
    return (database.update(database.scheduleItems)
          ..where((item) => item.id.equals(id.value)))
        .write(
      db.ScheduleItemsCompanion(
        status: Value(status.name),
        completedAt: Value(completedAt?.toUtc()),
        updatedAt: Value(DateTime.now().toUtc()),
      ),
    );
  }

  ScheduleItem _toDomain(db.ScheduleItem row) {
    return ScheduleItem(
      id: ScheduleItemId(row.id),
      flockId: FlockId(row.flockId),
      kind: ScheduleKind.values.byName(row.kind),
      title: row.title,
      scheduledAt: row.scheduledAt,
      status: ScheduleStatus.values.byName(row.status),
      completedAt: row.completedAt,
    );
  }
}
