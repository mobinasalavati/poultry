import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/database/app_database.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/core/security/biometric_service.dart';
import 'package:poultryfarm/core/security/key_store.dart';
import 'package:poultryfarm/core/security/pin_service.dart';
import 'package:poultryfarm/features/onboarding/application/onboarding_controller.dart';
import 'package:poultryfarm/features/onboarding/domain/onboarding_models.dart';

void main() {
  late AppDatabase database;
  late _FakeKeyStore keyStore;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    keyStore = _FakeKeyStore();
  });

  tearDown(() => database.close());

  test('initializes profile, database key, and hashed PIN locally', () async {
    final controller = OnboardingController(
      database: database,
      keyStore: keyStore,
      pinService: PinService(),
      biometricService: _FakeBiometricService(available: true),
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

  test('keeps PIN fallback when biometric hardware is unavailable', () async {
    final controller = OnboardingController(
      database: database,
      keyStore: keyStore,
      pinService: PinService(),
      biometricService: _FakeBiometricService(available: false),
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
        biometricService: _FakeBiometricService(available: true),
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
}

final class _FakeKeyStore implements SecureKeyStore {
  final _values = <String, String>{};

  @override
  Future<void> delete(String key) async => _values.remove(key);

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> write(String key, String value) async => _values[key] = value;
}

final class _FakeBiometricService implements BiometricService {
  _FakeBiometricService({required this.available});

  final bool available;

  @override
  Future<bool> authenticate(String localizedReason) async => available;

  @override
  Future<bool> isAvailable() async => available;
}
