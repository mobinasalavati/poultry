import 'dart:math' as math;

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart' as db;
import '../../../core/messages.dart';
import '../../flocks/data/flock_repository.dart' show flockFromRow;
import '../../flocks/domain/flock_models.dart' as flock_domain;
import '../domain/farm_models.dart';
import '../domain/farm_overview.dart';

abstract interface class FarmRepository {
  /// Creates an active farm. Throws [ArgumentError] for a blank name, the
  /// `unspecified` kind, or a name another active farm already uses.
  Future<Farm> create(FarmDraft draft);

  Future<Farm?> byId(FarmId id);

  /// Every farm (archived included), oldest first.
  Future<List<Farm>> all();

  Stream<List<Farm>> watchAll();

  /// Every farm with its active flock and live-bird count; re-emits when a
  /// farm, a flock or a daily log changes.
  Stream<List<FarmOverview>> watchOverviews();

  Future<void> update(FarmId id, {String? name, FarmKind? kind});

  /// Refused (`StateError`) while the farm has an active flock.
  Future<void> archive(FarmId id);

  Future<void> reactivate(FarmId id);

  /// Only a farm without any flock can be deleted; otherwise archive it.
  Future<void> delete(FarmId id);

  /// The name of the farm that owns [flockId], but only when at least two
  /// farms are active — a one-farm user never sees a farm prefix.
  Future<String?> notificationLabelForFlock(flock_domain.FlockId flockId);
}

final class DriftFarmRepository implements FarmRepository {
  DriftFarmRepository(this.database, {Uuid? uuid})
    : _uuid = uuid ?? const Uuid();

  final db.AppDatabase database;
  final Uuid _uuid;

  // Oldest first; rowid breaks ties because created_at has second precision.
  List<OrderingTerm Function(db.$FarmsTable)> get _oldestFirst => [
    (farm) => OrderingTerm.asc(farm.createdAt),
    (farm) => OrderingTerm.asc(const CustomExpression<int>('rowid')),
  ];

  @override
  Future<Farm> create(FarmDraft draft) async {
    final name = normalizeFarmName(draft.name);
    if (name.isEmpty) {
      throw ArgumentError(CoreMessages.errorFarmNameRequired);
    }
    if (draft.kind == FarmKind.unspecified) {
      throw ArgumentError(CoreMessages.errorFarmKindRequired);
    }
    final id = FarmId(_uuid.v4());
    await database.transaction(() async {
      await _ensureNameFree(name);
      final now = DateTime.now().toUtc();
      await database
          .into(database.farms)
          .insert(
            db.FarmsCompanion.insert(
              id: id.value,
              name: name,
              kind: draft.kind.storageValue,
              status: FarmStatus.active.storageValue,
              createdAt: now,
              updatedAt: now,
            ),
          );
    });
    return Farm(
      id: id,
      name: name,
      kind: draft.kind,
      status: FarmStatus.active,
    );
  }

  @override
  Future<Farm?> byId(FarmId id) async {
    final row = await _row(id);
    return row == null ? null : _toDomain(row);
  }

  @override
  Future<List<Farm>> all() async {
    final rows = await (database.select(
      database.farms,
    )..orderBy(_oldestFirst)).get();
    return rows.map(_toDomain).toList(growable: false);
  }

  @override
  Stream<List<Farm>> watchAll() {
    return (database.select(database.farms)..orderBy(_oldestFirst)).watch().map(
      (rows) => rows.map(_toDomain).toList(growable: false),
    );
  }

  @override
  Stream<List<FarmOverview>> watchOverviews() {
    return database
        .customSelect(
          'SELECT 1',
          readsFrom: {
            database.farms,
            database.flocks,
            database.dailyFlockLogs,
            database.flockSales,
          },
        )
        .watch()
        .asyncMap((_) => _loadOverviews())
        .distinct(_sameOverviews);
  }

  @override
  Future<void> update(FarmId id, {String? name, FarmKind? kind}) {
    return database.transaction(() async {
      final row = await _requireRow(id);
      final normalized = name == null ? null : normalizeFarmName(name);
      if (normalized != null) {
        if (normalized.isEmpty) {
          throw ArgumentError(CoreMessages.errorFarmNameRequired);
        }
        if (row.status == FarmStatus.active.storageValue) {
          await _ensureNameFree(normalized, except: id);
        }
      }
      if (kind == FarmKind.unspecified) {
        throw ArgumentError(CoreMessages.errorFarmKindRequired);
      }
      await (database.update(
        database.farms,
      )..where((farm) => farm.id.equals(id.value))).write(
        db.FarmsCompanion(
          name: normalized == null ? const Value.absent() : Value(normalized),
          kind: kind == null ? const Value.absent() : Value(kind.storageValue),
          updatedAt: Value(DateTime.now().toUtc()),
        ),
      );
    });
  }

