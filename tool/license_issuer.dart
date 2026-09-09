import 'dart:convert';

import 'package:cryptography/cryptography.dart';

import 'package:poultryfarm/core/licensing/license_models.dart';

Future<SignedLicense> issueLicense(
  LicensePayload payload,
  SimpleKeyPair signingKey,
) async {
  final signature = await Ed25519().sign(
    utf8.encode(payload.canonicalJson),
    keyPair: signingKey,
  );
  return SignedLicense(payload: payload, signature: signature.bytes);
}

Future<SignedTransferToken> issueTransferToken(
  TransferPayload payload,
  SimpleKeyPair signingKey,
) async {
  final signature = await Ed25519().sign(
    utf8.encode(payload.canonicalJson),
    keyPair: signingKey,
  );
  return SignedTransferToken(payload: payload, signature: signature.bytes);
}
