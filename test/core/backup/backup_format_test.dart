import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/backup/backup_format.dart';

void main() {
  test('round-trips a versioned backup envelope', () {
    final envelope = BackupEnvelope(
      formatVersion: 1,
      salt: Uint8List.fromList([1, 2, 3]),
      nonce: Uint8List.fromList([4, 5, 6]),
      ciphertext: Uint8List.fromList([7, 8]),
      authTag: Uint8List.fromList([9, 10]),
    );

    final decoded = BackupEnvelope.fromSerialized(envelope.serialized);

    expect(decoded.formatVersion, 1);
    expect(decoded.salt, Uint8List.fromList([1, 2, 3]));
    expect(decoded.ciphertext, Uint8List.fromList([7, 8]));
  });

  test('rejects unsupported backup format versions', () {
    expect(
      () => BackupEnvelope.fromSerialized(
        '{"formatVersion":99,"salt":"AQ==","nonce":"AQ==","ciphertext":"AQ==","authTag":"AQ=="}',
      ),
      throwsFormatException,
    );
  });
}
