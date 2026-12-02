import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart' as db;
import '../../../core/date/day_key.dart';
import '../../../core/messages.dart';
import '../../../core/money/money.dart';
import '../../farms/domain/farm_models.dart';
import '../../sales/data/stock_ledger.dart';
import '../domain/flock_models.dart' as domain;
import '../domain/flock_validators.dart';

abstract interface class FlockRepository {
  Future<domain.Flock> create(domain.FlockDraft draft);

  /// The active flock of [farmId], or null when that farm has none.
  Future<domain.Flock?> activeFor(FarmId farmId);

  /// [activeFor] as a watched query. Ends with `.distinct()` because Drift
  /// invalidates per table: without it an unrelated write to `flocks` (say a
  /// flock of another farm) would re-emit the identical flock.
  Stream<domain.Flock?> watchActiveFor(FarmId farmId);

  /// Every flock of [farmId], newest arrival first.
  Future<List<domain.Flock>> historyFor(FarmId farmId);

  Future<domain.Flock?> byId(domain.FlockId id);

  Stream<domain.Flock?> watchById(domain.FlockId id);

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

  /// What [complete] would record for [flockId], derived from its sales,
  /// logs and finance entries.
  Future<domain.CloseoutPreview> closeoutPreview(domain.FlockId flockId);

  /// Ends the cycle on [closedAt] (a UTC calendar day). Birds must all be
  /// accounted for (sold or dead), the day cannot precede the last record or
  /// lie in the future, and no income is written — the sales already own it.
  Future<void> complete(domain.FlockId flockId, DateTime closedAt);

  /// The closeout record for a completed flock, or null when none exists.
  Future<domain.FlockCloseout?> closeoutFor(domain.FlockId flockId);
}

final class DriftFlockRepository implements FlockRepository {
  DriftFlockRepository(
    this.database, {
    Uuid? uuid,
    DateTime Function()? now,
  })  : _uuid = uuid ?? const Uuid(),
        _now = now ?? DateTime.now;

  final db.AppDatabase database;
  final Uuid _uuid;
  final DateTime Function() _now;

