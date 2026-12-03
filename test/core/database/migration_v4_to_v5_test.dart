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
  water_unit, locale, biometric_enabled, last_selected_farm_id, created_at,
  updated_at)
VALUES ('profile-1', 'مزرعه', 'rial', 'kilogram', 'liter', 'fa', 0,
  'farm-1', 1700000000, 1700000000)''';

  void seedV4(dynamic raw) {
    raw.execute(profileInsert);
    raw.execute(
      'INSERT INTO farms (id, name, kind, status, created_at, updated_at) '
      "VALUES ('farm-1', 'مزرعه', 'owned', 'active', 1700000000, 1700000000)",
    );
    raw.execute(
      'INSERT INTO flocks (id, farm_id, name, initial_birds, arrival_date, '
      'status, created_at, updated_at) '
      "VALUES ('f-1', 'farm-1', 'گله', 100, 1700000000, 'completed', "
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
      "VALUES ('fin-1', 'f-1', 'saleIncome', 5000000, 'income', 1700086400, "
      "'cash', 'فروش', 1700086400)",
    );
    raw.execute(
      'INSERT INTO flock_sales (id, flock_id, sale_date, birds, '
      'total_weight_kg, total_amount_rial, financial_entry_id, entry_adopted, '
      'note, created_at, updated_at) '
      "VALUES ('sale-1', 'f-1', 1700086400, 10, 20.0, 5000000, 'fin-1', 0, "
      'NULL, 1700086400, 1700086400)',
    );
  }

  Future<int> count(AppDatabase db, String table) async {
    final row = await db
        .customSelect('SELECT COUNT(*) AS c FROM $table')
        .getSingle();
    return row.read<int>('c');
  }

  test('a v4 database keeps every row; its entries become unreviewed with '
      'no counterparty', () async {
    final schema = await verifier.schemaAt(4);
    seedV4(schema.rawDatabase);
    final db = AppDatabase(schema.newConnection());
    addTearDown(db.close);

    expect(await count(db, 'farms'), 1);
    expect(await count(db, 'flocks'), 1);
    expect(await count(db, 'daily_flock_logs'), 1);
    expect(await count(db, 'financial_entries'), 1);
    expect(await count(db, 'flock_sales'), 1);
    final entry = await db.select(db.financialEntries).getSingle();
    expect(entry.settlementState, 'unreviewed');
    expect(entry.counterpartyId, isNull);
    expect(entry.amountRial, 5000000);
    expect(await count(db, 'counterparties'), 0);
    expect(await count(db, 'settlements'), 0);
    expect(await count(db, 'settlement_allocations'), 0);
  });

  test('the v4 to v5 step produces exactly the v5 schema', () async {
    final schema = await verifier.schemaAt(4);
    seedV4(schema.rawDatabase);
    final db = AppDatabase(schema.newConnection());
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, 5);
  });

  test('a v2 database upgrades straight to v5 with its data', () async {
    final schema = await verifier.schemaAt(2);
    final raw = schema.rawDatabase;
    raw.execute(
      'INSERT INTO app_profiles (id, display_name, currency_unit, feed_unit, '
      'water_unit, locale, biometric_enabled, created_at, updated_at) '
      "VALUES ('profile-1', 'مزرعه شمال', 'rial', 'kilogram', 'liter', 'fa', "
      '0, 1700000000, 1700000000)',
    );
    raw.execute(
      'INSERT INTO flocks (id, name, initial_birds, arrival_date, status, '
      'created_at, updated_at) '
      "VALUES ('f-1', 'گله', 100, 1700000000, 'active', 1700000000, "
      '1700000000)',
    );
    raw.execute(
      'INSERT INTO financial_entries (id, flock_id, category, amount_rial, '
      'direction, entry_date, payment_method, note, created_at) '
      "VALUES ('fin-1', 'f-1', 'feed', 123456, 'expense', 1700086400, "
      "'cash', 'یادداشت', 1700086400)",
    );

    final db = AppDatabase(schema.newConnection());
    addTearDown(db.close);

    final entry = await db.select(db.financialEntries).getSingle();
    expect(entry.amountRial, 123456);
    expect(entry.settlementState, 'unreviewed');
    expect(await count(db, 'flock_sales'), 0);
    expect(await count(db, 'counterparties'), 0);
  });

  test('the payments table is gone, even when it held a row', () async {
    final schema = await verifier.schemaAt(4);
    final raw = schema.rawDatabase;
    seedV4(raw);
    raw.execute(
      'INSERT INTO payments (id, financial_entry_id, amount_rial, paid_at, '
      "status) VALUES ('pay-1', 'fin-1', 100, NULL, 'pending')",
    );
    final db = AppDatabase(schema.newConnection());
    addTearDown(db.close);

    final tables = await db
        .customSelect("SELECT name FROM sqlite_master WHERE type = 'table'")
        .get();
    expect(
      tables.map((row) => row.read<String>('name')),
      isNot(contains('payments')),
    );
    expect(await count(db, 'financial_entries'), 1);
  });

  test('a failed v5 step leaves the v4 database untouched', () async {
    final schema = await verifier.schemaAt(4);
    final raw = schema.rawDatabase;
    seedV4(raw);
    raw.execute('CREATE TABLE settlements (x INTEGER)');

    final db = AppDatabase(schema.newConnection());
    addTearDown(db.close);

    await expectLater(db.select(db.flocks).get(), throwsA(anything));

    final version = raw.select('PRAGMA user_version').first.values.first;
    expect(version, 4);
    final columns = raw
        .select('PRAGMA table_info(financial_entries)')
        .map((row) => row['name'])
        .toList();
    expect(columns, isNot(contains('settlement_state')));
  });
}
