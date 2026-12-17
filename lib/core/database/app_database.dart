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
    FlockSales,
    Counterparties,
    Settlements,
    SettlementAllocations,
    ScheduleItems,
    NotificationRecords,
    BackupRecords,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  /// The schema version this build migrates to (also read before opening, to
  /// snapshot an older database file first).
  static const currentSchemaVersion = 5;

  @override
  int get schemaVersion => currentSchemaVersion;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator migrator) => migrator.createAll(),
        // Drift runs onUpgrade outside any transaction and writes user_version
        // only afterwards, so the whole body is wrapped: a failure rolls every
        // step back and the database stays at the previous version.
        //
        // Every step is frozen raw SQL guarded by `from < n && to >= n`: a step
        // never reads the Dart table classes (which always describe the newest
        // schema), and `SchemaVerifier.migrateAndValidate(db, n)` stops at n.
        onUpgrade: (Migrator migrator, int from, int to) => transaction(
          () async {
            if (from < 2 && to >= 2) {
              await _migrateToV2();
            }
            if (from < 3 && to >= 3) {
              await _migrateToV3();
            }
            if (from < 4 && to >= 4) {
              await _migrateToV4();
            }
            if (from < 5 && to >= 5) {
              await _migrateToV5();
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

  /// v4 -> v5: counterparties and settlements. Frozen raw SQL (the v5 snapshot
  /// in `drift_schemas/drift_schema_v5.json`). Existing entries become
  /// `unreviewed` (the column default) and outside every balance; the unused
  /// `payments` table is dropped (nothing in the app ever wrote it).
  Future<void> _migrateToV5() async {
    await customStatement(
      'CREATE TABLE counterparties (id TEXT NOT NULL, name TEXT NOT NULL, '
      'phone TEXT NULL, note TEXT NULL, status TEXT NOT NULL, '
      'created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL, '
      'PRIMARY KEY (id))',
    );
    await customStatement(
      'CREATE TABLE settlements (id TEXT NOT NULL, direction TEXT NOT NULL, '
      'counterparty_id TEXT NULL REFERENCES counterparties (id), '
      'settled_on INTEGER NOT NULL, amount_rial INTEGER NOT NULL, '
      'method TEXT NOT NULL, note TEXT NULL, '
      'origin_entry_id TEXT NULL REFERENCES financial_entries (id), '
      'created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL, '
      'PRIMARY KEY (id))',
    );
    await customStatement(
      'CREATE TABLE settlement_allocations (id TEXT NOT NULL, '
      'settlement_id TEXT NOT NULL REFERENCES settlements (id), '
      'financial_entry_id TEXT NOT NULL REFERENCES financial_entries (id), '
      'amount_rial INTEGER NOT NULL, PRIMARY KEY (id), '
      'UNIQUE (settlement_id, financial_entry_id))',
    );
    await customStatement(
      'CREATE INDEX settlement_allocations_entry '
      'ON settlement_allocations (financial_entry_id)',
    );
    await customStatement(
      'ALTER TABLE financial_entries ADD COLUMN counterparty_id TEXT NULL '
      'REFERENCES counterparties (id)',
    );
    await customStatement(
      'ALTER TABLE financial_entries ADD COLUMN settlement_state TEXT NOT NULL '
      "DEFAULT 'unreviewed'",
    );
    await customStatement('DROP TABLE payments');
  }

  /// v3 -> v4: staged sales. Frozen raw SQL (the v4 snapshot in
  /// `drift_schemas/drift_schema_v4.json`); no existing table is touched.
  Future<void> _migrateToV4() async {
    await customStatement(
      'CREATE TABLE flock_sales (id TEXT NOT NULL, '
      'flock_id TEXT NOT NULL REFERENCES flocks (id), '
      'sale_date INTEGER NOT NULL, birds INTEGER NOT NULL, '
      'total_weight_kg REAL NULL, total_amount_rial INTEGER NOT NULL, '
      'financial_entry_id TEXT NOT NULL REFERENCES financial_entries (id), '
      'entry_adopted INTEGER NOT NULL DEFAULT 0 '
      'CHECK (entry_adopted IN (0, 1)), note TEXT NULL, '
      'created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL, '
      'PRIMARY KEY (id), UNIQUE (financial_entry_id))',
    );
    await customStatement(
      'CREATE INDEX flock_sales_flock ON flock_sales (flock_id)',
    );
  }

  /// v1 -> v2: feed and water units on the profile.
  Future<void> _migrateToV2() async {
    await customStatement(
      'ALTER TABLE app_profiles ADD COLUMN feed_unit TEXT NOT NULL '
      "DEFAULT 'kilogram'",
    );
    await customStatement(
      'ALTER TABLE app_profiles ADD COLUMN water_unit TEXT NOT NULL '
      "DEFAULT 'liter'",
    );
  }

  /// v2 -> v3: introduces farms. Frozen raw SQL (the DDL is the v3 snapshot in
  /// `drift_schemas/drift_schema_v3.json`). Foreign keys are off in this
  /// database, so `flocks` is rebuilt create-new -> copy -> drop-old -> rename.
  Future<void> _migrateToV3() async {
    await customStatement(
      'ALTER TABLE app_profiles ADD COLUMN last_selected_farm_id TEXT NULL',
    );
    await customStatement(
      'CREATE TABLE farms (id TEXT NOT NULL, name TEXT NOT NULL, '
      'kind TEXT NOT NULL, status TEXT NOT NULL, created_at INTEGER NOT NULL, '
      'updated_at INTEGER NOT NULL, PRIMARY KEY (id))',
    );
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
    await customStatement(
      'CREATE TABLE flocks_new (id TEXT NOT NULL, '
      'farm_id TEXT NOT NULL REFERENCES farms (id), name TEXT NOT NULL, '
      'initial_birds INTEGER NOT NULL, arrival_date INTEGER NOT NULL, '
      'status TEXT NOT NULL, created_at INTEGER NOT NULL, '
      'updated_at INTEGER NOT NULL, PRIMARY KEY (id))',
    );
    await customStatement(
      'INSERT INTO flocks_new (id, farm_id, name, initial_birds, '
      'arrival_date, status, created_at, updated_at) '
      'SELECT id, ?, name, initial_birds, arrival_date, status, created_at, '
      'updated_at FROM flocks',
      [farmId],
    );
    await customStatement('DROP TABLE flocks');
    await customStatement('ALTER TABLE flocks_new RENAME TO flocks');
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
    await customStatement(
      'CREATE UNIQUE INDEX one_active_flock_per_farm ON flocks (farm_id) '
      "WHERE status = 'active'",
    );
  }
}
