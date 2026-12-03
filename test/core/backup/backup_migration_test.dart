import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/backup/backup_migration.dart';
import 'package:poultryfarm/core/backup/backup_service.dart';
import 'package:poultryfarm/core/messages.dart';

Map<String, dynamic> _v1({
  List<Map<String, dynamic>>? flocks,
  List<Map<String, dynamic>>? profiles,
}) => {
  'appProfiles':
      profiles ??
      [
        {
          'id': 'profile-1',
          'displayName': '  مزرعه قدیمی  ',
          'createdAt': '2026-01-01T00:00:00.000Z',
        },
      ],
  'flocks':
      flocks ??
      [
        {'id': 'flock-1', 'status': 'completed'},
        {'id': 'flock-2', 'status': 'active'},
      ],
};

Map<String, dynamic> _v2({
  List<Map<String, dynamic>>? farms,
  List<Map<String, dynamic>>? flocks,
  String? lastSelected = 'farm-1',
}) => {
  'appProfiles': [
    {'id': 'profile-1', 'displayName': 'x', 'lastSelectedFarmId': lastSelected},
  ],
  'farms':
      farms ??
      [
        {'id': 'farm-1', 'name': 'الف'},
        {'id': 'farm-2', 'name': 'ب'},
      ],
  'flocks':
      flocks ??
      [
        {'id': 'flock-1', 'farmId': 'farm-1', 'status': 'active'},
        {'id': 'flock-2', 'farmId': 'farm-2', 'status': 'active'},
      ],
};

