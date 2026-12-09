import '../security/key_store.dart';
import 'license_models.dart';
import 'license_verifier.dart';

abstract interface class LicenseRepository {
  String get installationId;

  Future<LicenseVerificationResult> activate(SignedLicense license);

  Future<LicenseVerificationResult> activateTransfer(SignedTransferToken token);

  Future<LicenseVerificationResult> activateCode(String raw);

  Future<SignedLicense?> current();

  Future<bool> hasValidActivation();
}

final class LocalLicenseRepository implements LicenseRepository {
  LocalLicenseRepository({
    required this.keyStore,
    required this.verifier,
    required this.installationId,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  static const storageKey = 'license.signed';
  static const transferStorageKey = 'license.transfer';

  final SecureKeyStore keyStore;
  final LicenseVerifier verifier;
  @override
  final String installationId;
  final DateTime Function() _now;

  @override
  Future<LicenseVerificationResult> activate(SignedLicense license) async {
    final result = await verifier.verifyLicense(
      license,
      installationId: installationId,
      now: _now().toUtc(),
    );
    if (result.isValid) {
      await keyStore.write(storageKey, license.serialized);
      await keyStore.delete(transferStorageKey);
    }
    return result;
  }

  @override
  Future<LicenseVerificationResult> activateTransfer(
    SignedTransferToken token,
  ) async {
    final result = await verifier.verifyTransferToken(
      token,
      installationId: installationId,
      now: _now().toUtc(),
    );
    if (result.isValid) {
      await keyStore.write(transferStorageKey, token.serialized);
      await keyStore.delete(storageKey);
    }
    return result;
  }

  @override
  Future<LicenseVerificationResult> activateCode(String raw) async {
    final credential = ActivationCredential.parse(raw);
    return switch (credential) {
      LicenseCredential(:final license) => await activate(license),
      TransferCredential(:final token) => await activateTransfer(token),
    };
  }

  /// Returns the stored full license when activated via `activate`, or `null`
  /// when unlicensed or activated via `activateTransfer`. Use
  /// [hasValidActivation] to check whether the device is currently unlocked.
  @override
  Future<SignedLicense?> current() async {
    final serialized = await keyStore.read(storageKey);
    if (serialized == null) {
      return null;
    }
    try {
      return SignedLicense.fromSerialized(serialized);
    } on FormatException {
      return null;
    }
  }

  @override
  Future<bool> hasValidActivation() async {
    final now = _now().toUtc();
    final license = await current();
    if (license != null) {
      final result = await verifier.verifyLicense(
        license,
        installationId: installationId,
        now: now,
      );
      if (result.isValid) return true;
    }
    final rawTransfer = await keyStore.read(transferStorageKey);
    if (rawTransfer == null) return false;
    try {
      final token = SignedTransferToken.fromSerialized(rawTransfer);
      final result = await verifier.verifyTransferToken(
        token,
        installationId: installationId,
        now: now,
      );
      return result.isValid;
    } on FormatException {
      return false;
    }
  }
}
