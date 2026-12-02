import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/database/app_database.dart';

import '../../generated_migrations/schema.dart';

void main() {
  late SchemaVerifier verifier;

  setUpAll(() {
    verifier = SchemaVerifier(GeneratedHelper());
  });

  const profileInsert = '''
INSERT INTO app_profiles (id, display_name, currency_unit, feed_unit,
  water_unit, locale, biometric_enabled, created_at, updated_at)
VALUES ('profile-1', 'مزرعه', 'rial', 'kilogram', 'liter', 'fa', 0,
  1700000000, 1700000000)''';

  void seedV3(dynamic raw) {
    raw.execute(profileInsert);
    raw.execute(
      'INSERT INTO farms (id, name, kind, status, created_at, updated_at) '
      "VALUES ('farm-1', 'مزرعه', 'owned', 'active', 1700000000, 1700000000)",
    );
    raw.execute(
      'INSERT INTO flocks (id, farm_id, name, initial_birds, arrival_date, '
      'status, created_at, updated_at) '
      "VALUES ('f-1', 'farm-1', 'گله', 100, 1700000000, 'active', "
      '1700000000, 1700000000)',
    );
    raw.execute(
      'INSERT INTO daily_flock_logs (id, flock_id, log_date, mortality_count, '
      'feed_kg, water_liters, last_edited_at) '
      "VALUES ('log-1', 'f-1', 1700086400, 2, 10.5, 20.5, 1700086400)",
    );
    raw.execute(
      'INSERT INTO financial_entries (id, flock_id, category, amount_rial, '
      'direction, entry_date, payment_method, note, created_at) '
      "VALUES ('fin-1', 'f-1', 'feed', 123456, 'expense', 1700086400, "
      "'cash', 'یادداشت', 1700086400)",
    );
  }

  Future<int> count(AppDatabase db, String table) async {
    final row = await db
        .customSelect('SELECT COUNT(*) AS c FROM $table')
        .getSingle();
    return row.read<int>('c');
  }

  test('a v3 database keeps every row and gains an empty flock_sales table',
      () async {
    final schema = await verifier.schemaAt(3);
    seedV3(schema.rawDatabase);
    final db = AppDatabase(schema.newConnection());
    addTearDown(db.close);

    expect(await count(db, 'farms'), 1);
    expect(await count(db, 'flocks'), 1);
    expect(await count(db, 'daily_flock_logs'), 1);
    expect(await count(db, 'financial_entries'), 1);
    expect(await count(db, 'flock_sales'), 0);
  });

  test('the v3 to v4 step produces exactly the v4 schema', () async {
    final schema = await verifier.schemaAt(3);
    seedV3(schema.rawDatabase);
    final db = AppDatabase(schema.newConnection());
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, 4);
  });

  test('a v2 database upgrades straight to v4 with its data', () async {
    final schema = await verifier.schemaAt(2);
    final raw = schema.rawDatabase;
    raw.execute(profileInsert.replaceAll("'مزرعه'", "'مزرعه شمال'"));
    raw.execute(
      'INSERT INTO flocks (id, name, initial_birds, arrival_date, status, '
      'created_at, updated_at) '
      "VALUES ('f-1', 'گله', 100, 1700000000, 'active', 1700000000, "
      '1700000000)',
    );
    raw.execute(
      'INSERT INTO daily_flock_logs (id, flock_id, log_date, mortality_count, '
      'feed_kg, water_liters, last_edited_at) '
      "VALUES ('log-1', 'f-1', 1700086400, 2, 10.5, 20.5, 1700086400)",
    );
    raw.execute(
      'INSERT INTO financial_entries (id, flock_id, category, amount_rial, '
      'direction, entry_date, payment_method, note, created_at) '
      "VALUES ('fin-1', 'f-1', 'feed', 123456, 'expense', 1700086400, "
      "'cash', 'یادداشت', 1700086400)",
    );

    final db = AppDatabase(schema.newConnection());
    addTearDown(db.close);

    final farm = await db.select(db.farms).getSingle();
    expect(farm.name, 'مزرعه شمال');
    final flock = await db.select(db.flocks).getSingle();
    expect(flock.farmId, farm.id);
    expect(await count(db, 'daily_flock_logs'), 1);
    expect(await count(db, 'financial_entries'), 1);
    expect(await count(db, 'flock_sales'), 0);
  });

  test('a failed v4 step leaves the v3 database untouched', () async {
    final schema = await verifier.schemaAt(3);
    final raw = schema.rawDatabase;
    seedV3(raw);
    raw.execute('CREATE TABLE flock_sales (x INTEGER)');

    final db = AppDatabase(schema.newConnection());
    addTearDown(db.close);

    await expectLater(db.select(db.flocks).get(), throwsA(anything));

    final version = raw.select('PRAGMA user_version').first.values.first;
    expect(version, 3);
    expect(raw.select('SELECT id FROM flocks').length, 1);
    expect(raw.select('SELECT id FROM financial_entries').length, 1);
    final columns = raw
        .select('PRAGMA table_info(flock_sales)')
        .map((r) => r['name'])
        .toList();
    expect(columns, ['x']);
  });
}
