import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';

final class PinValidationException implements Exception {
  const PinValidationException(this.message);

  final String message;

  @override
  String toString() => message;
}

final class StoredPin {
  const StoredPin({required this.saltBase64, required this.hashBase64});

  final String saltBase64;
  final String hashBase64;

  String get serialized => '$saltBase64.$hashBase64';

  factory StoredPin.fromSerialized(String value) {
    final parts = value.split('.');
    if (parts.length != 2 || parts.any((part) => part.isEmpty)) {
      throw const FormatException('Malformed stored PIN');
    }

    final salt = base64Url.decode(parts[0]);
    final hash = base64Url.decode(parts[1]);
    if (salt.length != 16 || hash.length != 32) {
      throw const FormatException('Malformed stored PIN');
    }

    return StoredPin(saltBase64: parts[0], hashBase64: parts[1]);
  }
}

final class PinService {
  PinService()
    : _pbkdf2 = Pbkdf2.hmacSha256(iterations: 100000, bits: 256);

  static const _saltLength = 16;
  static const _hashLength = 32;

  final Pbkdf2 _pbkdf2;

  Future<StoredPin> create(String pin) async {
    final normalizedPin = _normalizeAndValidate(pin);
    final random = Random.secure();
    final salt = List<int>.generate(
      _saltLength,
      (_) => random.nextInt(256),
    );
    final hash = await _derive(normalizedPin, salt);

    return StoredPin(
      saltBase64: base64Url.encode(salt),
      hashBase64: base64Url.encode(hash),
    );
  }

  Future<bool> verify(String pin, StoredPin stored) async {
    late final String normalizedPin;
    try {
      normalizedPin = _normalizeAndValidate(pin);
    } on PinValidationException {
      return false;
    }

    try {
      final salt = base64Url.decode(stored.saltBase64);
      final expectedHash = base64Url.decode(stored.hashBase64);
      if (salt.length != _saltLength || expectedHash.length != _hashLength) {
        return false;
      }

      final actualHash = await _derive(normalizedPin, salt);
      return _constantTimeEquals(actualHash, expectedHash);
    } on FormatException {
      return false;
    }
  }

  Future<List<int>> _derive(String pin, List<int> salt) async {
    final secretKey = await _pbkdf2.deriveKeyFromPassword(
      password: pin,
      nonce: salt,
    );
    return secretKey.extractBytes();
  }

  String _normalizeAndValidate(String pin) {
    final normalized = StringBuffer();
    var digitCount = 0;

    for (final codePoint in pin.runes) {
      final digit = _normalizeDigit(codePoint);
      if (digit < 0x30 || digit > 0x39) {
        throw const PinValidationException('PIN باید فقط شامل رقم باشد');
      }
      normalized.writeCharCode(digit);
      digitCount++;
    }

    if (digitCount < 4) {
      throw const PinValidationException('PIN باید حداقل چهار رقم باشد');
    }
    return normalized.toString();
  }

  int _normalizeDigit(int codePoint) {
    if (codePoint >= 0x06f0 && codePoint <= 0x06f9) {
      return codePoint - 0x06f0 + 0x30;
    }
    if (codePoint >= 0x0660 && codePoint <= 0x0669) {
      return codePoint - 0x0660 + 0x30;
    }
    return codePoint;
  }

  bool _constantTimeEquals(List<int> first, List<int> second) {
    if (first.length != second.length) {
      return false;
    }

    var difference = 0;
    for (var index = 0; index < first.length; index++) {
      difference |= first[index] ^ second[index];
    }
    return difference == 0;
  }
}
