import '../security/key_store.dart';
import 'license_models.dart';
import 'license_verifier.dart';

abstract interface class LicenseRepository {
  Future<LicenseVerificationResult> activate(SignedLicense license);

  Future<SignedLicense?> current();
}

final class LocalLicenseRepository implements LicenseRepository {
  LocalLicenseRepository({
    required this.keyStore,
    required this.verifier,
    required this.installationId,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  static const storageKey = 'license.signed';

  final SecureKeyStore keyStore;
  final LicenseVerifier verifier;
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
    }
    return result;
  }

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
}
