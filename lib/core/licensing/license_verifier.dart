import 'dart:convert';

import 'package:cryptography/cryptography.dart';

import 'license_models.dart';

enum LicenseVerificationStatus {
  valid,
  invalidSignature,
  unsupportedEntitlement,
  expired,
  invalidPayload,
  wrongInstallation,
}

final class LicenseVerificationResult {
  const LicenseVerificationResult(this.status);

  final LicenseVerificationStatus status;

  bool get isValid => status == LicenseVerificationStatus.valid;
}

final class LicenseVerifier {
  LicenseVerifier(this.verificationKey);

  static const int _ed25519SignatureLength = 64;

  final SimplePublicKey verificationKey;
  final Ed25519 _algorithm = Ed25519();

  Future<LicenseVerificationResult> verifyLicense(
    SignedLicense signed, {
    required String installationId,
    required DateTime now,
  }) async {
    if (installationId.trim().isEmpty ||
        signed.payload.installationId.trim().isEmpty ||
        signed.payload.licenseId.trim().isEmpty ||
        signed.payload.activationAllowance <= 0) {
      return const LicenseVerificationResult(
        LicenseVerificationStatus.invalidPayload,
      );
    }
    if (signed.payload.installationId != installationId) {
      return const LicenseVerificationResult(
        LicenseVerificationStatus.wrongInstallation,
      );
    }
    if (signed.payload.entitlement != 'full') {
      return const LicenseVerificationResult(
        LicenseVerificationStatus.unsupportedEntitlement,
      );
    }
    if (signed.payload.expiresAt != null &&
        !now.toUtc().isBefore(signed.payload.expiresAt!.toUtc())) {
      return const LicenseVerificationResult(LicenseVerificationStatus.expired);
    }

    return _verifySignature(signed.payload.canonicalJson, signed.signature);
  }

  Future<LicenseVerificationResult> verifyTransferToken(
    SignedTransferToken signed, {
    required String installationId,
    required DateTime now,
  }) async {
    if (installationId.trim().isEmpty ||
        signed.payload.destinationInstallationId.trim().isEmpty ||
        signed.payload.licenseId.trim().isEmpty ||
        signed.payload.activationAllowance <= 0) {
      return const LicenseVerificationResult(
        LicenseVerificationStatus.invalidPayload,
      );
    }
    if (signed.payload.destinationInstallationId != installationId) {
      return const LicenseVerificationResult(
        LicenseVerificationStatus.wrongInstallation,
      );
    }

    return _verifySignature(signed.payload.canonicalJson, signed.signature);
  }

  Future<LicenseVerificationResult> _verifySignature(
    String canonicalJson,
    List<int> signature,
  ) async {
    if (signature.length != _ed25519SignatureLength) {
      return const LicenseVerificationResult(
        LicenseVerificationStatus.invalidSignature,
      );
    }

    final valid = await _algorithm.verify(
      utf8.encode(canonicalJson),
      signature: Signature(signature, publicKey: verificationKey),
    );
    return LicenseVerificationResult(
      valid
          ? LicenseVerificationStatus.valid
          : LicenseVerificationStatus.invalidSignature,
    );
  }
}
