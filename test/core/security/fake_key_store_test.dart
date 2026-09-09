import 'package:flutter_test/flutter_test.dart';
import '../../support/fakes.dart';

void main() {
  test('key-store writes, reads, and deletes values', () async {
    final store = FakeKeyStore();

    await store.write('pin', 'stored-value');
    expect(await store.read('pin'), 'stored-value');

    await store.delete('pin');
    expect(await store.read('pin'), isNull);
  });
}
