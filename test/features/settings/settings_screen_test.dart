import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app_strings.dart';
import 'package:poultryfarm/core/backup/backup_crypto.dart';
import 'package:poultryfarm/core/backup/backup_service.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/core/security/pin_service.dart';
import 'package:poultryfarm/core/units/farm_units.dart';
import 'package:poultryfarm/features/authentication/application/auth_controller.dart';
import 'package:poultryfarm/features/authentication/presentation/change_pin_screen.dart';
import 'package:poultryfarm/features/backup/application/backup_controller.dart';
import 'package:poultryfarm/features/backup/presentation/backup_screen.dart';
import 'package:poultryfarm/features/settings/presentation/settings_screen.dart';

import '../../support/fakes.dart';
import '../../support/farm_fakes.dart';

import 'package:poultryfarm/features/farms/presentation/farm_management_screen.dart';

// Inert scaffolding: this test doesn't exercise backup behavior, so a no-op
// BackupController is enough — see task-3 brief.
BackupController _buildBackupController() => BackupController(
  service: BackupService(
    crypto: BackupCrypto(),
    exportData: () async => <String, Object?>{},
    replaceData: (_) async {},
    verifyPin: (_) async => false,
  ),
);

// Real AuthController over local fakes: only the change-PIN navigation test
// touches it, and that just needs a live instance to hand to ChangePinScreen.
AuthController _buildAuthController() => AuthController(
  keyStore: FakeKeyStore(),
  pinService: PinService(),
  biometricService: FakeBiometricService(),
);

void main() {
  testWidgets('the farms row opens farm management', (tester) async {
    tester.view.physicalSize = const Size(1000, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: SettingsScreen(
          farmController: fakeFarmController(),
          selection: fakeSelection(),
          farmName: 'مزرعه نمونه',
          currencyUnit: CurrencyUnit.rial,
          feedUnit: FeedUnit.kilogram,
          waterUnit: WaterUnit.liter,
          biometricEnabled: false,
          onCurrencyChanged: (_) async => true,
          onFeedUnitChanged: (_) async => true,
          onWaterUnitChanged: (_) async => true,
          onBiometricChanged: (_) async => true,
          backupController: _buildBackupController(),
          authController: _buildAuthController(),
        ),
      ),
    );

    await tester.tap(find.text(AppStrings.farmsTitle));
    await tester.pumpAndSettle();

    expect(find.byType(FarmManagementScreen), findsOneWidget);
  });

  testWidgets('updates currency and biometric preferences locally', (
    tester,
  ) async {
    // The form now has two extra unit dropdowns (feed/water) above the
    // biometric switch, so it sits below the default 800x600 test surface —
    // enlarge it rather than scroll, matching onboarding_screen_test.dart's
    // pattern for the same "form taller than the default viewport" case.
    tester.view.physicalSize = const Size(1000, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    CurrencyUnit? selectedCurrency;
    bool? selectedBiometric;
    await tester.pumpWidget(
      MaterialApp(
        home: SettingsScreen(
          farmController: fakeFarmController(),
          selection: fakeSelection(),
          farmName: 'مزرعه نمونه',
          currencyUnit: CurrencyUnit.rial,
          feedUnit: FeedUnit.kilogram,
          waterUnit: WaterUnit.liter,
          biometricEnabled: false,
          onCurrencyChanged: (value) async {
            selectedCurrency = value;
            return true;
          },
          onFeedUnitChanged: (value) async => true,
          onWaterUnitChanged: (value) async => true,
          onBiometricChanged: (value) async {
            selectedBiometric = value;
            return true;
          },
          backupController: _buildBackupController(),
          authController: _buildAuthController(),
        ),
      ),
    );

    await tester.tap(find.text('ریال'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('تومان').last);
    await tester.pump();
    await tester.tap(find.byType(Switch));
    await tester.pump();

    expect(find.text('مزرعه نمونه'), findsOneWidget);
    expect(find.text('اطلاعات حساب مزرعه'), findsOneWidget);
    expect(selectedCurrency, CurrencyUnit.toman);
    expect(selectedBiometric, isTrue);
  });

  testWidgets('updates feed and water unit preferences locally', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    FeedUnit? selectedFeedUnit;
    WaterUnit? selectedWaterUnit;
    await tester.pumpWidget(
      MaterialApp(
        home: SettingsScreen(
          farmController: fakeFarmController(),
          selection: fakeSelection(),
          farmName: 'مزرعه نمونه',
          currencyUnit: CurrencyUnit.rial,
          feedUnit: FeedUnit.kilogram,
          waterUnit: WaterUnit.liter,
          biometricEnabled: false,
          onCurrencyChanged: (value) async => true,
          onFeedUnitChanged: (value) async {
            selectedFeedUnit = value;
            return true;
          },
          onWaterUnitChanged: (value) async {
            selectedWaterUnit = value;
            return true;
          },
          onBiometricChanged: (value) async => true,
          backupController: _buildBackupController(),
          authController: _buildAuthController(),
        ),
      ),
    );

    await tester.tap(find.text('کیلوگرم'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('تن').last);
    await tester.pump();

    await tester.tap(find.text('لیتر'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('میلی‌لیتر').last);
    await tester.pump();

    expect(selectedFeedUnit, FeedUnit.tonne);
    expect(selectedWaterUnit, WaterUnit.milliliter);
  });

  testWidgets('tapping the backup tile navigates to BackupScreen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: SettingsScreen(
          farmController: fakeFarmController(),
          selection: fakeSelection(),
          farmName: 'مزرعه نمونه',
          currencyUnit: CurrencyUnit.rial,
          feedUnit: FeedUnit.kilogram,
          waterUnit: WaterUnit.liter,
          biometricEnabled: false,
          onCurrencyChanged: (value) async => true,
          onFeedUnitChanged: (value) async => true,
          onWaterUnitChanged: (value) async => true,
          onBiometricChanged: (value) async => true,
          backupController: _buildBackupController(),
          authController: _buildAuthController(),
        ),
      ),
    );

    await tester.tap(find.text(AppStrings.settingsBackupEncryptedLabel));
    await tester.pumpAndSettle();

    expect(find.byType(BackupScreen), findsOneWidget);
  });

  testWidgets('tapping the change-PIN row pushes ChangePinScreen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: SettingsScreen(
          farmController: fakeFarmController(),
          selection: fakeSelection(),
          farmName: 'مزرعه نمونه',
          currencyUnit: CurrencyUnit.rial,
          feedUnit: FeedUnit.kilogram,
          waterUnit: WaterUnit.liter,
          biometricEnabled: false,
          onCurrencyChanged: (value) async => true,
          onFeedUnitChanged: (value) async => true,
          onWaterUnitChanged: (value) async => true,
          onBiometricChanged: (value) async => true,
          backupController: _buildBackupController(),
          authController: _buildAuthController(),
        ),
      ),
    );

    await tester.tap(find.text(AppStrings.settingsChangePinLabel));
    await tester.pumpAndSettle();

    expect(find.byType(ChangePinScreen), findsOneWidget);
  });
}
