import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/backup/backup_crypto.dart';
import 'package:poultryfarm/core/backup/backup_service.dart';

void main() {
  test('exports and inspects a summary without exposing the password', () async {
    final service = BackupService(
      crypto: BackupCrypto(),
      exportData: () async => <String, Object?>{
        'flocks': [
          <String, Object?>{'status': 'active'},
          <String, Object?>{'status': 'completed'},
        ],
        'records': <String, Object?>{},
      },
      replaceData: (_) async {},
      verifyPin: (_) async => true,
      now: () => DateTime.utc(2026, 1, 2),
    );

    final bytes = await service.exportBackup(password: 'secret123');
    final summary = await service.inspectBackup(bytes, 'secret123');

    expect(summary.flockCount, 2);
    expect(summary.activeFlockCount, 1);
    expect(utf8.decode(bytes), isNot(contains('secret123')));
  });

  test('restores only after current PIN verification', () async {
    Map<String, Object?>? restored;
    final service = BackupService(
      crypto: BackupCrypto(),
      exportData: () async => <String, Object?>{
        'flocks': <Object?>[],
      },
      replaceData: (data) async => restored = data,
      verifyPin: (pin) async => pin == '1234',
      now: () => DateTime.utc(2026, 1, 2),
    );
    final bytes = await service.exportBackup(password: 'secret123');

    await expectLater(
      service.restoreBackup(
        bytes,
        password: 'secret123',
        currentPin: 'wrong',
      ),
      throwsA(isA<BackupRestoreException>()),
    );
    expect(restored, isNull);

    await service.restoreBackup(
      bytes,
      password: 'secret123',
      currentPin: '1234',
    );
    expect(restored, isNotNull);
  });
}
