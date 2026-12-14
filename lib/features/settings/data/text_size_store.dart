import '../../../core/security/key_store.dart';
import '../domain/app_text_size.dart';

/// A device preference, independent of farm profiles and backups.
final class TextSizeStore {
  TextSizeStore(this.keyStore);

  final SecureKeyStore keyStore;
  static const storageKey = 'app_text_size';

  Future<AppTextSize> read() async =>
      AppTextSize.parse(await keyStore.read(storageKey));

  Future<void> write(AppTextSize size) => keyStore.write(storageKey, size.name);
}
