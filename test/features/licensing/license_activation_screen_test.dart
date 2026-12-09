import 'package:cryptography/cryptography.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app_strings.dart';
import 'package:poultryfarm/core/licensing/license_models.dart';
import 'package:poultryfarm/core/licensing/license_repository.dart';
import 'package:poultryfarm/core/licensing/license_verifier.dart';
import 'package:poultryfarm/features/licensing/presentation/license_activation_screen.dart';

import '../../../tool/license_issuer.dart';
import '../../support/fakes.dart';

void main() {
  testWidgets('activates a valid signed license offline and invokes callback', (
    tester,
  ) async {
    final algorithm = Ed25519();
    final key = await algorithm.newKeyPair();
    final signed = await issueLicense(
      LicensePayload(
        licenseId: 'license-1',
        productId: 'broiler-farm-v1',
        customerReference: 'customer-1',
        installationId: 'device-a',
        entitlement: 'full',
        issuedAt: DateTime.utc(2026, 1, 1),
        activationAllowance: 1,
      ),
      key,
    );
    final repository = LocalLicenseRepository(
      keyStore: FakeKeyStore(),
      verifier: LicenseVerifier(await key.extractPublicKey()),
      installationId: 'device-a',
      now: () => DateTime.utc(2026, 1, 2),
    );
    var activated = false;

    await tester.pumpWidget(
      MaterialApp(
        home: LicenseActivationScreen(
          repository: repository,
          onActivated: () => activated = true,
        ),
      ),
    );

    expect(find.text('device-a'), findsOneWidget);
    await tester.enterText(find.byType(TextField), signed.serialized);
    await tester.ensureVisible(find.text(AppStrings.licenseActivationAction));
    await tester.tap(find.text(AppStrings.licenseActivationAction));
    await tester.pump();

    expect(activated, isTrue);
    expect(
      find.text(AppStrings.licenseActivationSuccessMessage),
      findsOneWidget,
    );
    expect(await repository.hasValidActivation(), isTrue);
  });

  testWidgets(
    'activates with a valid transfer token and shows Persian error on wrong device',
    (tester) async {
      final algorithm = Ed25519();
      final key = await algorithm.newKeyPair();
      final wrongLicense = await issueLicense(
        LicensePayload(
          licenseId: 'license-1',
          productId: 'broiler-farm-v1',
          customerReference: 'customer-1',
          installationId: 'other-device',
          entitlement: 'full',
          issuedAt: DateTime.utc(2026, 1, 1),
          activationAllowance: 1,
        ),
        key,
      );
      final token = await issueTransferToken(
        TransferPayload(
          licenseId: 'license-1',
          destinationInstallationId: 'device-b',
          issuedAt: DateTime.utc(2026, 1, 2),
          activationAllowance: 1,
        ),
        key,
      );
      final repository = LocalLicenseRepository(
        keyStore: FakeKeyStore(),
        verifier: LicenseVerifier(await key.extractPublicKey()),
        installationId: 'device-b',
        now: () => DateTime.utc(2026, 1, 3),
      );
      var activated = false;

      await tester.pumpWidget(
        MaterialApp(
          home: LicenseActivationScreen(
            repository: repository,
            onActivated: () => activated = true,
          ),
        ),
      );

      await tester.enterText(find.byType(TextField), wrongLicense.serialized);
      await tester.ensureVisible(find.text(AppStrings.licenseActivationAction));
      await tester.tap(find.text(AppStrings.licenseActivationAction));
      await tester.pump();

      expect(activated, isFalse);
      expect(
        find.text(AppStrings.licenseWrongInstallationMessage),
        findsOneWidget,
      );

      await tester.enterText(find.byType(TextField), token.serialized);
      await tester.ensureVisible(find.text(AppStrings.licenseActivationAction));
      await tester.tap(find.text(AppStrings.licenseActivationAction));
      await tester.pump();

      expect(activated, isTrue);
      expect(await repository.hasValidActivation(), isTrue);
    },
  );

  testWidgets('exposes backup export escape hatch when callback is supplied', (
    tester,
  ) async {
    final algorithm = Ed25519();
    final key = await algorithm.newKeyPair();
    final repository = LocalLicenseRepository(
      keyStore: FakeKeyStore(),
      verifier: LicenseVerifier(await key.extractPublicKey()),
      installationId: 'device-a',
    );
    var backupOpened = false;

    String? copiedText;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copiedText =
              (call.arguments as Map<dynamic, dynamic>)['text'] as String?;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: LicenseActivationScreen(
          repository: repository,
          onActivated: () {},
          onOpenBackup: () => backupOpened = true,
        ),
      ),
    );

    await tester.ensureVisible(
      find.text(AppStrings.licenseCopyInstallationIdAction),
    );
    await tester.tap(find.text(AppStrings.licenseCopyInstallationIdAction));
    await tester.pump();
    expect(copiedText, 'device-a');

    await tester.ensureVisible(find.text(AppStrings.licenseBackupAction));
    await tester.tap(find.text(AppStrings.licenseBackupAction));
    await tester.pump();
    expect(backupOpened, isTrue);
  });
}
