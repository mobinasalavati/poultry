import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/licensing/license_models.dart';

void main() {
  test(
    'canonicalJsonEncode matches fixed wire byte vector with sorted keys',
    () {
      final payload = LicensePayload(
        licenseId: 'lic-1',
        productId: 'broiler-farm-v1',
        customerReference: 'cust-1',
        installationId: 'inst-1',
        entitlement: 'full',
        issuedAt: DateTime.utc(2026, 1, 1),
        activationAllowance: 1,
      );

      const expectedWire =
          '{"activationAllowance":1,"customerReference":"cust-1",'
          '"entitlement":"full","expiresAt":null,"formatVersion":2,'
          '"installationId":"inst-1","issuedAt":"2026-01-01T00:00:00.000Z",'
          '"licenseId":"lic-1","productId":"broiler-farm-v1"}';

      expect(payload.canonicalJson, expectedWire);
      expect(utf8.encode(payload.canonicalJson), utf8.encode(expectedWire));
    },
  );

  test('canonicalJsonEncode sorts nested maps recursively', () {
    final encoded = canonicalJsonEncode(<String, Object?>{
      'z': <String, Object?>{'b': 2, 'a': 1},
      'a': [
        <String, Object?>{'d': 4, 'c': 3},
      ],
    });
    expect(encoded, '{"a":[{"c":3,"d":4}],"z":{"a":1,"b":2}}');
  });

  test(
    'LicensePayload.fromJson rejects missing or mismatched formatVersion',
    () {
      final valid = LicensePayload(
        licenseId: 'lic-1',
        productId: 'broiler-farm-v1',
        customerReference: 'cust-1',
        installationId: 'inst-1',
        entitlement: 'full',
        issuedAt: DateTime.utc(2026, 1, 1),
        activationAllowance: 1,
      ).toJson();

      expect(
        () => LicensePayload.fromJson({...valid, 'formatVersion': 1}),
        throwsFormatException,
      );
      expect(
        () => LicensePayload.fromJson({...valid}..remove('formatVersion')),
        throwsFormatException,
      );
    },
  );

  test('SignedTransferToken round-trips through serialized JSON and unpadded base64url', () {
    final token = SignedTransferToken(
      payload: TransferPayload(
        licenseId: 'lic-1',
        destinationInstallationId: 'inst-2',
        issuedAt: DateTime.utc(2026, 1, 2),
        activationAllowance: 1,
      ),
      signature: const [1, 2, 3, 4],
    );

    final decoded = SignedTransferToken.fromSerialized(token.serialized);
    expect(decoded.payload.licenseId, 'lic-1');
    expect(decoded.payload.destinationInstallationId, 'inst-2');
    expect(decoded.payload.issuedAt, DateTime.utc(2026, 1, 2));
    expect(decoded.payload.activationAllowance, 1);
    expect(decoded.signature, const [1, 2, 3, 4]);

    final unpaddedJson = jsonEncode(<String, Object?>{
      'payload': token.payload.toJson(),
      'signature': base64Url.encode(const [1, 2, 3, 4]).replaceAll('=', ''),
    });
    expect(SignedTransferToken.fromSerialized(unpaddedJson).signature, const [
      1,
      2,
      3,
      4,
    ]);
  });

  test(
    'ActivationCredential.parse distinguishes license and transfer payloads',
    () {
      final license = SignedLicense(
        payload: LicensePayload(
          licenseId: 'lic-1',
          productId: 'broiler-farm-v1',
          customerReference: 'cust-1',
          installationId: 'inst-1',
          entitlement: 'full',
          issuedAt: DateTime.utc(2026, 1, 1),
          activationAllowance: 1,
        ),
        signature: const [1, 2, 3],
      );
      final transfer = SignedTransferToken(
        payload: TransferPayload(
          licenseId: 'lic-1',
          destinationInstallationId: 'inst-2',
          issuedAt: DateTime.utc(2026, 1, 2),
          activationAllowance: 1,
        ),
        signature: const [4, 5, 6],
      );

      expect(
        ActivationCredential.parse(license.serialized),
        isA<LicenseCredential>(),
      );
      expect(
        ActivationCredential.parse(transfer.serialized),
        isA<TransferCredential>(),
      );
      expect(
        () => ActivationCredential.parse('{"payload":{},"signature":""}'),
        throwsFormatException,
      );
    },
  );
}
