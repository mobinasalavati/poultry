import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/backup/backup_crypto.dart';
import 'package:poultryfarm/core/backup/backup_migration.dart';
import 'package:poultryfarm/core/backup/backup_service.dart';

Map<String, dynamic> _v3({List<Map<String, dynamic>>? entries}) => {
  'appProfiles': <Object?>[],
  'farms': [
    {'id': 'farm-1', 'name': 'الف'},
  ],
  'flocks': [
    {'id': 'flock-1', 'farmId': 'farm-1', 'status': 'active'},
  ],
  'flockSales': <Object?>[],
  'financialEntries':
      entries ??
      [
        {
          'id': 'e1',
          'flockId': 'flock-1',
          'direction': 'income',
          'amountRial': 100,
          'entryDate': '2026-01-10T00:00:00.000Z',
        },
      ],
};

Map<String, dynamic> _entry(
  String id, {
  String direction = 'income',
  int amount = 100,
  String? counterparty = 'c1',
  String state = 'tracked',
  String date = '2026-01-10T00:00:00.000Z',
}) => {
  'id': id,
  'flockId': 'flock-1',
  'direction': direction,
  'amountRial': amount,
  'entryDate': date,
  'counterpartyId': counterparty,
  'settlementState': state,
};

Map<String, dynamic> _document(
  String id, {
  String direction = 'receipt',
  String? counterparty = 'c1',
  String day = '2026-01-11T00:00:00.000Z',
  int amount = 100,
  String method = 'cash',
  String? origin,
}) => {
  'id': id,
  'direction': direction,
  'counterpartyId': counterparty,
  'settledOn': day,
  'amountRial': amount,
  'method': method,
  'originEntryId': origin,
};

Map<String, dynamic> _share(
  String id,
  String document,
  String entry,
  int amount,
) => {
  'id': id,
  'settlementId': document,
  'financialEntryId': entry,
  'amountRial': amount,
};

/// A valid v4 document: one deal of 100 owed by counterparty `c1`, fully
/// received by one document.
Map<String, dynamic> _v4({
  List<Map<String, dynamic>>? entries,
  List<Map<String, dynamic>>? documents,
  List<Map<String, dynamic>>? shares,
}) => {
  ..._v3(),
  'counterparties': [
    {'id': 'c1', 'name': 'خریدار', 'status': 'active'},
  ],
  'financialEntries': entries ?? [_entry('e1')],
  'settlements': documents ?? [_document('s1')],
  'settlementAllocations': shares ?? [_share('a1', 's1', 'e1', 100)],
};

void _expectRefused(Map<String, dynamic> data, [String? message]) {
  expect(
    () => validateBackupData(data),
    throwsA(
      isA<BackupRestoreException>().having(
        (e) => e.message,
        'message',
        message ?? isNotEmpty,
      ),
    ),
  );
}

