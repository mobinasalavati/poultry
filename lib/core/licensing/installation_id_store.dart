import 'package:uuid/uuid.dart';

import '../security/key_store.dart';

final class InstallationIdStore {
  const InstallationIdStore(this.keyStore, {Uuid? uuid})
    : _uuid = uuid ?? const Uuid();

  static const storageKey = 'license.installation_id';

  final SecureKeyStore keyStore;
  final Uuid _uuid;

  Future<String> getOrCreate() async {
    final existing = await keyStore.read(storageKey);
    if (existing != null && existing.trim().isNotEmpty) {
      return existing;
    }
    final generated = _uuid.v4();
    await keyStore.write(storageKey, generated);
    return generated;
  }
}
