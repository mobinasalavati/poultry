import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/licensing/license_models.dart';
import 'package:poultryfarm/core/licensing/license_repository.dart';
import 'package:poultryfarm/core/licensing/license_verifier.dart';

import '../../../tool/license_issuer.dart';
import '../../support/fakes.dart';

void main() {
  test('persists only a verified license', () async {
    final algorithm = Ed25519();
    final key = await algorithm.newKeyPair();
    final publicKey = await key.extractPublicKey();
    final store = FakeKeyStore();
    final repository = LocalLicenseRepository(
      keyStore: store,
      verifier: LicenseVerifier(publicKey),
      installationId: 'device-a',
      now: () => DateTime.utc(2026, 1, 2),
    );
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

    final result = await repository.activate(signed);

    expect(result.isValid, isTrue);
    expect(await repository.current(), isNotNull);
    expect(
      await store.read(LocalLicenseRepository.storageKey),
      contains('license-1'),
    );
  });

  test('failed activation does not delete an existing valid license', () async {
    final algorithm = Ed25519();
    final key = await algorithm.newKeyPair();
    final publicKey = await key.extractPublicKey();
    final store = FakeKeyStore();
    final repository = LocalLicenseRepository(
      keyStore: store,
      verifier: LicenseVerifier(publicKey),
      installationId: 'device-a',
      now: () => DateTime.utc(2026, 1, 2),
    );
    final valid = await issueLicense(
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
    await repository.activate(valid);

    final invalid = valid.copyWith(
      payload: valid.payload.copyWith(entitlement: 'trial'),
    );
    final result = await repository.activate(invalid);

    expect(result.status, LicenseVerificationStatus.unsupportedEntitlement);
    expect((await repository.current())?.payload.licenseId, 'license-1');
  });

  test('hasValidActivation returns false when empty or tampered and true when valid', () async {
    final algorithm = Ed25519();
    final key = await algorithm.newKeyPair();
    final publicKey = await key.extractPublicKey();
    final store = FakeKeyStore();
    final repository = LocalLicenseRepository(
      keyStore: store,
      verifier: LicenseVerifier(publicKey),
      installationId: 'device-a',
      now: () => DateTime.utc(2026, 1, 2),
    );

    expect(await repository.hasValidActivation(), isFalse);

    final valid = await issueLicense(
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
    await repository.activateCode(valid.serialized);
    expect(await repository.hasValidActivation(), isTrue);

    await store.write(LocalLicenseRepository.storageKey, 'corrupted-json');
    expect(await repository.hasValidActivation(), isFalse);

    final shortSigLicense = valid.copyWith(signature: const [1, 2, 3]);
    await store.write(
      LocalLicenseRepository.storageKey,
      shortSigLicense.serialized,
    );
    expect(await repository.hasValidActivation(), isFalse);
  });

  test('activates with a signed transfer token and preserves it across failed activation', () async {
    final algorithm = Ed25519();
    final key = await algorithm.newKeyPair();
    final publicKey = await key.extractPublicKey();
    final store = FakeKeyStore();
    final repository = LocalLicenseRepository(
      keyStore: store,
      verifier: LicenseVerifier(publicKey),
      installationId: 'device-b',
      now: () => DateTime.utc(2026, 1, 3),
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

    final result = await repository.activateCode(token.serialized);

    expect(result.isValid, isTrue);
    expect(await repository.hasValidActivation(), isTrue);
    expect(await repository.current(), isNull);

    final wrongToken = await issueTransferToken(
      TransferPayload(
        licenseId: 'license-2',
        destinationInstallationId: 'device-other',
        issuedAt: DateTime.utc(2026, 1, 2),
        activationAllowance: 1,
      ),
      key,
    );
    final failed = await repository.activateTransfer(wrongToken);
    expect(failed.status, LicenseVerificationStatus.wrongInstallation);
    expect(await repository.hasValidActivation(), isTrue);
  });

  test('activateCode rejects malformed input asynchronously', () async {
    final algorithm = Ed25519();
    final key = await algorithm.newKeyPair();
    final repository = LocalLicenseRepository(
      keyStore: FakeKeyStore(),
      verifier: LicenseVerifier(await key.extractPublicKey()),
      installationId: 'device-a',
    );

    await expectLater(
      repository.activateCode('not-json'),
      throwsFormatException,
    );
  });
}
