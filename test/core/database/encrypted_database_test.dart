import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/database/app_database.dart';
import 'package:poultryfarm/core/database/encrypted_database_driver.dart';

void main() {
  late Directory temporaryDirectory;

  setUp(() async {
    temporaryDirectory = await Directory.systemTemp.createTemp('poultryfarm-db-');
  });

  tearDown(() async {
    if (temporaryDirectory.existsSync()) {
      await temporaryDirectory.delete(recursive: true);
    }
  });

  Future<AppDatabase> openDatabase(String key) async {
    final database = AppDatabase(
      EncryptedDatabaseDriver.open(
        file: File('${temporaryDirectory.path}/farm.db'),
        key: key,
      ),
    );
    await database.customSelect('SELECT count(*) FROM sqlite_master').get();
    return database;
  }

  test('encrypted database opens, writes, reads, and closes', () async {
    final database = await openDatabase('correct-key');
    addTearDown(database.close);

    final profile = AppProfile(
      id: 'profile-1',
      displayName: 'مزرعه نمونه',
      currencyUnit: 'rial',
      feedUnit: 'kilogram',
      waterUnit: 'liter',
      locale: 'fa',
      biometricEnabled: false,
      createdAt: DateTime.utc(2026, 1, 1),
      updatedAt: DateTime.utc(2026, 1, 1),
      schemaVersion: 1,
    );

    await database.into(database.appProfiles).insert(profile);
    final savedProfile = await database.select(database.appProfiles).getSingle();

    expect(savedProfile.id, profile.id);
    expect(savedProfile.displayName, profile.displayName);
    expect(savedProfile.currencyUnit, profile.currencyUnit);
    expect(savedProfile.locale, profile.locale);
    expect(savedProfile.biometricEnabled, profile.biometricEnabled);
    expect(savedProfile.createdAt.toUtc(), profile.createdAt);
    expect(savedProfile.updatedAt.toUtc(), profile.updatedAt);
    expect(savedProfile.schemaVersion, profile.schemaVersion);
  });

  test('wrong key cannot read the encrypted database', () async {
    final correctDatabase = await openDatabase('correct-key');
    await correctDatabase.close();

    final wrongDatabase = AppDatabase(
      EncryptedDatabaseDriver.open(
        file: File('${temporaryDirectory.path}/farm.db'),
        key: 'wrong-key',
      ),
    );
    addTearDown(wrongDatabase.close);

    await expectLater(
      wrongDatabase.select(wrongDatabase.appProfiles).get(),
      throwsA(anything),
    );
  });
}