void main() {
  group('upgradeBackupData', () {
    test('v1 gains exactly one farm named after the profile', () {
      final upgraded = upgradeBackupData(
        _v1(),
        formatVersion: 1,
        newId: () => 'new-farm',
      );

      final farms = upgraded['farms'] as List;
      expect(farms, hasLength(1));
      final farm = farms.single as Map;
      expect(farm['id'], 'new-farm');
      expect(farm['name'], 'مزرعه قدیمی');
      expect(farm['kind'], 'unspecified');
      expect(farm['status'], 'active');
      expect(DateTime.parse(farm['createdAt'] as String).isUtc, isTrue);
      expect(DateTime.parse(farm['updatedAt'] as String).isUtc, isTrue);
    });

    test('v1 links every flock to the new farm and selects it', () {
      final upgraded = upgradeBackupData(
        _v1(),
        formatVersion: 1,
        newId: () => 'new-farm',
      );

      for (final flock in upgraded['flocks'] as List) {
        expect((flock as Map)['farmId'], 'new-farm');
      }
      final profile = (upgraded['appProfiles'] as List).single as Map;
      expect(profile['lastSelectedFarmId'], 'new-farm');
    });

    test('v1 without a profile name falls back to the default farm name', () {
      final upgraded = upgradeBackupData(
        _v1(profiles: []),
        formatVersion: 1,
        newId: () => 'new-farm',
      );

      expect(
        ((upgraded['farms'] as List).single as Map)['name'],
        CoreMessages.defaultFarmName,
      );
    });

    test('v1 with a blank profile name falls back to the default name', () {
      final upgraded = upgradeBackupData(
        _v1(
          profiles: [
            {'id': 'p', 'displayName': '   '},
          ],
        ),
        formatVersion: 1,
        newId: () => 'new-farm',
      );

      expect(
        ((upgraded['farms'] as List).single as Map)['name'],
        CoreMessages.defaultFarmName,
      );
    });

    test('v1 does not mutate its input', () {
      final input = _v1();
      upgradeBackupData(input, formatVersion: 1, newId: () => 'new-farm');

      expect(input.containsKey('farms'), isFalse);
      expect((input['flocks'] as List).first, isNot(contains('farmId')));
    });

    test('a v2 document gains an empty flockSales list and the empty v4 '
        'ledgers, nothing else', () {
      final input = _v2();
      final upgraded = upgradeBackupData(input, formatVersion: 2);

      expect(upgraded['flockSales'], isEmpty);
      expect(
        {...upgraded}
          ..remove('flockSales')
          ..remove('counterparties')
          ..remove('settlements')
          ..remove('settlementAllocations'),
        equals(input),
      );
    });

    test('a v2 document does not mutate its input', () {
      final input = _v2();
      upgradeBackupData(input, formatVersion: 2);

      expect(input.containsKey('flockSales'), isFalse);
    });

    test('a v1 document upgrades through v2 to v3', () {
      final upgraded = upgradeBackupData(
        _v1(),
        formatVersion: 1,
        newId: () => 'new-farm',
      );

      expect(upgraded['farms'], hasLength(1));
      expect(upgraded['flockSales'], isEmpty);
    });

    test('a v4 document is left as it is', () {
      final input = {
        ..._v2(),
        'flockSales': [
          {'id': 'sale-1'},
        ],
        'counterparties': <Object?>[],
        'settlements': <Object?>[],
        'settlementAllocations': <Object?>[],
      };
      final upgraded = upgradeBackupData(input, formatVersion: 4);

      expect(upgraded, equals(input));
    });

    test('v2 with a dangling lastSelectedFarmId nulls it', () {
      final upgraded = upgradeBackupData(
        _v2(lastSelected: 'gone'),
        formatVersion: 2,
      );

      final profile = (upgraded['appProfiles'] as List).single as Map;
      expect(profile['lastSelectedFarmId'], isNull);
    });

    test('v2 keeps a valid lastSelectedFarmId', () {
      final upgraded = upgradeBackupData(
        _v2(lastSelected: 'farm-2'),
        formatVersion: 2,
      );

      final profile = (upgraded['appProfiles'] as List).single as Map;
      expect(profile['lastSelectedFarmId'], 'farm-2');
    });
  });

  group('validateBackupShape', () {
    test('rejects flocks that are not a list', () {
      final data = _v1()..['flocks'] = 'nope';

      expect(
        () => validateBackupShape(data, formatVersion: 1),
        throwsA(isA<BackupRestoreException>()),
      );
    });

    test('rejects appProfiles that are not a list', () {
      final data = _v1()..['appProfiles'] = 3;

      expect(
        () => validateBackupShape(data, formatVersion: 1),
        throwsA(isA<BackupRestoreException>()),
      );
    });

    test('rejects a flock entry that is not an object', () {
      final data = _v1()..['flocks'] = ['x'];

      expect(
        () => validateBackupShape(data, formatVersion: 1),
        throwsA(isA<BackupRestoreException>()),
      );
    });

    test('v2 rejects a missing farms list', () {
      final data = _v2()..remove('farms');

      expect(
        () => validateBackupShape(data, formatVersion: 2),
        throwsA(isA<BackupRestoreException>()),
      );
    });

    test('v2 rejects farms that are not a list', () {
      final data = _v2()..['farms'] = {'a': 1};

      expect(
        () => validateBackupShape(data, formatVersion: 2),
        throwsA(isA<BackupRestoreException>()),
      );
    });

    test('v3 rejects a missing flockSales list', () {
      final data = {..._v2()};

      expect(
        () => validateBackupShape(data, formatVersion: 3),
        throwsA(isA<BackupRestoreException>()),
      );
    });

    test('v3 rejects flockSales that are not a list', () {
      final data = {..._v2(), 'flockSales': 'nope'};

      expect(
        () => validateBackupShape(data, formatVersion: 3),
        throwsA(isA<BackupRestoreException>()),
      );
    });

    test('v2 does not need a flockSales list', () {
      expect(
        () => validateBackupShape(_v2(), formatVersion: 2),
        returnsNormally,
      );
    });

    test('v1 does not need a farms list', () {
      expect(
        () => validateBackupShape(_v1(), formatVersion: 1),
        returnsNormally,
      );
    });
  });

  group('validateBackupData sales', () {
    Map<String, dynamic> doc({
      List<Map<String, dynamic>>? sales,
      List<Map<String, dynamic>>? entries,
    }) => {
      ..._v2(),
      'financialEntries': [
        for (final entry
            in entries ??
                [
                  {
                    'id': 'entry-1',
                    'flockId': 'flock-1',
                    'direction': 'income',
                    'amountRial': 9000000,
                  },
                ])
          {
            'entryDate': '2026-01-10T00:00:00.000Z',
            'counterpartyId': null,
            'settlementState': 'unreviewed',
            ...entry,
          },
      ],
      'flockSales':
          sales ??
          [
            {
              'id': 'sale-1',
              'flockId': 'flock-1',
              'financialEntryId': 'entry-1',
              'totalAmountRial': 9000000,
            },
          ],
    };

    void expectRejected(Map<String, dynamic> data, String message) {
      expect(
        () => validateBackupData(data),
        throwsA(
          isA<BackupRestoreException>().having(
            (e) => e.message,
            'message',
            message,
          ),
        ),
      );
    }

    test('a consistent sale is accepted', () {
      expect(() => validateBackupData(doc()), returnsNormally);
    });

    test('a sale pointing to a missing flock is rejected', () {
      expectRejected(
        doc(
          sales: [
            {
              'id': 'sale-1',
              'flockId': 'ghost',
              'financialEntryId': 'entry-1',
              'totalAmountRial': 9000000,
            },
          ],
        ),
        'Backup sale refers to an unknown flock',
      );
    });

    test('a sale pointing to a missing entry is rejected', () {
      expectRejected(
        doc(
          sales: [
            {
              'id': 'sale-1',
              'flockId': 'flock-1',
              'financialEntryId': 'ghost',
              'totalAmountRial': 9000000,
            },
          ],
        ),
        'Backup sale refers to an unknown entry',
      );
    });

    test('a sale whose entry is an expense is rejected', () {
      expectRejected(
        doc(
          entries: [
            {
              'id': 'entry-1',
              'flockId': 'flock-1',
              'direction': 'expense',
              'amountRial': 9000000,
            },
          ],
        ),
        'Backup sale does not match its income entry',
      );
    });

    test('a sale whose entry belongs to another flock is rejected', () {
      expectRejected(
        doc(
          entries: [
            {
              'id': 'entry-1',
              'flockId': 'flock-2',
              'direction': 'income',
              'amountRial': 9000000,
            },
          ],
        ),
        'Backup sale does not match its income entry',
      );
    });

    test('a sale whose entry has a different amount is rejected', () {
      expectRejected(
        doc(
          entries: [
            {
              'id': 'entry-1',
              'flockId': 'flock-1',
              'direction': 'income',
              'amountRial': 8000000,
            },
          ],
        ),
        'Backup sale does not match its income entry',
      );
    });

    test('two sales sharing one entry are rejected', () {
      expectRejected(
        doc(
          sales: [
            {
              'id': 'sale-1',
              'flockId': 'flock-1',
              'financialEntryId': 'entry-1',
              'totalAmountRial': 9000000,
            },
            {
              'id': 'sale-2',
              'flockId': 'flock-1',
              'financialEntryId': 'entry-1',
              'totalAmountRial': 9000000,
            },
          ],
        ),
        'Backup entry is linked by two sales',
      );
    });

    test('a document without a flockSales key is accepted', () {
      expect(() => validateBackupData(_v2()), returnsNormally);
    });
  });

  group('validateBackupData', () {
    test('accepts two active flocks in different farms', () {
      expect(() => validateBackupData(_v2()), returnsNormally);
    });

    test('rejects two active flocks in the same farm', () {
      final data = _v2(
        flocks: [
          {'id': 'flock-1', 'farmId': 'farm-1', 'status': 'active'},
          {'id': 'flock-2', 'farmId': 'farm-1', 'status': 'active'},
        ],
      );

      expect(
        () => validateBackupData(data),
        throwsA(
          isA<BackupRestoreException>().having(
            (e) => e.message,
            'message',
            'Backup contains more than one active flock',
          ),
        ),
      );
    });

    test('rejects a flock whose farmId is not in farms', () {
      final data = _v2(
        flocks: [
          {'id': 'flock-1', 'farmId': 'ghost', 'status': 'completed'},
        ],
      );

      expect(
        () => validateBackupData(data),
        throwsA(isA<BackupRestoreException>()),
      );
    });

    test('rejects a flock without a farmId', () {
      final data = _v2(
        flocks: [
          {'id': 'flock-1', 'status': 'completed'},
        ],
      );

      expect(
        () => validateBackupData(data),
        throwsA(isA<BackupRestoreException>()),
      );
    });

    // Review focus 4: a v1 document with two active flocks is still refused
    // after the upgrade puts them all in the one default farm.
    test('a v1 document with two active flocks is rejected after upgrade', () {
      final upgraded = upgradeBackupData(
        _v1(
          flocks: [
            {'id': 'a', 'status': 'active'},
            {'id': 'b', 'status': 'active'},
          ],
        ),
        formatVersion: 1,
        newId: () => 'new-farm',
      );

      expect(
        () => validateBackupData(upgraded),
        throwsA(
          isA<BackupRestoreException>().having(
            (e) => e.message,
            'message',
            'Backup contains more than one active flock',
          ),
        ),
      );
    });
  });
}
