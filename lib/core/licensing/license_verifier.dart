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

  final SimplePublicKey verificationKey;
  final Ed25519 _algorithm = Ed25519();

  Future<LicenseVerificationResult> verifyLicense(
    SignedLicense signed, {
    required String installationId,
    required DateTime now,
  }) async {
    if (installationId.trim().isEmpty ||
        signed.payload.activationAllowance <= 0) {
      return const LicenseVerificationResult(
        LicenseVerificationStatus.invalidPayload,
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

    final valid = await _algorithm.verify(
      utf8.encode(signed.payload.canonicalJson),
      signature: Signature(
        signed.signature,
        publicKey: verificationKey,
      ),
    );
    return LicenseVerificationResult(
      valid
          ? LicenseVerificationStatus.valid
          : LicenseVerificationStatus.invalidSignature,
    );
  }

  Future<LicenseVerificationResult> verifyTransferToken(
    SignedTransferToken signed, {
    required String installationId,
    required DateTime now,
  }) async {
    if (signed.payload.activationAllowance <= 0 ||
        signed.payload.destinationInstallationId != installationId ||
        now.toUtc().isBefore(signed.payload.issuedAt.toUtc())) {
      return const LicenseVerificationResult(
        LicenseVerificationStatus.wrongInstallation,
      );
    }

    final valid = await _algorithm.verify(
      utf8.encode(signed.payload.canonicalJson),
      signature: Signature(
        signed.signature,
        publicKey: verificationKey,
      ),
    );
    return LicenseVerificationResult(
      valid
          ? LicenseVerificationStatus.valid
          : LicenseVerificationStatus.invalidSignature,
    );
  }
}
