import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/security/biometric_service.dart';
import 'package:poultryfarm/core/security/key_store.dart';
import 'package:poultryfarm/core/security/pin_service.dart';
import 'package:poultryfarm/features/authentication/application/auth_controller.dart';

void main() {
  test('biometric failure does not remove PIN fallback', () async {
    final keyStore = _FakeKeyStore();
    final controller = AuthController(
      keyStore: keyStore,
      pinService: PinService(),
      biometricService: _FakeBiometricService(result: false),
    );

    await controller.configurePin('۱۲۳۴');

    expect(await controller.unlockWithBiometrics(), isFalse);
    expect(await controller.unlockWithPin('۱۲۳۴'), isTrue);
  });
}

final class _FakeKeyStore implements SecureKeyStore {
  final _values = <String, String>{};

  @override
  Future<void> delete(String key) async => _values.remove(key);

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> write(String key, String value) async {
    _values[key] = value;
  }
}

final class _FakeBiometricService implements BiometricService {
  _FakeBiometricService({required this.result});

  final bool result;

  @override
  Future<bool> authenticate(String localizedReason) async => result;

  @override
  Future<bool> isAvailable() async => true;
}
