import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app_strings.dart';
import 'package:poultryfarm/core/backup/backup_crypto.dart';
import 'package:poultryfarm/core/backup/backup_service.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/features/backup/application/backup_controller.dart';
import 'package:poultryfarm/features/backup/presentation/backup_screen.dart';
import 'package:poultryfarm/features/settings/presentation/settings_screen.dart';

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

void main() {
  testWidgets('updates currency and biometric preferences locally', (tester) async {
    CurrencyUnit? selectedCurrency;
    bool? selectedBiometric;
    await tester.pumpWidget(
      MaterialApp(
        home: SettingsScreen(
          farmName: 'مزرعه نمونه',
          currencyUnit: CurrencyUnit.rial,
          biometricEnabled: false,
          onCurrencyChanged: (value) async {
            selectedCurrency = value;
            return true;
          },
          onBiometricChanged: (value) async {
            selectedBiometric = value;
            return true;
          },
          backupController: _buildBackupController(),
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

  testWidgets('tapping the backup tile navigates to BackupScreen', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: SettingsScreen(
          farmName: 'مزرعه نمونه',
          currencyUnit: CurrencyUnit.rial,
          biometricEnabled: false,
          onCurrencyChanged: (value) async => true,
          onBiometricChanged: (value) async => true,
          backupController: _buildBackupController(),
        ),
      ),
    );

    await tester.tap(find.text(AppStrings.settingsBackupEncryptedLabel));
    await tester.pumpAndSettle();

    expect(find.byType(BackupScreen), findsOneWidget);
  });
}
