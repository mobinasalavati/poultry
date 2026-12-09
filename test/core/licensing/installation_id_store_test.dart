import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/licensing/installation_id_store.dart';

import '../../support/fakes.dart';

void main() {
  test('generates and persists a stable installationId once', () async {
    final keyStore = FakeKeyStore();
    final store = InstallationIdStore(keyStore);

    final first = await store.getOrCreate();
    final second = await store.getOrCreate();

    expect(first, isNotEmpty);
    expect(second, first);
    expect(await keyStore.read(InstallationIdStore.storageKey), first);
  });

  test('replaces blank stored value with a fresh installationId', () async {
    final keyStore = FakeKeyStore();
    await keyStore.write(InstallationIdStore.storageKey, '   ');
    final store = InstallationIdStore(keyStore);

    final id = await store.getOrCreate();

    expect(id.trim(), isNotEmpty);
  });
}
