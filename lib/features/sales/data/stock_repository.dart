import 'dart:math' as math;

import 'package:drift/drift.dart' show Variable;

import '../../../core/database/app_database.dart' as db;
import '../../flocks/domain/flock_models.dart';

/// Live-bird figures that account for sales as well as mortality.
abstract interface class StockRepository {
  /// `initialBirds − Σ mortality − Σ sold` over the whole cycle, never below 0.
  Future<int> liveBirds(FlockId flockId);

  /// Birds sold in the whole cycle (Σ of the flock's sale rows).
  Future<int> soldBirds(FlockId flockId);

  /// [soldBirds] as a stream; reads only `flock_sales`.
  Stream<int> watchSoldBirds(FlockId flockId);
}

final class DriftStockRepository implements StockRepository {
  DriftStockRepository(this.database);

  final db.AppDatabase database;

  @override
  Future<int> liveBirds(FlockId flockId) async {
    final flock = await (database.select(
      database.flocks,
    )..where((row) => row.id.equals(flockId.value))).getSingleOrNull();
    if (flock == null) return 0;
    final dead = await database
        .customSelect(
          'SELECT COALESCE(SUM(mortality_count), 0) AS n '
          'FROM daily_flock_logs WHERE flock_id = ?',
          variables: [_text(flockId)],
        )
        .getSingle();
    final sold = await soldBirds(flockId);
    return math.max(0, flock.initialBirds - dead.read<int>('n') - sold);
  }

  @override
  Future<int> soldBirds(FlockId flockId) async {
    final row = await database
        .customSelect(
          'SELECT COALESCE(SUM(birds), 0) AS n FROM flock_sales '
          'WHERE flock_id = ?',
          variables: [_text(flockId)],
        )
        .getSingle();
    return row.read<int>('n');
  }

  @override
  Stream<int> watchSoldBirds(FlockId flockId) {
    return database
        .customSelect(
          'SELECT COALESCE(SUM(birds), 0) AS n FROM flock_sales '
          'WHERE flock_id = ?',
          variables: [_text(flockId)],
          readsFrom: {database.flockSales},
        )
        .watchSingle()
        .map((row) => row.read<int>('n'))
        .distinct();
  }

  Variable<String> _text(FlockId id) => Variable<String>(id.value);
}
