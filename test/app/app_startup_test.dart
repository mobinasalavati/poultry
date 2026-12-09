import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app.dart';
import 'package:poultryfarm/app/app_strings.dart';
import 'package:poultryfarm/core/database/app_database.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/core/security/pin_service.dart';
import 'package:poultryfarm/features/onboarding/application/onboarding_controller.dart';
import 'package:poultryfarm/features/onboarding/presentation/onboarding_screen.dart';

import '../support/fakes.dart';

void main() {
  testWidgets('shows farm setup on first launch', (tester) async {
    // The onboarding form now has two extra unit dropdowns (feed/water) on
    // top of the biometric switch, so the save button sits beyond the
    // default 800x600 test surface's sliver cache extent and never builds —
    // enlarge the surface rather than scroll.
    tester.view.physicalSize = const Size(1000, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    final controller = OnboardingController(
      database: database,
      keyStore: FakeKeyStore(),
      pinService: PinService(),
      biometricService: FakeBiometricService(available: true),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: OnboardingScreen(controller: controller, onCompleted: () {}),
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
        keyStore: FakeKeyStore(),
        pinService: PinService(),
        biometricService: FakeBiometricService(available: true),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: OnboardingScreen(controller: controller, onCompleted: () {}),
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

      await tester.ensureVisible(
        find.widgetWithText(
          DropdownButtonFormField<CurrencyUnit>,
          AppStrings.onboardingCurrencyToman,
        ),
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

      await tester.ensureVisible(
        find.text(AppStrings.onboardingEnableBiometricLabel),
      );
      await tester.tap(find.text(AppStrings.onboardingEnableBiometricLabel));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text(AppStrings.onboardingSaveAction));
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
        keyStore: FakeKeyStore(),
        pinService: PinService(),
        biometricService: FakeBiometricService(available: false),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: OnboardingScreen(controller: controller, onCompleted: () {}),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text(AppStrings.onboardingEnableBiometricLabel),
        findsNothing,
      );
      expect(find.text(AppStrings.onboardingCurrencyUnitLabel), findsOneWidget);
    },
  );

  group('resolveStartupRoute', () {
    test(
      'unlicensed fresh install routes to licenseActivation before onboarding',
      () {
        expect(
          resolveStartupRoute(
            hasProfile: false,
            hasStoredPin: false,
            initialized: false,
            unlocked: false,
            hasValidLicense: false,
          ),
          StartupRoute.licenseActivation,
        );
      },
    );

    test('licensed fresh install routes to onboarding', () {
      expect(
        resolveStartupRoute(
          hasProfile: false,
          hasStoredPin: false,
          initialized: false,
          unlocked: false,
          hasValidLicense: true,
        ),
        StartupRoute.onboarding,
      );
    });

    test('existing unlicensed install still requires PIN lock before activation screen', () {
      expect(
        resolveStartupRoute(
          hasProfile: true,
          hasStoredPin: true,
          initialized: false,
          unlocked: false,
          hasValidLicense: false,
        ),
        StartupRoute.lock,
      );
      expect(
        resolveStartupRoute(
          hasProfile: true,
          hasStoredPin: true,
          initialized: false,
          unlocked: true,
          hasValidLicense: false,
        ),
        StartupRoute.licenseActivation,
      );
    });

    test(
      'profile with a stored PIN, still locked, routes to the lock screen',
      () {
        expect(
          resolveStartupRoute(
            hasProfile: true,
            hasStoredPin: true,
            initialized: false,
            unlocked: false,
            hasValidLicense: true,
          ),
          StartupRoute.lock,
        );
      },
    );

    test('profile without stored PIN routes to setNewPin before license check or shell', () {
      expect(
        resolveStartupRoute(
          hasProfile: true,
          hasStoredPin: false,
          initialized: false,
          unlocked: false,
          hasValidLicense: false,
        ),
        StartupRoute.setNewPin,
      );
      expect(
        resolveStartupRoute(
          hasProfile: true,
          hasStoredPin: false,
          initialized: false,
          unlocked: false,
          hasValidLicense: true,
        ),
        StartupRoute.setNewPin,
      );
    });

    test('just-onboarded licensed session goes straight to the shell', () {
      expect(
        resolveStartupRoute(
          hasProfile: false,
          hasStoredPin: false,
          initialized: true,
          unlocked: true,
          hasValidLicense: true,
        ),
        StartupRoute.shell,
      );
    });

    test('an unlocked licensed session routes to the shell regardless of PIN flags', () {
      expect(
        resolveStartupRoute(
          hasProfile: true,
          hasStoredPin: true,
          initialized: false,
          unlocked: true,
          hasValidLicense: true,
        ),
        StartupRoute.shell,
      );
      expect(
        resolveStartupRoute(
          hasProfile: true,
          hasStoredPin: false,
          initialized: false,
          unlocked: true,
          hasValidLicense: true,
        ),
        StartupRoute.shell,
      );
    });

    test('never routes to shell unless both unlocked and licensed', () {
      for (final hasProfile in [true, false]) {
        for (final hasStoredPin in [true, false]) {
          for (final initialized in [true, false]) {
            expect(
              resolveStartupRoute(
                hasProfile: hasProfile,
                hasStoredPin: hasStoredPin,
                initialized: initialized,
                unlocked: false,
                hasValidLicense: true,
              ),
              isNot(StartupRoute.shell),
            );
            expect(
              resolveStartupRoute(
                hasProfile: hasProfile,
                hasStoredPin: hasStoredPin,
                initialized: initialized,
                unlocked: true,
                hasValidLicense: false,
              ),
              isNot(StartupRoute.shell),
            );
          }
        }
      }
    });
  });
}
