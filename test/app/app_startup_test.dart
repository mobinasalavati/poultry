import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app.dart';
import 'package:poultryfarm/app/app_strings.dart';
import 'package:poultryfarm/core/database/app_database.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/core/security/biometric_service.dart';
import 'package:poultryfarm/core/security/key_store.dart';
import 'package:poultryfarm/core/security/pin_service.dart';
import 'package:poultryfarm/features/authentication/application/auth_controller.dart';
import 'package:poultryfarm/features/authentication/presentation/lock_screen.dart';
import 'package:poultryfarm/features/onboarding/application/onboarding_controller.dart';
import 'package:poultryfarm/features/onboarding/presentation/onboarding_screen.dart';

void main() {
  testWidgets('shows farm setup on first launch', (tester) async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    final controller = OnboardingController(
      database: database,
      keyStore: _FakeKeyStore(),
      pinService: PinService(),
      biometricService: _FakeBiometricService(available: true),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: OnboardingScreen(
          controller: controller,
          onCompleted: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('راه‌اندازی مزرعه'), findsOneWidget);
    expect(find.text('نام مزرعه'), findsOneWidget);
    expect(find.text('ذخیره و شروع'), findsOneWidget);
    // The first-run flow collects currency and biometric preferences, per
    // docs/superpowers/plans/2026-08-23-app-startup-design.md. These were
    // previously asserted absent, which contradicted that design doc.
    expect(find.text(AppStrings.onboardingCurrencyUnitLabel), findsOneWidget);
    expect(
      find.text(AppStrings.onboardingEnableBiometricLabel),
      findsOneWidget,
    );
  });

  testWidgets(
    'persists chosen currency and biometric preference on first run',
    (tester) async {
      final database = AppDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      final controller = OnboardingController(
        database: database,
        keyStore: _FakeKeyStore(),
        pinService: PinService(),
        biometricService: _FakeBiometricService(available: true),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: OnboardingScreen(
            controller: controller,
            onCompleted: () {},
          ),
        ),
      );

      await tester.enterText(
        find.widgetWithText(TextField, AppStrings.onboardingFarmNameLabel),
        'مزرعه نمونه',
      );
      await tester.enterText(
        find.widgetWithText(TextField, AppStrings.onboardingPinLabel),
        '1234',
      );

      await tester.tap(
        find.widgetWithText(
          DropdownButtonFormField<CurrencyUnit>,
          AppStrings.onboardingCurrencyToman,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.onboardingCurrencyRial).last);
      await tester.pumpAndSettle();

      await tester.tap(
        find.text(AppStrings.onboardingEnableBiometricLabel),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text(AppStrings.onboardingSaveAction));
      await tester.pumpAndSettle();

      final profile = await database.select(database.appProfiles).getSingle();
      expect(profile.currencyUnit, 'rial');
      expect(profile.biometricEnabled, isTrue);
    },
  );

  testWidgets(
    'hides the biometric toggle when the device does not support it',
    (tester) async {
      final database = AppDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      final controller = OnboardingController(
        database: database,
        keyStore: _FakeKeyStore(),
        pinService: PinService(),
        biometricService: _FakeBiometricService(available: false),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: OnboardingScreen(
            controller: controller,
            onCompleted: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text(AppStrings.onboardingEnableBiometricLabel),
        findsNothing,
      );
      expect(
        find.text(AppStrings.onboardingCurrencyUnitLabel),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'the startup lock gate opens when the automatic biometric prompt succeeds',
    (tester) async {
      var unlocked = false;
      final authController = AuthController(
        keyStore: _FakeKeyStore(),
        pinService: PinService(),
        biometricService: _FakeBiometricService(
          available: true,
          authenticateSucceeds: true,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: LockScreen(
            authController: authController,
            biometricEnabled: true,
            onUnlocked: () => unlocked = true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(unlocked, isTrue);
    },
  );

  testWidgets(
    'the startup lock gate stays closed when the biometric prompt is refused',
    (tester) async {
      var unlocked = false;
      final authController = AuthController(
        keyStore: _FakeKeyStore(),
        pinService: PinService(),
        biometricService: _FakeBiometricService(
          available: true,
          authenticateSucceeds: false,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: LockScreen(
            authController: authController,
            biometricEnabled: true,
            onUnlocked: () => unlocked = true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(unlocked, isFalse);
      expect(find.text(AppStrings.lockSubmitAction), findsOneWidget);
    },
  );

  group('resolveStartupRoute', () {
    test('no profile and not initialized routes to onboarding', () {
      expect(
        resolveStartupRoute(
          hasProfile: false,
          hasStoredPin: false,
          initialized: false,
          unlocked: false,
        ),
        StartupRoute.onboarding,
      );
    });

    test('profile with a stored PIN, still locked, routes to the lock screen',
        () {
      expect(
        resolveStartupRoute(
          hasProfile: true,
          hasStoredPin: true,
          initialized: false,
          unlocked: false,
        ),
        StartupRoute.lock,
      );
    });

    test(
      'profile but no stored PIN (cleared secure storage) routes to set-new-PIN,'
      ' not a lock screen that can never open',
      () {
        expect(
          resolveStartupRoute(
            hasProfile: true,
            hasStoredPin: false,
            initialized: false,
            unlocked: false,
          ),
          StartupRoute.setNewPin,
        );
      },
    );

    test(
      'just-onboarded session (initialized + unlocked) goes straight to the '
      'shell even though the pre-onboarding snapshot still reports no stored '
      'PIN',
      () {
        expect(
          resolveStartupRoute(
            hasProfile: false,
            hasStoredPin: false,
            initialized: true,
            unlocked: true,
          ),
          StartupRoute.shell,
        );
      },
    );

    test('an unlocked session routes to the shell regardless of the PIN flags',
        () {
      expect(
        resolveStartupRoute(
          hasProfile: true,
          hasStoredPin: true,
          initialized: false,
          unlocked: true,
        ),
        StartupRoute.shell,
      );
      expect(
        resolveStartupRoute(
          hasProfile: true,
          hasStoredPin: false,
          initialized: false,
          unlocked: true,
        ),
        StartupRoute.shell,
      );
    });
  });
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
  _FakeBiometricService({
    required this.available,
    this.authenticateSucceeds = false,
  });

  /// Drives [isAvailable].
  final bool available;

  /// Whether a prompt would succeed. Kept independent of [available] so a test
  /// can model "hardware present, user cancelled/failed" — `authenticate` still
  /// requires [available] to be true as well.
  final bool authenticateSucceeds;

  @override
  Future<bool> authenticate(String localizedReason) async =>
      available && authenticateSucceeds;

  @override
  Future<bool> isAvailable() async => available;
}
