import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app.dart';
import 'package:poultryfarm/core/database/app_database.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/core/security/pin_service.dart';
import 'package:poultryfarm/features/onboarding/application/onboarding_controller.dart';
import 'package:poultryfarm/features/onboarding/domain/onboarding_models.dart';
import '../support/fakes.dart';

// `_AppSession`, `_StartupContent`, and `_StartupContentState` are private to
// lib/app/app.dart and `_AppSession.open()` does real filesystem/secure-
// storage I/O that isn't practically fakeable from a widget test, so a full
// App -> onboarding -> AppShell widget test is out of reach here (see
// task-1-report.md's fix-wave notes for why). What *is* directly reachable
// and exercises the real risk from plan-011's final review Critical 1 is
// `loadProfileOverrides`, the exact function `_StartupContentState`'s
// post-onboarding refresh calls to escape the stale pre-onboarding session
// snapshot. This drives it through the real `OnboardingController.initialize`
// write path, then reads it back exactly as the refresh does.
void main() {
  late AppDatabase database;
  late FakeKeyStore keyStore;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    keyStore = FakeKeyStore();
  });

  tearDown(() => database.close());

  test('returns null before onboarding has written a profile', () async {
    expect(await loadProfileOverrides(database), isNull);
  });

  test(
    'reflects the currency and biometric preference chosen during onboarding, '
    'not a stale pre-onboarding default',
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

      final overrides = await loadProfileOverrides(database);

      expect(overrides, isNotNull);
      expect(overrides!.farmName, 'مزرعه نمونه');
      // This is the exact assertion that would have caught plan-011's final-
      // review Critical 1: before the fix, the post-onboarding shell kept
      // reading the pre-onboarding `_AppSession` snapshot (always
      // CurrencyUnit.toman / biometricEnabled: false on first run) instead of
      // this freshly re-read value.
      expect(overrides.currencyUnit, CurrencyUnit.rial);
      expect(overrides.biometricEnabled, isTrue);
    },
  );

  test(
    'keeps biometricEnabled false when the device does not support it, '
    'even though the farmer opted in',
    () async {
      final controller = OnboardingController(
        database: database,
        keyStore: keyStore,
        pinService: PinService(),
        biometricService: FakeBiometricService(available: false, authenticateSucceeds: false),
      );

      await controller.initialize(
        const OnboardingDraft(
          displayName: 'مزرعه',
          pin: '1234',
          currencyUnit: CurrencyUnit.toman,
          enableBiometric: true,
        ),
      );

      final overrides = await loadProfileOverrides(database);

      expect(overrides, isNotNull);
      expect(overrides!.biometricEnabled, isFalse);
    },
  );
}
