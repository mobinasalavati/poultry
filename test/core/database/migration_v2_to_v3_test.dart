import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/database/app_database.dart';
import 'package:poultryfarm/core/messages.dart';

import '../../generated_migrations/schema.dart';

/// Only the v2 schema is snapshotted (`drift_schemas/drift_schema_v2.json`);
/// the app shipped v1 before the snapshot tooling existed, so a v1 -> v3 test
/// has no starting schema to open. The v1 -> v2 step itself is a pair of
/// `addColumn` calls that the v2 -> v3 tests below leave untouched.
void main() {
  late SchemaVerifier verifier;

  setUpAll(() {
    verifier = SchemaVerifier(GeneratedHelper());
  });

  const profileInsert = '''
INSERT INTO app_profiles (id, display_name, currency_unit, feed_unit,
  water_unit, locale, biometric_enabled, created_at, updated_at)
VALUES ('profile-1', ?, 'rial', 'kilogram', 'liter', 'fa', 0, 1700000000,
  1700000000)''';

  void insertFlock(
    dynamic raw,
    String id,
    String status, {
    int arrival = 1700000000,
  }) {
    raw.execute(
      'INSERT INTO flocks (id, name, initial_birds, arrival_date, status, '
      'created_at, updated_at) VALUES (?, ?, 100, ?, ?, 1700000000, '
      '1700000000)',
      [id, 'گله $id', arrival, status],
    );
  }

  Future<int> count(AppDatabase db, String table) async {
    final row = await db
        .customSelect('SELECT COUNT(*) AS c FROM $table')
        .getSingle();
    return row.read<int>('c');
  }

  test('legacy flocks and records move into one default farm named after '
      'the profile', () async {
    final schema = await verifier.schemaAt(2);
    final raw = schema.rawDatabase;
    raw.execute(profileInsert, ['مزرعه شمال']);
    insertFlock(raw, 'f-active', 'active');
    insertFlock(raw, 'f-done', 'completed');
    raw.execute(
      'INSERT INTO daily_flock_logs (id, flock_id, log_date, mortality_count, '
      'feed_kg, water_liters, last_edited_at) '
      "VALUES ('log-1', 'f-active', 1700086400, 2, 10.5, 20.5, 1700086400)",
    );
    raw.execute(
      'INSERT INTO financial_entries (id, flock_id, category, amount_rial, '
      'direction, entry_date, payment_method, note, created_at) '
      "VALUES ('fin-1', 'f-active', 'feed', 123456, 'expense', 1700086400, "
      "'cash', 'یادداشت', 1700086400)",
    );
    raw.execute(
      'INSERT INTO schedule_items (id, flock_id, kind, title, scheduled_at, '
      'status, created_at, updated_at) '
      "VALUES ('s-1', 'f-active', 'vaccine', 'واکسن', 1700172800, "
      "'pending', 1700000000, 1700000000)",
    );

    final db = AppDatabase(schema.newConnection());
    addTearDown(db.close);

    final farms = await db.select(db.farms).get();
    expect(farms, hasLength(1));
    expect(farms.single.name, 'مزرعه شمال');
    expect(farms.single.kind, 'unspecified');
    expect(farms.single.status, 'active');

    final flocks = await db.select(db.flocks).get();
    expect(flocks, hasLength(2));
    expect(flocks.every((f) => f.farmId == farms.single.id), isTrue);

    final profile = await db.select(db.appProfiles).getSingle();
    expect(profile.lastSelectedFarmId, farms.single.id);

    expect(await count(db, 'daily_flock_logs'), 1);
    expect(await count(db, 'financial_entries'), 1);
    expect(await count(db, 'schedule_items'), 1);
    final entry = await db.select(db.financialEntries).getSingle();
    expect(entry.amountRial, 123456);
    expect(entry.note, 'یادداشت');
    expect(
      entry.entryDate.toUtc(),
      DateTime.fromMillisecondsSinceEpoch(1700086400 * 1000, isUtc: true),
    );
  });

  test(
    'the migrated schema, including the partial index, matches v3',
    () async {
      final schema = await verifier.schemaAt(2);
      schema.rawDatabase.execute(profileInsert, ['مزرعه']);
      insertFlock(schema.rawDatabase, 'f-active', 'active');
      final db = AppDatabase(schema.newConnection());
      addTearDown(db.close);
      await verifier.migrateAndValidate(db, 3);
    },
  );

  test('no profile row → default name and no selection write', () async {
    final schema = await verifier.schemaAt(2);
    insertFlock(schema.rawDatabase, 'f-active', 'active');
    final db = AppDatabase(schema.newConnection());
    addTearDown(db.close);

    final farm = await db.select(db.farms).getSingle();
    expect(farm.name, CoreMessages.defaultFarmName);
    expect(await count(db, 'app_profiles'), 0);
  });

  test('blank display name → default name', () async {
    final schema = await verifier.schemaAt(2);
    schema.rawDatabase.execute(profileInsert, ['   ']);
    final db = AppDatabase(schema.newConnection());
    addTearDown(db.close);

    final farm = await db.select(db.farms).getSingle();
    expect(farm.name, CoreMessages.defaultFarmName);
  });

  test('zero flocks → still exactly one farm', () async {
    final schema = await verifier.schemaAt(2);
    schema.rawDatabase.execute(profileInsert, ['مزرعه']);
    final db = AppDatabase(schema.newConnection());
    addTearDown(db.close);

    expect(await count(db, 'farms'), 1);
    expect(await count(db, 'flocks'), 0);
  });

  test('second active flock in the same farm is rejected by the database '
      'itself', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final now = DateTime.utc(2026, 1, 1);
    for (final id in ['farm-a', 'farm-b']) {
      await db
          .into(db.farms)
          .insert(
            FarmsCompanion.insert(
              id: id,
              name: id,
              kind: 'owned',
              status: 'active',
              createdAt: now,
              updatedAt: now,
            ),
          );
    }
    FlocksCompanion flock(String id, String farm, String status) =>
        FlocksCompanion.insert(
          id: id,
          farmId: farm,
          name: id,
          initialBirds: 10,
          arrivalDate: now,
          status: status,
          createdAt: now,
          updatedAt: now,
        );

    await db.into(db.flocks).insert(flock('a1', 'farm-a', 'active'));
    await expectLater(
      db.into(db.flocks).insert(flock('a2', 'farm-a', 'active')),
      throwsA(anything),
    );
    await db.into(db.flocks).insert(flock('b1', 'farm-b', 'active'));
    await db.into(db.flocks).insert(flock('a3', 'farm-a', 'completed'));
    expect(await count(db, 'flocks'), 3);
  });

  test('createActiveFlock rejects per farm only', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final now = DateTime.utc(2026, 1, 1);
    for (final id in ['farm-a', 'farm-b']) {
      await db
          .into(db.farms)
          .insert(
            FarmsCompanion.insert(
              id: id,
              name: id,
              kind: 'owned',
              status: 'active',
              createdAt: now,
              updatedAt: now,
            ),
          );
    }
    FlocksCompanion flock(String id, String farm) => FlocksCompanion.insert(
      id: id,
      farmId: farm,
      name: id,
      initialBirds: 10,
      arrivalDate: now,
      status: 'active',
      createdAt: now,
      updatedAt: now,
    );

    await db.createActiveFlock(flock('a1', 'farm-a'));
    await db.createActiveFlock(flock('b1', 'farm-b'));
    await expectLater(
      db.createActiveFlock(flock('a2', 'farm-a')),
      throwsA(
        isA<StateError>().having(
          (e) => e.message,
          'message',
          CoreMessages.errorFlockAlreadyActive,
        ),
      ),
    );
  });

  test('a failed upgrade rolls back completely', () async {
    final schema = await verifier.schemaAt(2);
    final raw = schema.rawDatabase;
    raw.execute(profileInsert, ['مزرعه']);
    insertFlock(raw, 'f-1', 'active');
    insertFlock(raw, 'f-2', 'active');

    final db = AppDatabase(schema.newConnection());
    addTearDown(db.close);

    await expectLater(db.select(db.flocks).get(), throwsA(isA<StateError>()));

    final version = raw.select('PRAGMA user_version').first.values.first;
    expect(version, 2);
    final tables = raw
        .select("SELECT name FROM sqlite_master WHERE type = 'table'")
        .map((r) => r['name'])
        .toSet();
    expect(tables, isNot(contains('farms')));
    final flockColumns = raw
        .select('PRAGMA table_info(flocks)')
        .map((r) => r['name'])
        .toSet();
    expect(flockColumns, isNot(contains('farm_id')));
    expect(raw.select('SELECT id FROM flocks').length, 2);
    expect(raw.select('SELECT id FROM app_profiles').length, 1);
  });
}
