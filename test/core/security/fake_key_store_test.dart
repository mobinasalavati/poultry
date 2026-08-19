import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/security/key_store.dart';

void main() {
  test('key-store writes, reads, and deletes values', () async {
    final store = _FakeKeyStore();

    await store.write('pin', 'stored-value');
    expect(await store.read('pin'), 'stored-value');

    await store.delete('pin');
    expect(await store.read('pin'), isNull);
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
