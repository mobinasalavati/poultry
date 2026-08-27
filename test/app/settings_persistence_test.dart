import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/database/app_database.dart';
import 'package:poultryfarm/core/database/tables.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/core/security/biometric_service.dart';
import 'package:poultryfarm/features/settings/application/settings_controller.dart';

void main() {
  late AppDatabase database;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() => database.close());

  Future<void> insertProfile({
    String currencyUnit = 'toman',
    bool biometricEnabled = false,
  }) async {
    final now = DateTime.utc(2026, 1, 1);
    await database.into(database.appProfiles).insert(
          AppProfilesCompanion.insert(
            id: 'profile-1',
            displayName: 'مزرعه',
            currencyUnit: Value(currencyUnit),
            biometricEnabled: Value(biometricEnabled),
            createdAt: now,
            updatedAt: now,
          ),
        );
  }

  Future<AppProfile> readProfile() =>
      (database.select(database.appProfiles)..limit(1)).getSingle();

  test('updateCurrency persists the new unit to the profile row', () async {
    await insertProfile(currencyUnit: 'toman');
    final controller = SettingsController(
      database: database,
      biometricService: _FakeBiometricService(available: false),
    );

    final ok = await controller.updateCurrency(CurrencyUnit.rial);

    expect(ok, isTrue);
    final profile = await readProfile();
    expect(profile.currencyUnit, 'rial');
    expect(AppProfileCurrency.parse(profile.currencyUnit), AppProfileCurrency.rial);
  });

  test('updateCurrency bumps updatedAt', () async {
    await insertProfile();
    final before = (await readProfile()).updatedAt;
    final controller = SettingsController(
      database: database,
      biometricService: _FakeBiometricService(available: false),
    );

    await controller.updateCurrency(CurrencyUnit.rial);

    final after = (await readProfile()).updatedAt;
    expect(after.isAfter(before), isTrue);
  });

  test('updateCurrency returns false when no profile exists', () async {
    final controller = SettingsController(
      database: database,
      biometricService: _FakeBiometricService(available: false),
    );

    expect(await controller.updateCurrency(CurrencyUnit.rial), isFalse);
  });

  test('updateBiometric persists when biometrics are available', () async {
    await insertProfile(biometricEnabled: false);
    final controller = SettingsController(
      database: database,
      biometricService: _FakeBiometricService(available: true),
    );

    final ok = await controller.updateBiometric(true);

    expect(ok, isTrue);
    final profile = await readProfile();
    expect(profile.biometricEnabled, isTrue);
  });

  test('updateBiometric returns false when enabling but biometrics unavailable',
      () async {
    await insertProfile(biometricEnabled: false);
    final controller = SettingsController(
      database: database,
      biometricService: _FakeBiometricService(available: false),
    );

    final ok = await controller.updateBiometric(true);

    expect(ok, isFalse);
    expect((await readProfile()).biometricEnabled, isFalse);
  });

  test('updateBiometric returns false when no profile exists', () async {
    final controller = SettingsController(
      database: database,
      biometricService: _FakeBiometricService(available: true),
    );

    expect(await controller.updateBiometric(true), isFalse);
  });
}

final class _FakeBiometricService implements BiometricService {
  _FakeBiometricService({required this.available});

  final bool available;

  @override
  Future<bool> authenticate(String localizedReason) async => false;

  @override
  Future<bool> isAvailable() async => available;
}
