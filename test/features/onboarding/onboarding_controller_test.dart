import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/database/app_database.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/core/security/pin_service.dart';
import 'package:poultryfarm/features/onboarding/application/onboarding_controller.dart';
import 'package:poultryfarm/features/onboarding/domain/onboarding_models.dart';
import '../../support/fakes.dart';

void main() {
  late AppDatabase database;
  late FakeKeyStore keyStore;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    keyStore = FakeKeyStore();
  });

  tearDown(() => database.close());

  test('initializes profile, database key, and hashed PIN locally', () async {
    final controller = OnboardingController(
      database: database,
      keyStore: keyStore,
      pinService: PinService(),
      biometricService: FakeBiometricService(available: true, authenticateSucceeds: true),
    );

    final result = await controller.initialize(
      const OnboardingDraft(
        displayName: 'مزرعه نمونه',
        pin: '۱۲۳۴',
        currencyUnit: CurrencyUnit.toman,
        enableBiometric: true,
      ),
    );

    expect(result.biometricEnabled, isTrue);
    expect(await keyStore.read(OnboardingController.databaseKeyStorageKey), isNotNull);
    final storedPin = await keyStore.read('auth.pin');
    expect(storedPin, isNotNull);
    expect(storedPin, isNot(contains('۱۲۳۴')));
    expect((await database.select(database.appProfiles).getSingle()).displayName, 'مزرعه نمونه');
  });

  test('adopts the lone flock-less farm a v2 upgrade left behind instead of '
      'adding a second one', () async {
    final now = DateTime.utc(2026, 1, 1);
    await database.into(database.farms).insert(
          FarmsCompanion.insert(
            id: 'phantom',
            name: 'مرغداری ۱',
            kind: 'unspecified',
            status: 'active',
            createdAt: now,
            updatedAt: now,
          ),
        );
    final controller = OnboardingController(
      database: database,
      keyStore: keyStore,
      pinService: PinService(),
      biometricService: FakeBiometricService(available: false, authenticateSucceeds: false),
    );

    await controller.initialize(
      const OnboardingDraft(
        displayName: 'مزرعه نمونه',
        pin: '1234',
        currencyUnit: CurrencyUnit.rial,
        enableBiometric: false,
      ),
    );

    final farm = await database.select(database.farms).getSingle();
    expect(farm.id, 'phantom');
    expect(farm.name, 'مزرعه نمونه');
    final profile = await database.select(database.appProfiles).getSingle();
    expect(profile.lastSelectedFarmId, 'phantom');
  });

  test('keeps PIN fallback when biometric hardware is unavailable', () async {
    final controller = OnboardingController(
      database: database,
      keyStore: keyStore,
      pinService: PinService(),
      biometricService: FakeBiometricService(available: false, authenticateSucceeds: false),
    );

    final result = await controller.initialize(
      const OnboardingDraft(
        displayName: 'مزرعه',
        pin: '1234',
        currencyUnit: CurrencyUnit.rial,
        enableBiometric: true,
      ),
    );

    expect(result.biometricEnabled, isFalse);
    expect(await keyStore.read('auth.pin'), isNotNull);
    final profile = await database.select(database.appProfiles).getSingle();
    expect(profile.currencyUnit, 'rial');
    expect(profile.biometricEnabled, isFalse);
  });

  test(
    'persists the chosen currency unit and biometric preference to the profile row',
    () async {
      final controller = OnboardingController(
        database: database,
        keyStore: keyStore,
        pinService: PinService(),
        biometricService: FakeBiometricService(available: true, authenticateSucceeds: true),
      );

      await controller.initialize(
        const OnboardingDraft(
          displayName: 'مزرعه نمونه',
          pin: '1234',
          currencyUnit: CurrencyUnit.rial,
          enableBiometric: true,
        ),
      );

      final profile = await database.select(database.appProfiles).getSingle();
      expect(profile.currencyUnit, 'rial');
      expect(profile.biometricEnabled, isTrue);
    },
  );

  test('creates the first farm named after the profile and selects it',
      () async {
    final controller = OnboardingController(
      database: database,
      keyStore: keyStore,
      pinService: PinService(),
      biometricService:
          FakeBiometricService(available: false, authenticateSucceeds: false),
    );

    await controller.initialize(
      const OnboardingDraft(
        displayName: '  مزرعه شمال ',
        pin: '1234',
        currencyUnit: CurrencyUnit.rial,
        enableBiometric: false,
      ),
    );

    final farm = await database.select(database.farms).getSingle();
    expect(farm.name, 'مزرعه شمال');
    expect(farm.kind, 'unspecified');
    expect(farm.status, 'active');
    final profile = await database.select(database.appProfiles).getSingle();
    expect(profile.lastSelectedFarmId, farm.id);
  });

  test('a failing farm insert writes nothing, profile included', () async {
    await database.customStatement(
      'CREATE TRIGGER fail_farm_insert BEFORE INSERT ON farms '
      "BEGIN SELECT RAISE(ABORT, 'boom'); END",
    );
    final controller = OnboardingController(
      database: database,
      keyStore: keyStore,
      pinService: PinService(),
      biometricService:
          FakeBiometricService(available: false, authenticateSucceeds: false),
    );

    await expectLater(
      controller.initialize(
        const OnboardingDraft(
          displayName: 'مزرعه',
          pin: '1234',
          currencyUnit: CurrencyUnit.rial,
          enableBiometric: false,
        ),
      ),
      throwsA(anything),
    );

    expect(await database.select(database.appProfiles).get(), isEmpty);
    expect(await database.select(database.farms).get(), isEmpty);
  });
}
