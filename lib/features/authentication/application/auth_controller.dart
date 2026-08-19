import '../../../core/security/biometric_service.dart';
import '../../../core/security/key_store.dart';
import '../../../core/security/pin_service.dart';

final class AuthController {
  AuthController({
    required this.keyStore,
    required this.pinService,
    required this.biometricService,
  });

  static const pinStorageKey = 'auth.pin';
  static const biometricEnabledStorageKey = 'auth.biometric_enabled';

  final SecureKeyStore keyStore;
  final PinService pinService;
  final BiometricService biometricService;

  Future<void> configurePin(String pin) async {
    final storedPin = await pinService.create(pin);
    await keyStore.write(pinStorageKey, storedPin.serialized);
  }

  Future<bool> unlockWithPin(String pin) async {
    final serializedPin = await keyStore.read(pinStorageKey);
    if (serializedPin == null) {
      return false;
    }

    try {
      final storedPin = StoredPin.fromSerialized(serializedPin);
      return await pinService.verify(pin, storedPin);
    } on FormatException {
      return false;
    }
  }

  Future<bool> unlockWithBiometrics() async {
    if (!await biometricService.isAvailable()) {
      return false;
    }

    return biometricService.authenticate('برای ورود به برنامه احراز هویت کنید');
  }
}
