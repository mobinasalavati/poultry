import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/licensing/licensing_config.dart';

void main() {
  test(
    'embeddedLicensePublicKey decodes a valid 32-byte Ed25519 key',
    () async {
      final keyPair = await Ed25519().newKeyPair();
      final publicKey = await keyPair.extractPublicKey();
      final parsed = embeddedLicensePublicKey(
        overrideBase64: base64Url.encode(publicKey.bytes),
      );
      expect(parsed.type, KeyPairType.ed25519);
      expect(parsed.bytes, publicKey.bytes);

      final unpadded = embeddedLicensePublicKey(
        overrideBase64: base64Url.encode(publicKey.bytes).replaceAll('=', ''),
      );
      expect(unpadded.bytes, publicKey.bytes);
    },
  );

  test('embeddedLicensePublicKey rejects empty, malformed, or wrong-length keys with StateError', () {
    expect(
      () => embeddedLicensePublicKey(overrideBase64: ''),
      throwsStateError,
    );
    expect(
      () => embeddedLicensePublicKey(overrideBase64: '!!!not-base64!!!'),
      throwsStateError,
    );
    expect(
      () => embeddedLicensePublicKey(
        overrideBase64: base64Url.encode(const [1, 2, 3]),
      ),
      throwsStateError,
    );
    if (embeddedLicensePublicKeyBase64.trim().isEmpty) {
      expect(() => embeddedLicensePublicKey(), throwsStateError);
    } else {
      final configured = embeddedLicensePublicKey();
      expect(configured.type, KeyPairType.ed25519);
      expect(configured.bytes.length, 32);
    }
  });
}
