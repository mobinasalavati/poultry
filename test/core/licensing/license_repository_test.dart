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
}
