import 'dart:convert';
import 'dart:typed_data';

import 'backup_crypto.dart';
import 'backup_format.dart';

final class BackupSummary {
  const BackupSummary({
    required this.flockCount,
    required this.activeFlockCount,
    required this.exportedAt,
    required this.formatVersion,
  });

  final int flockCount;
  final int activeFlockCount;
  final DateTime exportedAt;
  final int formatVersion;
}

final class BackupRestoreException implements Exception {
  const BackupRestoreException(this.message);

  final String message;

  @override
  String toString() => message;
}

typedef BackupDataReader = Future<Map<String, Object?>> Function();
typedef BackupDataReplacer = Future<void> Function(Map<String, dynamic> data);
typedef PinVerifier = Future<bool> Function(String pin);

final class BackupService {
  BackupService({
    required this.crypto,
    required this.exportData,
    required this.replaceData,
    required this.verifyPin,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final BackupCrypto crypto;
  final BackupDataReader exportData;
  final BackupDataReplacer replaceData;
  final PinVerifier verifyPin;
  final DateTime Function() _now;

  Future<Uint8List> exportBackup({required String password}) async {
    final document = <String, Object?>{
      'formatVersion': 1,
      'exportedAt': _now().toUtc().toIso8601String(),
      'data': await exportData(),
    };
    final plaintext = Uint8List.fromList(utf8.encode(jsonEncode(document)));
    final envelope = await crypto.encrypt(plaintext, password: password);
    return Uint8List.fromList(utf8.encode(envelope.serialized));
  }

  Future<BackupSummary> inspectBackup(
    Uint8List bytes,
    String password,
  ) async {
    final document = await _decode(bytes, password);
    final data = document['data'] as Map<String, dynamic>;
    final flocks = data['flocks'];
    if (flocks is! List) {
      throw const BackupRestoreException('Backup flock data is invalid');
    }
    final activeCount = flocks.where((flock) {
      return flock is Map && flock['status'] == 'active';
    }).length;
    if (activeCount > 1) {
      throw const BackupRestoreException(
        'Backup contains more than one active flock',
      );
    }
    return BackupSummary(
      flockCount: flocks.length,
      activeFlockCount: activeCount,
      exportedAt: DateTime.parse(document['exportedAt'] as String),
      formatVersion: document['formatVersion'] as int,
    );
  }

  Future<void> restoreBackup(
    Uint8List bytes, {
    required String password,
    required String currentPin,
  }) async {
    if (!await verifyPin(currentPin)) {
      throw const BackupRestoreException('Current PIN verification failed');
    }
    final document = await _decode(bytes, password);
    final data = document['data'] as Map<String, dynamic>;
    final flocks = data['flocks'];
    if (flocks is! List) {
      throw const BackupRestoreException('Backup flock data is invalid');
    }
    final activeCount = flocks.where((flock) {
      return flock is Map && flock['status'] == 'active';
    }).length;
    if (activeCount > 1) {
      throw const BackupRestoreException(
        'Backup contains more than one active flock',
      );
    }
    await replaceData(data);
  }

  Future<Map<String, dynamic>> _decode(
    Uint8List bytes,
    String password,
  ) async {
    try {
      final envelope = BackupEnvelope.fromSerialized(utf8.decode(bytes));
      final plaintext = await crypto.decrypt(envelope, password: password);
      final document = jsonDecode(utf8.decode(plaintext));
      if (document is! Map<String, dynamic> ||
          document['formatVersion'] != 1 ||
          document['data'] is! Map<String, dynamic>) {
        throw const BackupRestoreException('Invalid backup document');
      }
      return document;
    } on BackupRestoreException {
      rethrow;
    } catch (error) {
      throw BackupRestoreException('Unable to read backup: $error');
    }
  }
}
