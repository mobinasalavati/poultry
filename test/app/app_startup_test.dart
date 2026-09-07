import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app_strings.dart';
import 'package:poultryfarm/core/database/app_database.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/core/security/biometric_service.dart';
import 'package:poultryfarm/core/security/key_store.dart';
import 'package:poultryfarm/core/security/pin_service.dart';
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