  @override
  Future<void> archive(FarmId id) {
    return database.transaction(() async {
      await _requireRow(id);
      final active =
          await (database.select(database.flocks)
                ..where(
                  (flock) =>
                      flock.farmId.equals(id.value) &
                      flock.status.equals(flock_domain.FlockStatus.active.name),
                )
                ..limit(1))
              .getSingleOrNull();
      if (active != null) {
        throw StateError(CoreMessages.errorFarmArchiveActiveFlock);
      }
      await _setStatus(id, FarmStatus.archived);
    });
  }

  @override
  Future<void> reactivate(FarmId id) {
    return database.transaction(() async {
      final row = await _requireRow(id);
      await _ensureNameFree(normalizeFarmName(row.name), except: id);
      await _setStatus(id, FarmStatus.active);
    });
  }

  @override
  Future<void> delete(FarmId id) {
    return database.transaction(() async {
      await _requireRow(id);
      final flockCount = await _flockCount(id);
      if (flockCount > 0) {
        throw StateError(CoreMessages.errorFarmDeleteHasFlocks);
      }
      await (database.delete(
        database.farms,
      )..where((farm) => farm.id.equals(id.value))).go();
    });
  }

  @override
  Future<String?> notificationLabelForFlock(
    flock_domain.FlockId flockId,
  ) async {
    final flock = await (database.select(
      database.flocks,
    )..where((row) => row.id.equals(flockId.value))).getSingleOrNull();
    if (flock == null) return null;
    final activeFarms =
        await (database.select(database.farms)..where(
              (farm) => farm.status.equals(FarmStatus.active.storageValue),
            ))
            .get();
    if (activeFarms.length < 2) return null;
    for (final farm in activeFarms) {
      if (farm.id == flock.farmId) return normalizeFarmName(farm.name);
    }
    return null;
  }

  Future<db.Farm?> _row(FarmId id) {
    return (database.select(
      database.farms,
    )..where((farm) => farm.id.equals(id.value))).getSingleOrNull();
  }

  Future<db.Farm> _requireRow(FarmId id) async {
    final row = await _row(id);
    if (row == null) throw StateError(CoreMessages.errorFarmNotFound);
    return row;
  }

  Future<void> _ensureNameFree(String normalizedName, {FarmId? except}) async {
    final active =
        await (database.select(database.farms)..where(
              (farm) => farm.status.equals(FarmStatus.active.storageValue),
            ))
            .get();
    final taken = active.any(
      (farm) =>
          farm.id != except?.value &&
          normalizeFarmName(farm.name) == normalizedName,
    );
    if (taken) throw ArgumentError(CoreMessages.errorFarmNameDuplicate);
  }

  Future<void> _setStatus(FarmId id, FarmStatus status) async {
    await (database.update(
      database.farms,
    )..where((farm) => farm.id.equals(id.value))).write(
      db.FarmsCompanion(
        status: Value(status.storageValue),
        updatedAt: Value(DateTime.now().toUtc()),
      ),
    );
  }

  Future<int> _flockCount(FarmId id) async {
    final count = countAll();
    final row =
        await (database.selectOnly(database.flocks)
              ..addColumns([count])
              ..where(database.flocks.farmId.equals(id.value)))
            .getSingle();
    return row.read(count) ?? 0;
  }

  Future<List<FarmOverview>> _loadOverviews() async {
    final farms = await all();
    final flockRows = await database.select(database.flocks).get();
    final deadByFlock = <String, int>{};
    final mortalityRows = await database
        .customSelect(
          'SELECT flock_id, COALESCE(SUM(mortality_count), 0) AS dead '
          'FROM daily_flock_logs GROUP BY flock_id',
        )
        .get();
    for (final row in mortalityRows) {
      deadByFlock[row.read<String>('flock_id')] = row.read<int>('dead');
    }
    final soldByFlock = <String, int>{};
    final soldRows = await database
        .customSelect(
          'SELECT flock_id, COALESCE(SUM(birds), 0) AS sold '
          'FROM flock_sales GROUP BY flock_id',
        )
        .get();
    for (final row in soldRows) {
      soldByFlock[row.read<String>('flock_id')] = row.read<int>('sold');
    }

    return [
      for (final farm in farms)
        () {
          final own = flockRows.where((f) => f.farmId == farm.id.value);
          final activeRow = own
              .where((f) => f.status == flock_domain.FlockStatus.active.name)
              .firstOrNull;
          return FarmOverview(
            farm: farm,
            activeFlock: activeRow == null ? null : flockFromRow(activeRow),
            liveBirds: activeRow == null
                ? null
                : math.max(
                    0,
                    activeRow.initialBirds -
                        (deadByFlock[activeRow.id] ?? 0) -
                        (soldByFlock[activeRow.id] ?? 0),
                  ),
            flockCount: own.length,
          );
        }(),
    ];
  }

  bool _sameOverviews(List<FarmOverview> a, List<FarmOverview> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  Farm _toDomain(db.Farm row) {
    return Farm(
      id: FarmId(row.id),
      name: row.name,
      kind: FarmKind.parse(row.kind),
      status: FarmStatus.parse(row.status),
    );
  }
}
