import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/backup/backup_crypto.dart';

void main() {
  test('encrypts and decrypts backup bytes with the correct password', () async {
    final crypto = BackupCrypto();
    final plaintext = Uint8List.fromList(utf8.encode('farm records'));

    final envelope = await crypto.encrypt(plaintext, password: 'secret123');
    final restored = await crypto.decrypt(envelope, password: 'secret123');

    expect(restored, plaintext);
    expect(envelope.serialized, isNot(contains('secret123')));
  });

  test('rejects a wrong password', () async {
    final crypto = BackupCrypto();
    final envelope = await crypto.encrypt(
      Uint8List.fromList(utf8.encode('farm records')),
      password: 'secret123',
    );

    expect(
      () => crypto.decrypt(envelope, password: 'wrongpass'),
      throwsA(anything),
    );
  });

  test('rejects tampered ciphertext', () async {
    final crypto = BackupCrypto();
    final envelope = await crypto.encrypt(
      Uint8List.fromList(utf8.encode('farm records')),
      password: 'secret123',
    );
    final tampered = envelope.copyWith(
      ciphertext: Uint8List.fromList([
        ...envelope.ciphertext,
        envelope.ciphertext.first ^ 1,
      ]),
    );

    expect(
      () => crypto.decrypt(tampered, password: 'secret123'),
      throwsA(anything),
    );
  });
}