void main() {
  group('upgrade to v4', () {
    test('a v3 document upgrades to v4 with empty ledgers and unreviewed '
        'entries', () {
      final upgraded = upgradeBackupData(_v3(), formatVersion: 3);

      expect(upgraded['counterparties'], isEmpty);
      expect(upgraded['settlements'], isEmpty);
      expect(upgraded['settlementAllocations'], isEmpty);
      final entry = (upgraded['financialEntries'] as List).single as Map;
      expect(entry['counterpartyId'], isNull);
      expect(entry['settlementState'], 'unreviewed');
      expect(entry['amountRial'], 100);
    });

    test('a v3 document does not mutate its input', () {
      final input = _v3();
      upgradeBackupData(input, formatVersion: 3);

      expect(input.containsKey('counterparties'), isFalse);
      expect(
        ((input['financialEntries'] as List).single as Map).containsKey(
          'settlementState',
        ),
        isFalse,
      );
    });

    test('a v3 document that still carries a payments list drops it', () {
      final upgraded = upgradeBackupData({
        ..._v3(),
        'payments': [
          {'id': 'p1', 'whatever': 1},
        ],
      }, formatVersion: 3);

      expect(upgraded.containsKey('payments'), isFalse);
    });

    test('a v4 document is left as it is', () {
      final input = _v4();
      expect(upgradeBackupData(input, formatVersion: 4), equals(input));
    });
  });

  group('validateBackupShape v4', () {
    for (final key in [
      'counterparties',
      'settlements',
      'settlementAllocations',
    ]) {
      test('rejects a missing $key list', () {
        final data = _v4()..remove(key);
        expect(
          () => validateBackupShape(data, formatVersion: 4),
          throwsA(isA<BackupRestoreException>()),
        );
      });

      test('rejects $key that is not a list', () {
        final data = _v4()..[key] = 'nope';
        expect(
          () => validateBackupShape(data, formatVersion: 4),
          throwsA(isA<BackupRestoreException>()),
        );
      });
    }

    test('v3 does not need the ledger lists', () {
      expect(
        () => validateBackupShape(_v3(), formatVersion: 3),
        returnsNormally,
      );
    });
  });

  group('validateBackupData settlements', () {
    test('a consistent ledger is accepted', () {
      expect(() => validateBackupData(_v4()), returnsNormally);
    });

    test('a backup whose entry is an instant at 20:30Z on the 11th and whose '
        'document is on the 11th restores', () {
      expect(
        () => validateBackupData(
          _v4(
            entries: [_entry('e1', date: '2026-01-11T20:30:00.000Z')],
            documents: [_document('s1', day: '2026-01-11T00:00:00.000Z')],
          ),
        ),
        returnsNormally,
      );
    });

    test('allocations that do not add up to their document are refused', () {
      _expectRefused(
        _v4(shares: [_share('a1', 's1', 'e1', 60)]),
        'Backup settlement shares do not add up to the document',
      );
    });

    test('a duplicate (document, deal) pair is refused', () {
      _expectRefused(
        _v4(
          shares: [_share('a1', 's1', 'e1', 50), _share('a2', 's1', 'e1', 50)],
        ),
        'Backup settlement pays the same deal twice',
      );
    });

    test('an allocation to an unknown entry is refused', () {
      _expectRefused(_v4(shares: [_share('a1', 's1', 'ghost', 100)]));
    });

    test('an allocation to an unreviewed entry is refused', () {
      _expectRefused(
        _v4(entries: [_entry('e1', state: 'unreviewed', counterparty: null)]),
      );
    });

    test('an allocation whose document is missing is refused', () {
      _expectRefused(
        _v4(
          documents: [],
          shares: [_share('a1', 'ghost', 'e1', 100)],
          entries: [_entry('e1')],
        ),
        'Backup allocation refers to an unknown settlement',
      );
    });

    test('an origin document with two allocations is refused', () {
      _expectRefused(
        _v4(
          entries: [_entry('e1'), _entry('e2')],
          documents: [_document('s1', origin: 'e1')],
          shares: [_share('a1', 's1', 'e1', 60), _share('a2', 's1', 'e2', 40)],
        ),
        'Backup origin settlement is malformed',
      );
    });

    test('an origin document whose allocation is on another entry is '
        'refused', () {
      _expectRefused(
        _v4(
          entries: [_entry('e1'), _entry('e2')],
          documents: [_document('s1', origin: 'e1')],
          shares: [_share('a1', 's1', 'e2', 100)],
        ),
        'Backup origin settlement is malformed',
      );
    });

    test('a document that disagrees with its entry on direction is '
        'refused', () {
      _expectRefused(
        _v4(documents: [_document('s1', direction: 'payment')]),
        'Backup settlement direction does not match its deal',
      );
    });

    test('a document that disagrees with its entry on counterparty is '
        'refused', () {
      _expectRefused(
        _v4(documents: [_document('s1', counterparty: null)]),
        'Backup settlement counterparty does not match its deal',
      );
    });

    test('a tracked deal with a balance and no counterparty is refused', () {
      _expectRefused(
        _v4(
          entries: [_entry('e1', counterparty: null)],
          documents: [],
          shares: [],
        ),
        'Backup deal has a balance but no counterparty',
      );
    });

    test('an unknown method value is refused', () {
      _expectRefused(
        _v4(documents: [_document('s1', method: 'barter')]),
        'Backup settlement data has an unknown value',
      );
    });

    test('an unknown settlement state is refused', () {
      _expectRefused(
        _v4(entries: [_entry('e1', state: 'weird')]),
        'Backup settlement data has an unknown value',
      );
    });

    test('a deal settled for more than its amount is refused', () {
      _expectRefused(
        _v4(
          documents: [_document('s1', amount: 150)],
          shares: [_share('a1', 's1', 'e1', 150)],
        ),
        'Backup deal is settled for more than its amount',
      );
    });

    test('a document dated before its deal is refused', () {
      _expectRefused(
        _v4(documents: [_document('s1', day: '2026-01-09T00:00:00.000Z')]),
        'Backup settlement is dated before its deal',
      );
    });

    test('an entry or document naming an unknown counterparty is refused', () {
      _expectRefused(
        _v4(entries: [_entry('e1', counterparty: 'ghost')]),
        'Backup refers to an unknown counterparty',
      );
      _expectRefused(
        _v4(documents: [_document('s1', counterparty: 'ghost')]),
        'Backup refers to an unknown counterparty',
      );
    });

    test('an origin entry id that names no entry is refused', () {
      _expectRefused(
        _v4(documents: [_document('s1', origin: 'ghost')]),
        'Backup settlement refers to an unknown origin entry',
      );
    });

    test('an unparsable settledOn is a BackupRestoreException, not a '
        'FormatException', () {
      _expectRefused(
        _v4(documents: [_document('s1', day: 'not-a-date')]),
        'Backup settlement data is invalid',
      );
    });

    test('an unparsable entryDate and a missing id are refused as well', () {
      _expectRefused(
        _v4(entries: [_entry('e1', date: 'garbage')]),
        'Backup settlement data is invalid',
      );
      final noId = _document('s1')..remove('id');
      _expectRefused(
        _v4(documents: [noId]),
        'Backup settlement data is invalid',
      );
    });

    test('an amount that is not an integer is refused', () {
      final doc = _document('s1')..['amountRial'] = '100';
      _expectRefused(
        _v4(documents: [doc]),
        'Backup settlement data is invalid',
      );
    });
  });

  group('restoring through BackupService', () {
    Future<Uint8List> encrypt(Map<String, Object?> document) async {
      final plaintext = Uint8List.fromList(utf8.encode(jsonEncode(document)));
      final envelope = await BackupCrypto().encrypt(
        plaintext,
        password: 'secret123',
      );
      return Uint8List.fromList(utf8.encode(envelope.serialized));
    }

    BackupService serviceWith(void Function(Map<String, dynamic>) onReplace) =>
        BackupService(
          crypto: BackupCrypto(),
          exportData: () async => <String, Object?>{},
          replaceData: (data) async => onReplace(data),
          verifyPin: (_) async => true,
          now: () => DateTime.utc(2026, 1, 2),
        );

    Map<String, Object?> document(int version, Map<String, Object?> data) => {
      'formatVersion': version,
      'exportedAt': '2026-01-02T00:00:00.000Z',
      'data': data,
    };

    test('v1, v2 and v3 documents all restore with empty ledgers', () async {
      final documents = <int, Map<String, Object?>>{
        1: {
          'appProfiles': <Object?>[],
          'flocks': [
            {'id': 'flock-1', 'status': 'completed'},
          ],
          'financialEntries': <Object?>[],
        },
        2: {
          'appProfiles': <Object?>[],
          'farms': [
            {'id': 'farm-1'},
          ],
          'flocks': [
            {'id': 'flock-1', 'farmId': 'farm-1', 'status': 'completed'},
          ],
          'financialEntries': <Object?>[],
        },
        3: _v3(),
      };
      for (final version in documents.keys) {
        Map<String, dynamic>? restored;
        final bytes = await encrypt(document(version, documents[version]!));
        await serviceWith((data) => restored = data)
            .restoreBackup(bytes, password: 'secret123', currentPin: '1');
        expect(restored!['counterparties'], isEmpty, reason: 'v$version');
        expect(restored!['settlements'], isEmpty, reason: 'v$version');
        expect(restored!['settlementAllocations'], isEmpty);
      }
    });

    test('a v3 document with a payments list restores without it', () async {
      Map<String, dynamic>? restored;
      final bytes = await encrypt(
        document(3, {
          ..._v3(),
          'payments': [
            {'id': 'p1'},
          ],
        }),
      );
      await serviceWith((data) => restored = data)
          .restoreBackup(bytes, password: 'secret123', currentPin: '1');

      expect(restored!.containsKey('payments'), isFalse);
    });

    test('a corrupt v4 ledger is refused by inspect and restore before '
        'replaceData', () async {
      var replaced = false;
      final bytes = await encrypt(
        document(4, _v4(documents: [_document('s1', day: 'not-a-date')])),
      );
      final service = serviceWith((_) => replaced = true);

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
  });
}
