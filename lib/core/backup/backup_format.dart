import 'dart:convert';
import 'dart:typed_data';

final class BackupEnvelope {
  const BackupEnvelope({
    required this.formatVersion,
    required this.salt,
    required this.nonce,
    required this.ciphertext,
    required this.authTag,
  });

  final int formatVersion;
  final Uint8List salt;
  final Uint8List nonce;
  final Uint8List ciphertext;
  final Uint8List authTag;

  BackupEnvelope copyWith({
    int? formatVersion,
    Uint8List? salt,
    Uint8List? nonce,
    Uint8List? ciphertext,
    Uint8List? authTag,
  }) {
    return BackupEnvelope(
      formatVersion: formatVersion ?? this.formatVersion,
      salt: salt ?? this.salt,
      nonce: nonce ?? this.nonce,
      ciphertext: ciphertext ?? this.ciphertext,
      authTag: authTag ?? this.authTag,
    );
  }

  String get serialized => jsonEncode(<String, Object>{
        'formatVersion': formatVersion,
        'salt': base64Url.encode(salt),
        'nonce': base64Url.encode(nonce),
        'ciphertext': base64Url.encode(ciphertext),
        'authTag': base64Url.encode(authTag),
      });

  factory BackupEnvelope.fromSerialized(String value) {
    final json = jsonDecode(value) as Map<String, dynamic>;
    final version = json['formatVersion'];
    if (version != 1) {
      throw FormatException('Unsupported backup format version: $version');
    }
    try {
      return BackupEnvelope(
        formatVersion: version as int,
        salt: Uint8List.fromList(base64Url.decode(json['salt'] as String)),
        nonce: Uint8List.fromList(base64Url.decode(json['nonce'] as String)),
        ciphertext: Uint8List.fromList(
          base64Url.decode(json['ciphertext'] as String),
        ),
        authTag: Uint8List.fromList(base64Url.decode(json['authTag'] as String)),
      );
    } on FormatException {
      rethrow;
    } catch (error) {
      throw FormatException('Malformed backup envelope: $error');
    }
  }
}
