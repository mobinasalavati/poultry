import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../domain/farm_models.dart';

/// Persists which farm the user last worked in.
abstract interface class FarmSelectionStore {
  Future<FarmId?> read();

  /// Stores [id] (null clears it). Does nothing while no profile row exists.
  Future<void> write(FarmId? id);
}

final class DriftFarmSelectionStore implements FarmSelectionStore {
  DriftFarmSelectionStore(this.database);

  final AppDatabase database;

  @override
  Future<FarmId?> read() async {
    final row = await (database.select(
      database.appProfiles,
    )..limit(1)).getSingleOrNull();
    final id = row?.lastSelectedFarmId;
    return id == null ? null : FarmId(id);
  }

  @override
  Future<void> write(FarmId? id) async {
    await database
        .update(database.appProfiles)
        .write(AppProfilesCompanion(lastSelectedFarmId: Value(id?.value)));
  }
}
