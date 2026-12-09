import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/licensing/license_models.dart';
import 'package:poultryfarm/core/licensing/license_verifier.dart';

import '../../../tool/license_issuer.dart';

void main() {
  late Ed25519 algorithm;
  late SimpleKeyPair signingKey;
  late SimplePublicKey verificationKey;

  setUp(() async {
    algorithm = Ed25519();
    signingKey = await algorithm.newKeyPair();
    verificationKey = await signingKey.extractPublicKey();
  });

  LicensePayload payload({
    String entitlement = 'full',
    String customerReference = 'customer-1',
    String installationId = 'device-a',
  }) {
    return LicensePayload(
      licenseId: 'license-1',
      productId: 'broiler-farm-v1',
      customerReference: customerReference,
      installationId: installationId,
      entitlement: entitlement,
      issuedAt: DateTime.utc(2026, 1, 1),
      activationAllowance: 1,
    );
  }

  test('valid signed license verifies offline for an installation', () async {
    final signed = await issueLicense(payload(), signingKey);
    final result = await LicenseVerifier(verificationKey).verifyLicense(
      signed,
      installationId: 'device-a',
      now: DateTime.utc(2026, 1, 2),
    );

    expect(result.isValid, isTrue);
  });

  test('modified license payload fails signature verification', () async {
    final signed = await issueLicense(payload(), signingKey);
    final modified = signed.copyWith(
      payload: payload(customerReference: 'attacker'),
    );

    final result = await LicenseVerifier(verificationKey).verifyLicense(
      modified,
      installationId: 'device-a',
      now: DateTime.utc(2026, 1, 2),
    );

    expect(result.status, LicenseVerificationStatus.invalidSignature);
  });

  test('unsupported entitlement is rejected', () async {
    final signed = await issueLicense(
      payload(entitlement: 'trial'),
      signingKey,
    );
    final result = await LicenseVerifier(verificationKey).verifyLicense(
      signed,
      installationId: 'device-a',
      now: DateTime.utc(2026, 1, 2),
    );

    expect(result.status, LicenseVerificationStatus.unsupportedEntitlement);
  });

  test('transfer token permits its destination installation', () async {
    final token = await issueTransferToken(
      TransferPayload(
        licenseId: 'license-1',
        destinationInstallationId: 'device-b',
        issuedAt: DateTime.utc(2026, 1, 2),
        activationAllowance: 1,
      ),
      signingKey,
    );

    final result = await LicenseVerifier(verificationKey).verifyTransferToken(
      token,
      installationId: 'device-b',
      now: DateTime.utc(2026, 1, 3),
    );

    expect(result.isValid, isTrue);
  });

  test('rejects license issued for another installation', () async {
    final signed = await issueLicense(payload(), signingKey);
    final result = await LicenseVerifier(verificationKey).verifyLicense(
      signed,
      installationId: 'device-other',
      now: DateTime.utc(2026, 1, 2),
    );

    expect(result.status, LicenseVerificationStatus.wrongInstallation);
  });

  test('rejects expired license and non-positive allowance', () async {
    final expired = await issueLicense(
      payload().copyWith(expiresAt: DateTime.utc(2026, 1, 1)),
      signingKey,
    );
    expect(
      (await LicenseVerifier(verificationKey).verifyLicense(
        expired,
        installationId: 'device-a',
        now: DateTime.utc(2026, 1, 1),
      )).status,
      LicenseVerificationStatus.expired,
    );

    final zeroAllowance = await issueLicense(
      payload().copyWith(activationAllowance: 0),
      signingKey,
    );
    expect(
      (await LicenseVerifier(verificationKey).verifyLicense(
        zeroAllowance,
        installationId: 'device-a',
        now: DateTime.utc(2026, 1, 2),
      )).status,
      LicenseVerificationStatus.invalidPayload,
    );
  });

  test(
    'rejects wrong-length signatures cleanly without throwing StateError',
    () async {
      final signed = await issueLicense(payload(), signingKey);
      final emptySig = signed.copyWith(signature: const []);
      final shortSig = signed.copyWith(signature: const [1, 2, 3]);

      final verifier = LicenseVerifier(verificationKey);
      expect(
        (await verifier.verifyLicense(
          emptySig,
          installationId: 'device-a',
          now: DateTime.utc(2026, 1, 2),
        )).status,
        LicenseVerificationStatus.invalidSignature,
      );
      expect(
        (await verifier.verifyLicense(
          shortSig,
          installationId: 'device-a',
          now: DateTime.utc(2026, 1, 2),
        )).status,
        LicenseVerificationStatus.invalidSignature,
      );

      final token = await issueTransferToken(
        TransferPayload(
          licenseId: 'license-1',
          destinationInstallationId: 'device-b',
          issuedAt: DateTime.utc(2026, 1, 2),
          activationAllowance: 1,
        ),
        signingKey,
      );
      expect(
        (await verifier.verifyTransferToken(
          token.copyWith(signature: const [1, 2, 3]),
          installationId: 'device-b',
          now: DateTime.utc(2026, 1, 3),
        )).status,
        LicenseVerificationStatus.invalidSignature,
      );
    },
  );

  test('transfer token rejects blank IDs, mismatched device, and tolerates offline clock skew', () async {
    final token = await issueTransferToken(
      TransferPayload(
        licenseId: 'license-1',
        destinationInstallationId: 'device-b',
        issuedAt: DateTime.utc(2026, 1, 2, 12),
        activationAllowance: 1,
      ),
      signingKey,
    );
    final verifier = LicenseVerifier(verificationKey);

    expect(
      (await verifier.verifyTransferToken(
        token,
        installationId: 'device-b',
        now: DateTime.utc(2026, 1, 2, 11),
      )).isValid,
      isTrue,
    );
    expect(
      (await verifier.verifyTransferToken(
        token,
        installationId: 'device-c',
        now: DateTime.utc(2026, 1, 3),
      )).status,
      LicenseVerificationStatus.wrongInstallation,
    );
    expect(
      (await verifier.verifyTransferToken(
        token,
        installationId: '   ',
        now: DateTime.utc(2026, 1, 3),
      )).status,
      LicenseVerificationStatus.invalidPayload,
    );
  });
}
