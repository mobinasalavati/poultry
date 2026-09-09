import 'package:poultryfarm/core/security/biometric_service.dart';
import 'package:poultryfarm/core/security/key_store.dart';

/// In-memory [SecureKeyStore] for tests. Values live only for the test.
final class FakeKeyStore implements SecureKeyStore {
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

/// Fake [BiometricService] with independent flags for whether the device
/// reports biometric hardware ([available]) and whether a prompt succeeds
/// ([authenticateSucceeds]).
final class FakeBiometricService implements BiometricService {
  FakeBiometricService({
    this.available = false,
    this.authenticateSucceeds = false,
  });

  final bool available;
  final bool authenticateSucceeds;

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<bool> authenticate(String localizedReason) async =>
      authenticateSucceeds;
}
