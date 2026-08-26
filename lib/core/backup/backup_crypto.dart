import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

import 'backup_format.dart';

final class BackupCrypto {
  BackupCrypto()
      : _cipher = AesGcm.with256bits(),
        _kdf = Pbkdf2.hmacSha256(iterations: 100000, bits: 256);

  static const _saltLength = 16;
  static const _nonceLength = 12;

  final AesGcm _cipher;
  final Pbkdf2 _kdf;

  Future<BackupEnvelope> encrypt(
    Uint8List plaintext, {
    required String password,
  }) async {
    _validatePassword(password);
    final random = Random.secure();
    final salt = List<int>.generate(_saltLength, (_) => random.nextInt(256));
    final nonce = List<int>.generate(_nonceLength, (_) => random.nextInt(256));
    final key = await _deriveKey(password, salt);
    final box = await _cipher.encrypt(
      plaintext,
      secretKey: key,
      nonce: nonce,
    );
    return BackupEnvelope(
      formatVersion: 1,
      salt: Uint8List.fromList(salt),
      nonce: Uint8List.fromList(box.nonce),
      ciphertext: Uint8List.fromList(box.cipherText),
      authTag: Uint8List.fromList(box.mac.bytes),
    );
  }

  Future<Uint8List> decrypt(
    BackupEnvelope envelope, {
    required String password,
  }) async {
    _validatePassword(password);
    if (envelope.formatVersion != 1) {
      throw FormatException('Unsupported backup format version');
    }
    final key = await _deriveKey(password, envelope.salt);
    final box = SecretBox(
      envelope.ciphertext,
      nonce: envelope.nonce,
      mac: Mac(envelope.authTag),
    );
    final plaintext = await _cipher.decrypt(box, secretKey: key);
    return Uint8List.fromList(plaintext);
  }

  Future<SecretKey> _deriveKey(String password, List<int> salt) {
    return _kdf.deriveKeyFromPassword(password: password, nonce: salt);
  }

  void _validatePassword(String password) {
    if (password.length < 8) {
      throw ArgumentError('Backup password must contain at least 8 characters');
    }
  }
}
