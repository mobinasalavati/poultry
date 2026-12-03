import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/backup/backup_crypto.dart';
import 'package:poultryfarm/core/backup/backup_service.dart';

void main() {
  test(
    'exports and inspects a summary without exposing the password',
    () async {
      final service = BackupService(
        crypto: BackupCrypto(),
        exportData: () async => <String, Object?>{
          'appProfiles': <Object?>[],
          'farms': [
            <String, Object?>{'id': 'farm-1'},
          ],
          'flocks': [
            <String, Object?>{'farmId': 'farm-1', 'status': 'active'},
            <String, Object?>{'farmId': 'farm-1', 'status': 'completed'},
          ],
          'flockSales': <Object?>[],
          'counterparties': <Object?>[],
          'settlements': <Object?>[],
          'settlementAllocations': <Object?>[],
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
    },
  );

  test('restores only after current PIN verification', () async {
    Map<String, Object?>? restored;
    final service = BackupService(
      crypto: BackupCrypto(),
      exportData: () async => _emptyData(),
      replaceData: (data) async => restored = data,
      verifyPin: (pin) async => pin == '1234',
      now: () => DateTime.utc(2026, 1, 2),
    );
    final bytes = await service.exportBackup(password: 'secret123');

    await expectLater(
      service.restoreBackup(bytes, password: 'secret123', currentPin: 'wrong'),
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

  group('document versions', () {
    Future<Uint8List> encrypt(
      Map<String, Object?> document,
      String password,
    ) async {
      final plaintext = Uint8List.fromList(utf8.encode(jsonEncode(document)));
      final envelope = await BackupCrypto().encrypt(
        plaintext,
        password: password,
      );
      return Uint8List.fromList(utf8.encode(envelope.serialized));
    }

    BackupService serviceWith({
      required void Function(Map<String, dynamic>) onReplace,
      Future<Map<String, Object?>> Function()? exportData,
    }) => BackupService(
      crypto: BackupCrypto(),
      exportData: exportData ?? () async => _emptyData(),
      replaceData: (data) async => onReplace(data),
      verifyPin: (_) async => true,
      now: () => DateTime.utc(2026, 1, 2),
    );

    Map<String, Object?> document(int version, Map<String, Object?> data) => {
      'formatVersion': version,
      'exportedAt': '2026-01-02T00:00:00.000Z',
      'data': data,
    };

    test(
      'inspectBackup of a fresh export reports formatVersion 4, inside the '
      'version 1 envelope',
      () async {
        final service = serviceWith(onReplace: (_) {});

        final bytes = await service.exportBackup(password: 'secret123');
        final summary = await service.inspectBackup(bytes, 'secret123');

        expect(summary.formatVersion, 4);
        final envelope = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
        expect(envelope['formatVersion'], 1);
      },
    );

    test('a v1 document restores into one default farm', () async {
      Map<String, dynamic>? restored;
      final service = serviceWith(onReplace: (data) => restored = data);
      final bytes = await encrypt(
        document(1, {
          'appProfiles': [
            {
              'id': 'profile-1',
              'displayName': 'مزرعه قدیمی',
              'createdAt': '2026-01-01T00:00:00.000Z',
            },
          ],
          'flocks': [
            {'id': 'flock-1', 'status': 'completed'},
            {'id': 'flock-2', 'status': 'active'},
          ],
        }),
        'secret123',
      );

      final summary = await service.inspectBackup(bytes, 'secret123');
      await service.restoreBackup(
        bytes,
        password: 'secret123',
        currentPin: '1234',
      );

      expect(summary.formatVersion, 1);
      expect(summary.flockCount, 2);
      expect(summary.activeFlockCount, 1);
      final farms = restored!['farms'] as List;
      expect(farms, hasLength(1));
      final farmId = (farms.single as Map)['id'];
      expect((farms.single as Map)['name'], 'مزرعه قدیمی');
      for (final flock in restored!['flocks'] as List) {
        expect((flock as Map)['farmId'], farmId);
      }
      final profile = (restored!['appProfiles'] as List).single as Map;
      expect(profile['lastSelectedFarmId'], farmId);
    });

    test('a v1 document with two active flocks is refused', () async {
      var replaced = false;
      final service = serviceWith(onReplace: (_) => replaced = true);
      final bytes = await encrypt(
        document(1, {
          'appProfiles': <Object?>[],
          'flocks': [
            {'id': 'a', 'status': 'active'},
            {'id': 'b', 'status': 'active'},
          ],
        }),
        'secret123',
      );

      await expectLater(
        service.inspectBackup(bytes, 'secret123'),
        throwsA(isA<BackupRestoreException>()),
      );
      await expectLater(
        service.restoreBackup(bytes, password: 'secret123', currentPin: '1'),
        throwsA(isA<BackupRestoreException>()),
      );
      expect(replaced, isFalse);
    });

    test('a v2 document without farms is refused before replaceData', () async {
      var replaced = false;
      final service = serviceWith(onReplace: (_) => replaced = true);
      final bytes = await encrypt(
        document(2, {'appProfiles': <Object?>[], 'flocks': <Object?>[]}),
        'secret123',
      );

      await expectLater(
        service.restoreBackup(bytes, password: 'secret123', currentPin: '1'),
        throwsA(isA<BackupRestoreException>()),
      );
      expect(replaced, isFalse);
    });

    test('flocks that are not a list are refused, not a cast error', () async {
      var replaced = false;
      final service = serviceWith(onReplace: (_) => replaced = true);
      final bytes = await encrypt(
        document(2, {
          'appProfiles': <Object?>[],
          'farms': <Object?>[],
          'flocks': 'broken',
        }),
        'secret123',
      );

      await expectLater(
        service.restoreBackup(bytes, password: 'secret123', currentPin: '1'),
        throwsA(isA<BackupRestoreException>()),
      );
      expect(replaced, isFalse);
    });

    test('a dangling flock farmId is refused before replaceData', () async {
      var replaced = false;
      final service = serviceWith(onReplace: (_) => replaced = true);
      final bytes = await encrypt(
        document(2, {
          'appProfiles': <Object?>[],
          'farms': [
            {'id': 'farm-1'},
          ],
          'flocks': [
            {'id': 'a', 'farmId': 'ghost', 'status': 'completed'},
          ],
        }),
        'secret123',
      );

      await expectLater(
        service.restoreBackup(bytes, password: 'secret123', currentPin: '1'),
        throwsA(isA<BackupRestoreException>()),
      );
      expect(replaced, isFalse);
    });

    test('a valid lastSelectedFarmId survives a restore', () async {
      Map<String, dynamic>? restored;
      final service = serviceWith(onReplace: (data) => restored = data);
      final bytes = await encrypt(
        document(2, {
          'appProfiles': [
            {'id': 'p', 'lastSelectedFarmId': 'farm-2'},
          ],
          'farms': [
            {'id': 'farm-1'},
            {'id': 'farm-2'},
          ],
          'flocks': <Object?>[],
        }),
        'secret123',
      );

      await service.restoreBackup(
        bytes,
        password: 'secret123',
        currentPin: '1',
      );

      final profile = (restored!['appProfiles'] as List).single as Map;
      expect(profile['lastSelectedFarmId'], 'farm-2');
    });

    test('a v2 document still restores after the version bump', () async {
      Map<String, dynamic>? restored;
      final service = serviceWith(onReplace: (data) => restored = data);
      final bytes = await encrypt(
        document(2, {
          'appProfiles': <Object?>[],
          'farms': [
            {'id': 'farm-1', 'name': 'الف'},
          ],
          'flocks': [
            {'id': 'flock-1', 'farmId': 'farm-1', 'status': 'active'},
          ],
        }),
        'secret123',
      );

      final summary = await service.inspectBackup(bytes, 'secret123');
      await service.restoreBackup(
        bytes,
        password: 'secret123',
        currentPin: '1234',
      );

      expect(summary.formatVersion, 2);
      expect(restored?['flockSales'], isEmpty);
      expect((restored?['flocks'] as List), hasLength(1));
    });

    test('a v1 document restores', () async {
      Map<String, dynamic>? restored;
      final service = serviceWith(onReplace: (data) => restored = data);
      final bytes = await encrypt(
        document(1, {
          'appProfiles': <Object?>[],
          'flocks': [
            {'id': 'flock-1', 'status': 'completed'},
          ],
        }),
        'secret123',
      );

      await service.restoreBackup(
        bytes,
        password: 'secret123',
        currentPin: '1234',
      );

      expect(restored?['flockSales'], isEmpty);
      expect((restored?['farms'] as List), hasLength(1));
    });

    test('a v3 document with an inconsistent sale is refused before '
        'replaceData', () async {
      var replaced = false;
      final service = serviceWith(onReplace: (_) => replaced = true);
      final bytes = await encrypt(
        document(3, {
          ..._emptyData(),
          'farms': [
            {'id': 'farm-1', 'name': 'الف'},
          ],
          'flocks': [
            {'id': 'flock-1', 'farmId': 'farm-1', 'status': 'active'},
          ],
          'flockSales': [
            {
              'id': 'sale-1',
              'flockId': 'flock-1',
              'financialEntryId': 'ghost',
              'totalAmountRial': 100,
            },
          ],
        }),
        'secret123',
      );

      await expectLater(
        service.restoreBackup(
          bytes,
          password: 'secret123',
          currentPin: '1234',
        ),
        throwsA(isA<BackupRestoreException>()),
      );
      expect(replaced, isFalse);
    });

    test('an unknown document version is refused', () async {
      final service = serviceWith(onReplace: (_) {});
      final bytes = await encrypt(document(5, _emptyData()), 'secret123');

      await expectLater(
        service.inspectBackup(bytes, 'secret123'),
        throwsA(isA<BackupRestoreException>()),
      );
    });
  });
}

Map<String, Object?> _emptyData() => <String, Object?>{
  'appProfiles': <Object?>[],
  'farms': <Object?>[],
  'flocks': <Object?>[],
  'flockSales': <Object?>[],
  'counterparties': <Object?>[],
  'settlements': <Object?>[],
  'settlementAllocations': <Object?>[],
};
