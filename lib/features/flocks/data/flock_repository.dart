import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart' as db;
import '../../../core/messages.dart';
import '../domain/flock_models.dart' as domain;
import '../domain/flock_validators.dart';

abstract interface class FlockRepository {
  Future<domain.Flock> create(domain.FlockDraft draft);

  Future<domain.Flock?> active();

  /// The currently active flock, re-emitted whenever *which* flock is active
  /// changes (a completion, or a new flock being created) — unlike [active],
  /// which is a one-time snapshot. Emits `null` while no flock is active
  /// rather than closing, so a listener set up before the first flock exists
  /// still picks that flock up when it arrives.
  Stream<domain.Flock?> watchActive();

  Future<List<domain.Flock>> history();

  /// Corrects the active flock's arrival date after the fact — e.g. a farmer
  /// installing the app mid-cycle, whose flock is already several days old.
  /// Only touches the [Flock] row; any reminders already generated from the
  /// old arrival date (`ScheduleController`) are left as-is.
  Future<void> updateArrivalDate(domain.FlockId flockId, DateTime arrivalDate);

  /// Corrects the flock's initial bird count after the fact — e.g. a
  /// miscount at intake. `liveBirds`/FCR calculations read this column live
  /// off the flock record, so a correction here flows through everywhere
  /// (dashboard, reports, flock history) without further changes.
  Future<void> updateInitialBirds(domain.FlockId flockId, int initialBirds);

  Future<void> complete(domain.FlockCloseout closeout);

  /// The closeout record for a completed flock, or null when none exists.
  Future<domain.FlockCloseout?> closeoutFor(domain.FlockId flockId);
}

final class DriftFlockRepository implements FlockRepository {
  DriftFlockRepository(this.database, {Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  final db.AppDatabase database;
  final Uuid _uuid;

  @override
  Future<domain.Flock> create(domain.FlockDraft draft) async {
    final validation = validateFlockDraft(draft);
    if (!validation.isValid) {
      throw ArgumentError(validation.errors.join(', '));
    }

    final id = domain.FlockId(_uuid.v4());
    final arrivalDate = (draft.arrivalDate ?? DateTime.now()).toUtc();
    await database.createActiveFlock(
      db.FlocksCompanion.insert(
        id: id.value,
        name: draft.name.trim(),
        initialBirds: draft.initialBirds,
        arrivalDate: arrivalDate,
        status: domain.FlockStatus.active.name,
        createdAt: DateTime.now().toUtc(),
        updatedAt: DateTime.now().toUtc(),
      ),
    );

    return domain.Flock(
      id: id,
      name: draft.name.trim(),
      initialBirds: draft.initialBirds,
      arrivalDate: arrivalDate,
      status: domain.FlockStatus.active,
    );
  }

  @override
  Future<domain.Flock?> active() async {
    final row = await (database.select(database.flocks)
          ..where((flock) => flock.status.equals(domain.FlockStatus.active.name))
          ..limit(1))
        .getSingleOrNull();
    return row == null ? null : _toDomain(row);
  }

  @override
  Stream<domain.Flock?> watchActive() {
    // Same query as [active], but as a Drift watched query: it re-runs (and
    // re-emits) on every write to the `flocks` table, which is exactly when
    // which-flock-is-active can change.
    final query = database.select(database.flocks)
      ..where((flock) => flock.status.equals(domain.FlockStatus.active.name))
      ..limit(1);
    return query
        .watchSingleOrNull()
        .map((row) => row == null ? null : _toDomain(row));
  }

  @override
  Future<List<domain.Flock>> history() async {
    final rows = await (database.select(database.flocks)
          ..orderBy([(flock) => OrderingTerm.desc(flock.arrivalDate)]))
        .get();
    return rows.map(_toDomain).toList(growable: false);
  }

  @override
  Future<void> updateArrivalDate(
    domain.FlockId flockId,
    DateTime arrivalDate,
  ) async {
    await (database.update(database.flocks)
          ..where((flock) => flock.id.equals(flockId.value)))
        .write(
      db.FlocksCompanion(
        arrivalDate: Value(arrivalDate.toUtc()),
        updatedAt: Value(DateTime.now().toUtc()),
      ),
    );
  }

  @override
  Future<void> updateInitialBirds(
    domain.FlockId flockId,
    int initialBirds,
  ) async {
    if (initialBirds <= 0) {
      throw ArgumentError(CoreMessages.errorInitialBirdsInvalid);
    }
    await (database.update(database.flocks)
          ..where((flock) => flock.id.equals(flockId.value)))
        .write(
      db.FlocksCompanion(
        initialBirds: Value(initialBirds),
        updatedAt: Value(DateTime.now().toUtc()),
      ),
    );
  }

  @override
  Future<void> complete(domain.FlockCloseout closeout) {
    return database.transaction(() async {
      final row = await (database.select(database.flocks)
            ..where((flock) => flock.id.equals(closeout.flockId.value)))
          .getSingleOrNull();
      if (row == null) {
        throw StateError(CoreMessages.errorFlockNotFound);
      }
      if (row.status != domain.FlockStatus.active.name) {
        throw StateError(CoreMessages.errorFlockNotActive);
      }

      final now = DateTime.now().toUtc();
      await (database.update(database.flocks)
            ..where((flock) => flock.id.equals(closeout.flockId.value)))
          .write(
        db.FlocksCompanion(
          status: const Value('completed'),
          updatedAt: Value(now),
        ),
      );
      await database.into(database.flockCloseouts).insert(
            db.FlockCloseoutsCompanion.insert(
              id: _uuid.v4(),
              flockId: closeout.flockId.value,
              closedAt: closeout.closedAt.toUtc(),
              soldBirds: closeout.soldBirds,
              soldKg: Value(closeout.soldKg),
            ),
          );
    });
  }

  @override
  Future<domain.FlockCloseout?> closeoutFor(domain.FlockId flockId) async {
    final row = await (database.select(database.flockCloseouts)
          ..where((closeout) => closeout.flockId.equals(flockId.value)))
        .getSingleOrNull();
    if (row == null) return null;
    return domain.FlockCloseout(
      flockId: domain.FlockId(row.flockId),
      // Drift reconstructs stored timestamps in local time; normalise back
      // to UTC to match this codebase's "store/compare DateTimes in UTC"
      // convention (CLAUDE.md) and this write path's own `.toUtc()` above.
      closedAt: row.closedAt.toUtc(),
      soldBirds: row.soldBirds,
      soldKg: row.soldKg,
    );
  }

  domain.Flock _toDomain(db.Flock row) {
    return domain.Flock(
      id: domain.FlockId(row.id),
      name: row.name,
      initialBirds: row.initialBirds,
      // Drift reconstructs stored timestamps in local time; normalise back
      // to UTC to match this codebase's "store/compare DateTimes in UTC"
      // convention (CLAUDE.md) — see closeoutFor's identical `.toUtc()` above.
      arrivalDate: row.arrivalDate.toUtc(),
      status: switch (row.status) {
        'active' => domain.FlockStatus.active,
        'completed' => domain.FlockStatus.completed,
        _ => throw StateError('Unknown flock status: ${row.status}'),
      },
    );
  }
}