  @override
  Future<domain.Flock> create(domain.FlockDraft draft) async {
    final validation = validateFlockDraft(draft);
    if (!validation.isValid) {
      throw ArgumentError(validation.errors.join(', '));
    }

    final farmId = draft.farmId;
    final id = domain.FlockId(_uuid.v4());
    final arrivalDate = (draft.arrivalDate ?? DateTime.now()).toUtc();
    await database.createActiveFlock(
      db.FlocksCompanion.insert(
        id: id.value,
        farmId: farmId.value,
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
      farmId: farmId,
      name: draft.name.trim(),
      initialBirds: draft.initialBirds,
      arrivalDate: arrivalDate,
      status: domain.FlockStatus.active,
    );
  }

  @override
  Future<domain.Flock?> activeFor(FarmId farmId) async {
    final row = await (database.select(database.flocks)
          ..where(
            (flock) =>
                flock.farmId.equals(farmId.value) &
                flock.status.equals(domain.FlockStatus.active.name),
          )
          ..limit(1))
        .getSingleOrNull();
    return row == null ? null : flockFromRow(row);
  }

  @override
  Stream<domain.Flock?> watchActiveFor(FarmId farmId) {
    final query = database.select(database.flocks)
      ..where(
        (flock) =>
            flock.farmId.equals(farmId.value) &
            flock.status.equals(domain.FlockStatus.active.name),
      )
      ..limit(1);
    return query
        .watchSingleOrNull()
        .map((row) => row == null ? null : flockFromRow(row))
        .distinct();
  }

  @override
  Future<List<domain.Flock>> historyFor(FarmId farmId) async {
    final rows = await (database.select(database.flocks)
          ..where((flock) => flock.farmId.equals(farmId.value))
          ..orderBy([(flock) => OrderingTerm.desc(flock.arrivalDate)]))
        .get();
    return rows.map(flockFromRow).toList(growable: false);
  }

  @override
  Future<domain.Flock?> byId(domain.FlockId id) async {
    final row = await (database.select(database.flocks)
          ..where((flock) => flock.id.equals(id.value)))
        .getSingleOrNull();
    return row == null ? null : flockFromRow(row);
  }

  @override
  Stream<domain.Flock?> watchById(domain.FlockId id) {
    return (database.select(database.flocks)
          ..where((flock) => flock.id.equals(id.value)))
        .watchSingleOrNull()
        .map((row) => row == null ? null : flockFromRow(row))
        .distinct();
  }

  @override
  Future<void> updateArrivalDate(
    domain.FlockId flockId,
    DateTime arrivalDate,
  ) {
    return database.transaction(() async {
      // A flock cannot arrive after something was already recorded for it.
      final earliest = await _earliestRecordDay(flockId.value);
      if (earliest != null && utcDayKey(arrivalDate).isAfter(earliest)) {
        throw StateError(CoreMessages.errorArrivalAfterRecords);
      }
      await (database.update(database.flocks)
            ..where((flock) => flock.id.equals(flockId.value)))
          .write(
        db.FlocksCompanion(
          arrivalDate: Value(arrivalDate.toUtc()),
          updatedAt: Value(DateTime.now().toUtc()),
        ),
      );
    });
  }

  /// The UTC day of the flock's earliest daily log or sale, or null.
  Future<DateTime?> _earliestRecordDay(String flockId) async {
    final log = await (database.select(database.dailyFlockLogs)
          ..where((row) => row.flockId.equals(flockId))
          ..orderBy([(row) => OrderingTerm.asc(row.logDate)])
          ..limit(1))
        .getSingleOrNull();
    final sale = await (database.select(database.flockSales)
          ..where((row) => row.flockId.equals(flockId))
          ..orderBy([(row) => OrderingTerm.asc(row.saleDate)])
          ..limit(1))
        .getSingleOrNull();
    final days = [
      if (log != null) utcDayKey(log.logDate),
      if (sale != null) utcDayKey(sale.saleDate),
    ]..sort();
    return days.isEmpty ? null : days.first;
  }

  @override
  Future<void> updateInitialBirds(
    domain.FlockId flockId,
    int initialBirds,
  ) async {
    if (initialBirds <= 0) {
      throw ArgumentError(CoreMessages.errorInitialBirdsInvalid);
    }
    // The new count must still cover every bird already sold or dead; the
    // check runs after the write so a violation rolls it back.
    await database.transaction(() async {
      await (database.update(database.flocks)
            ..where((flock) => flock.id.equals(flockId.value)))
          .write(
        db.FlocksCompanion(
          initialBirds: Value(initialBirds),
          updatedAt: Value(DateTime.now().toUtc()),
        ),
      );
      await ensureStockNotNegative(database, flockId.value);
    });
  }

  @override
  Future<domain.CloseoutPreview> closeoutPreview(domain.FlockId flockId) {
    return database.transaction(() async {
      final row = await _requireFlock(flockId);
      return _previewFor(row);
    });
  }

  @override
  Future<void> complete(domain.FlockId flockId, DateTime closedAt) {
    return database.transaction(() async {
      final row = await _requireFlock(flockId);
      if (row.status != domain.FlockStatus.active.name) {
        throw StateError(CoreMessages.errorFlockNotActive);
      }

      final preview = await _previewFor(row);
      if (preview.liveBirds != 0) {
        throw StateError(CoreMessages.errorCloseoutBirdsRemain);
      }
      final closeDay = utcDayKey(closedAt);
      if (closeDay.isBefore(preview.earliestCloseDate)) {
        throw StateError(CoreMessages.errorCloseoutBeforeLastRecord);
      }
      // "Today" is the farmer's local calendar day, the same way a picked
      // date is read (see `calendarDay`); the UTC day key would call a
      // morning pick on a UTC+3:30 phone "tomorrow".
      if (closeDay.isAfter(calendarDay(_now()))) {
        throw StateError(CoreMessages.errorCloseoutInFuture);
      }

      await (database.update(database.flocks)
            ..where((flock) => flock.id.equals(flockId.value)))
          .write(
        db.FlocksCompanion(
          status: const Value('completed'),
          updatedAt: Value(_now().toUtc()),
        ),
      );
      // The snapshot only; the income already lives in the sales' entries.
      await database.into(database.flockCloseouts).insert(
            db.FlockCloseoutsCompanion.insert(
              id: _uuid.v4(),
              flockId: flockId.value,
              closedAt: closeDay,
              soldBirds: preview.soldBirds,
              soldKg: Value(preview.soldKg),
            ),
          );
    });
  }

  Future<db.Flock> _requireFlock(domain.FlockId flockId) async {
    final row = await (database.select(database.flocks)
          ..where((flock) => flock.id.equals(flockId.value)))
        .getSingleOrNull();
    if (row == null) throw StateError(CoreMessages.errorFlockNotFound);
    return row;
  }

  Future<domain.CloseoutPreview> _previewFor(db.Flock flock) async {
    final logs = await (database.select(database.dailyFlockLogs)
          ..where((log) => log.flockId.equals(flock.id)))
        .get();
    final sales = await (database.select(database.flockSales)
          ..where((sale) => sale.flockId.equals(flock.id)))
        .get();
    final entries = await (database.select(database.financialEntries)
          ..where((entry) => entry.flockId.equals(flock.id)))
        .get();

    var dead = 0;
    var earliest = utcDayKey(flock.arrivalDate);
    for (final log in logs) {
      dead += log.mortalityCount;
      final day = utcDayKey(log.logDate);
      if (day.isAfter(earliest)) earliest = day;
    }
    var soldBirds = 0;
    var salesTotal = 0;
    double weight = 0;
    var everyWeighed = sales.isNotEmpty;
    for (final sale in sales) {
      soldBirds += sale.birds;
      salesTotal += sale.totalAmountRial;
      final saleWeight = sale.totalWeightKg;
      if (saleWeight == null) {
        everyWeighed = false;
      } else {
        weight += saleWeight;
      }
      final day = utcDayKey(sale.saleDate);
      if (day.isAfter(earliest)) earliest = day;
    }
    var expenses = 0;
    var income = 0;
    for (final entry in entries) {
      if (entry.direction == 'income') {
        income += entry.amountRial;
      } else {
        expenses += entry.amountRial;
      }
    }

    return domain.CloseoutPreview(
      liveBirds: flock.initialBirds - dead - soldBirds,
      soldBirds: soldBirds,
      soldKg: everyWeighed ? weight : null,
      salesCount: sales.length,
      salesTotal: MoneyRial(salesTotal),
      totalExpenses: MoneyRial(expenses),
      totalIncome: MoneyRial(income),
      earliestCloseDate: earliest,
    );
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
}

/// Maps a stored flock row to the domain model. Public so other repositories
/// (e.g. the farm overview) build flocks the same way.
domain.Flock flockFromRow(db.Flock row) {
  return domain.Flock(
    id: domain.FlockId(row.id),
    farmId: FarmId(row.farmId),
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
