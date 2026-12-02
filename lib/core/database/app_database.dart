import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../messages.dart';
import 'tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    AppProfiles,
    Farms,
    Flocks,
    DailyFlockLogs,
    FlockCloseouts,
    FinancialEntries,
    Payments,
    ScheduleItems,
    NotificationRecords,
    BackupRecords,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator migrator) => migrator.createAll(),
        // Drift runs onUpgrade outside any transaction and writes user_version
        // only afterwards, so the whole body is wrapped: a failure rolls every
        // step back and the database stays at the previous version.
        onUpgrade: (Migrator migrator, int from, int to) => transaction(
          () async {
            if (from < 2) {
              await migrator.addColumn(appProfiles, appProfiles.feedUnit);
              await migrator.addColumn(appProfiles, appProfiles.waterUnit);
            }
            if (from < 3) {
              await _migrateToV3(migrator);
            }
          },
        ),
      );

  Future<void> createActiveFlock(FlocksCompanion flock) {
    return transaction(() async {
      final activeFlocks = await (select(flocks)
            ..where(
              (row) =>
                  row.status.equals('active') &
                  row.farmId.equals(flock.farmId.value),
            ))
          .get();
      if (activeFlocks.isNotEmpty) {
        throw StateError(CoreMessages.errorFlockAlreadyActive);
      }
      await into(flocks).insert(flock);
    });
  }

  /// v2 -> v3: introduces farms. Everything that touches tables which already
  /// exist is raw SQL, because the typed accessors describe the v3 columns.
  Future<void> _migrateToV3(Migrator migrator) async {
    await migrator.addColumn(appProfiles, appProfiles.lastSelectedFarmId);
    await migrator.createTable(farms);
    final profile = await customSelect(
      'SELECT display_name FROM app_profiles ORDER BY created_at LIMIT 1',
    ).getSingleOrNull();
    final rawName = profile?.read<String>('display_name').trim() ?? '';
    final name = rawName.isEmpty ? CoreMessages.defaultFarmName : rawName;
    final farmId = const Uuid().v4();
    // No build.yaml: DateTimeColumns are stored as unix seconds.
    final nowSeconds = DateTime.now().toUtc().millisecondsSinceEpoch ~/ 1000;
    await customStatement(
      'INSERT INTO farms (id, name, kind, status, created_at, updated_at) '
      'VALUES (?, ?, ?, ?, ?, ?)',
      [farmId, name, 'unspecified', 'active', nowSeconds, nowSeconds],
    );
    await migrator.alterTable(
      TableMigration(
        flocks,
        newColumns: [flocks.farmId],
        columnTransformer: {flocks.farmId: Constant<String>(farmId)},
      ),
    );
    await customStatement(
      'UPDATE app_profiles SET last_selected_farm_id = ?',
      [farmId],
    );
    final duplicate = await customSelect(
      "SELECT farm_id FROM flocks WHERE status = 'active' "
      'GROUP BY farm_id HAVING COUNT(*) > 1 LIMIT 1',
    ).getSingleOrNull();
    if (duplicate != null) {
      throw StateError(CoreMessages.errorMigrationMultipleActiveFlocks);
    }
    await migrator.create(oneActiveFlockPerFarm);
  }
}
