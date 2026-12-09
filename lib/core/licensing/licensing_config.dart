import 'dart:convert';

import 'package:cryptography/cryptography.dart';

/// Base64url-encoded 32-byte Ed25519 public verification key.
///
/// Supply via `--dart-define=POULTRY_LICENSE_PUBLIC_KEY=...` for builds or
/// populate `defaultValue` during the human release key ceremony. Never store a
/// private signing seed in the repository.
const String embeddedLicensePublicKeyBase64 = String.fromEnvironment(
  'POULTRY_LICENSE_PUBLIC_KEY',
  defaultValue: 'g0KpqH4ncEtXmjewqn9t7rbUxkUKdDIXUj6OsWrrlt8=',
);

/// Decodes and validates the configured 32-byte Ed25519 public verification key.
SimplePublicKey embeddedLicensePublicKey({String? overrideBase64}) {
  final encoded = (overrideBase64 ?? embeddedLicensePublicKeyBase64).trim();
  if (encoded.isEmpty) {
    throw StateError(
      'Embedded license public key is not configured '
      '(set POULTRY_LICENSE_PUBLIC_KEY or run the release key ceremony).',
    );
  }
  final List<int> bytes;
  try {
    bytes = base64Url.decode(base64Url.normalize(encoded));
  } on FormatException catch (error) {
    throw StateError(
      'Embedded license public key is not valid base64url: $error',
    );
  }
  if (bytes.length != 32) {
    throw StateError(
      'Embedded license public key must decode to 32 bytes, got ${bytes.length}',
    );
  }
  return SimplePublicKey(bytes, type: KeyPairType.ed25519);
}
