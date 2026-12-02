import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/backup/database_backup_data.dart';
import 'package:poultryfarm/core/database/app_database.dart';

import '../../support/database.dart';

void main() {
  group('replaceDatabaseData rollback safety', () {
    test(
      'a throw part-way through restore leaves original data untouched',
      () async {
        final database = AppDatabase(NativeDatabase.memory());
        addTearDown(database.close);
        await _seedFullDatabase(database);

        final originalExport = await exportDatabaseData(database);

        // Corrupt one row in `payments` (a table late in the insert order,
        // after several other tables have already been deleted and
        // reinserted within the same transaction attempt) so the cast
        // throws part-way through the restore.
        final corrupted = _deepCopy(originalExport);
        final corruptedPayments = (corrupted['payments'] as List)
            .cast<Map<String, dynamic>>();
        corruptedPayments[0] = {
          ...corruptedPayments[0],
          'amountRial': 'not-an-int',
        };
        corrupted['payments'] = corruptedPayments;

        await expectLater(
          replaceDatabaseData(database, corrupted),
          throwsA(anything),
        );

        final afterFailure = await exportDatabaseData(database);
        expect(afterFailure, equals(originalExport));
      },
    );
  });

  group('exportDatabaseData / replaceDatabaseData round trip', () {
    test('preserves every row across all 9 tables', () async {
      final source = AppDatabase(NativeDatabase.memory());
      addTearDown(source.close);
      await _seedFullDatabase(source);

      final exported = await exportDatabaseData(source);
      for (final table in _allTableKeys) {
        expect(
          (exported[table] as List).length,
          1,
          reason: '$table should contain exactly the one seeded row',
        );
      }

      final destination = AppDatabase(NativeDatabase.memory());
      addTearDown(destination.close);
      await replaceDatabaseData(destination, exported);

      final reExported = await exportDatabaseData(destination);
      expect(reExported, equals(exported));
    });

    test('dates survive the round trip as UTC', () async {
      final source = AppDatabase(NativeDatabase.memory());
      addTearDown(source.close);
      await _seedFullDatabase(source);

      // exportDatabaseData must hand back a UTC ISO-8601 string regardless
      // of Drift's local-flagged read-back quirk.
      final exported = await exportDatabaseData(source);
      final exportedArrivalDate =
          (exported['flocks'] as List)
                  .cast<Map<String, dynamic>>()
                  .single['arrivalDate']
              as String;
      final parsedBack = DateTime.parse(exportedArrivalDate);
      expect(parsedBack.isUtc, isTrue);
      expect(parsedBack, DateTime.utc(2026, 1, 1, 10, 30));

      // replaceDatabaseData must, in turn, restore that instant so the row
      // read back out of the destination database is the same UTC instant
      // (accounting for Drift's local-flagged read-back quirk by calling
      // `.toUtc()` on the raw row, the same way `FlockRepository.closeoutFor`
      // already does).
      final destination = AppDatabase(NativeDatabase.memory());
      addTearDown(destination.close);
      await replaceDatabaseData(destination, exported);
      final restoredFlock =
          (await destination.select(destination.flocks).get()).single;
      expect(restoredFlock.arrivalDate.toUtc().isUtc, isTrue);
      expect(
        restoredFlock.arrivalDate.toUtc(),
        DateTime.utc(2026, 1, 1, 10, 30),
      );
    });

    test(
      'unknown top-level keys in data are ignored without throwing',
      () async {
        final database = AppDatabase(NativeDatabase.memory());
        addTearDown(database.close);
        await _seedFullDatabase(database);
        final exported = await exportDatabaseData(database);

        final withUnknownKey = <String, dynamic>{
          ...exported,
          'someFutureTable': [
            {'id': 'x', 'weirdColumn': 42},
          ],
        };

        await expectLater(
          replaceDatabaseData(database, withUnknownKey),
          completes,
        );

        final flocks = await database.select(database.flocks).get();
        expect(flocks, hasLength(1));
      },
    );
  });

  group('sales round trip', () {
    Future<void> seedSale(AppDatabase database) async {
      await _seedFullDatabase(database);
      await database
          .into(database.financialEntries)
          .insert(
            FinancialEntriesCompanion.insert(
              id: 'income-1',
              flockId: 'flock-1',
              category: 'فروش مرغ',
              amountRial: 9000000,
              direction: 'income',
              entryDate: DateTime.utc(2026, 1, 20),
              paymentMethod: 'cash',
              createdAt: DateTime.utc(2026, 1, 20),
            ),
          );
      await database
          .into(database.flockSales)
          .insert(
            FlockSalesCompanion.insert(
              id: 'sale-1',
              flockId: 'flock-1',
              saleDate: DateTime.utc(2026, 1, 20),
              birds: 60,
              totalWeightKg: const Value(120.5),
              totalAmountRial: 9000000,
              financialEntryId: 'income-1',
              entryAdopted: const Value(true),
              note: const Value('بار اول'),
              createdAt: DateTime.utc(2026, 1, 20, 8),
              updatedAt: DateTime.utc(2026, 1, 20, 9),
            ),
          );
    }

    test('export then replace round-trips sales with their income entries '
        'and adopted flag', () async {
      final source = AppDatabase(NativeDatabase.memory());
      addTearDown(source.close);
      await seedSale(source);

      final exported = await exportDatabaseData(source);
      final sales = (exported['flockSales'] as List)
          .cast<Map<String, Object?>>();
      expect(sales, hasLength(1));
      expect(sales.single['saleDate'], '2026-01-20T00:00:00.000Z');
      expect(sales.single['entryAdopted'], isTrue);
      expect(sales.single['financialEntryId'], 'income-1');

      final destination = AppDatabase(NativeDatabase.memory());
      addTearDown(destination.close);
      await replaceDatabaseData(destination, exported);

      expect(await exportDatabaseData(destination), equals(exported));
      final restored = await destination.select(destination.flockSales).get();
      expect(restored.single.entryAdopted, isTrue);
      expect(restored.single.totalWeightKg, 120.5);
      expect(restored.single.saleDate.toUtc(), DateTime.utc(2026, 1, 20));
      final entries = await destination
          .select(destination.financialEntries)
          .get();
      expect(entries.map((entry) => entry.id), contains('income-1'));
    });

    test('a failing restore leaves existing sales intact', () async {
      final database = AppDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      await seedSale(database);
      final before = await exportDatabaseData(database);

      final corrupted = _deepCopy(before);
      final rows = (corrupted['flockSales'] as List)
          .cast<Map<String, dynamic>>();
      rows[0] = {...rows[0], 'birds': 'not-an-int'};
      corrupted['flockSales'] = rows;

      await expectLater(
        replaceDatabaseData(database, corrupted),
        throwsA(anything),
      );

      expect(await exportDatabaseData(database), equals(before));
      expect(await database.select(database.flockSales).get(), hasLength(1));
    });

    test('a document with an empty sales list clears the sales table', () async {
      final database = AppDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      await seedSale(database);
      final exported = _deepCopy(await exportDatabaseData(database));
      exported['flockSales'] = <Object?>[];

      await replaceDatabaseData(database, exported);

      expect(await database.select(database.flockSales).get(), isEmpty);
    });
  });

  group('multi-farm round trip', () {
    test('preserves two farms, their flocks and lastSelectedFarmId', () async {
      final source = AppDatabase(NativeDatabase.memory());
      addTearDown(source.close);
      await _seedFullDatabase(source);
      await seedActiveFlock(
        source,
        id: 'flock-b',
        farmId: 'farm-2',
        name: 'گله دوم',
      );
      await (source.update(
        source.appProfiles,
      )).write(const AppProfilesCompanion(lastSelectedFarmId: Value('farm-2')));

      final exported = await exportDatabaseData(source);
      final destination = AppDatabase(NativeDatabase.memory());
      addTearDown(destination.close);
      await replaceDatabaseData(destination, exported);

      expect(await exportDatabaseData(destination), equals(exported));
      final farms = await destination.select(destination.farms).get();
      expect(farms.map((f) => f.id), unorderedEquals(['farm-1', 'farm-2']));
      final flocks = await destination.select(destination.flocks).get();
      expect(
        {for (final f in flocks) f.id: f.farmId},
        {'flock-1': 'farm-1', 'flock-b': 'farm-2'},
      );
      final profile =
          (await destination.select(destination.appProfiles).get()).single;
      expect(profile.lastSelectedFarmId, 'farm-2');
    });

    test('restore failure leaves current data untouched', () async {
      final database = AppDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      await _seedFullDatabase(database);
      final before = await exportDatabaseData(database);

      final duplicate = _deepCopy(before);
      final flocks = (duplicate['flocks'] as List).cast<Map<String, dynamic>>();
      duplicate['flocks'] = [
        ...flocks,
        Map<String, dynamic>.from(flocks.first),
      ];

      await expectLater(
        replaceDatabaseData(database, duplicate),
        throwsA(anything),
      );

      expect(await exportDatabaseData(database), equals(before));
      final farms = await database.select(database.farms).get();
      expect(farms.map((f) => f.id), ['farm-1']);
    });
  });
}

const _allTableKeys = [
  'appProfiles',
  'flocks',
  'dailyFlockLogs',
  'flockCloseouts',
  'financialEntries',
  'payments',
  'scheduleItems',
  'notificationRecords',
  'backupRecords',
];

/// Seeds one interrelated row into every one of the 9 farm-data tables.
Future<void> _seedFullDatabase(AppDatabase database) async {
  final arrival = DateTime.utc(2026, 1, 1, 10, 30);

  await database
      .into(database.appProfiles)
      .insert(
        AppProfile(
          id: 'profile-1',
          displayName: 'مزرعه نمونه',
          currencyUnit: 'rial',
          feedUnit: 'kilogram',
          waterUnit: 'liter',
          locale: 'fa',
          biometricEnabled: false,
          createdAt: arrival,
          updatedAt: arrival,
          schemaVersion: 1,
        ),
      );

  await seedFarm(database);
  await database
      .into(database.flocks)
      .insert(
        FlocksCompanion.insert(
          farmId: 'farm-1',
          id: 'flock-1',
          name: 'گله زمستانی',
          initialBirds: 100,
          arrivalDate: arrival,
          status: 'active',
          createdAt: arrival,
          updatedAt: arrival,
        ),
      );

  await database
      .into(database.dailyFlockLogs)
      .insert(
        DailyFlockLogsCompanion.insert(
          id: 'log-1',
          flockId: 'flock-1',
          logDate: DateTime.utc(2026, 1, 2),
          mortalityCount: 3,
          feedKg: 12.5,
          waterLiters: 25,
          temperatureCelsius: const Value(24),
          liveWeightGainKg: const Value(5),
          lastEditedAt: DateTime.utc(2026, 1, 2, 8),
        ),
      );

  await database
      .into(database.flockCloseouts)
      .insert(
        FlockCloseoutsCompanion.insert(
          id: 'closeout-1',
          flockId: 'flock-1',
          closedAt: DateTime.utc(2026, 2, 1),
          soldBirds: 95,
          soldKg: const Value(190.5),
          incomeRial: const Value(50000000),
        ),
      );

  await database
      .into(database.financialEntries)
      .insert(
        FinancialEntriesCompanion.insert(
          id: 'entry-1',
          flockId: 'flock-1',
          category: 'دان',
          amountRial: 125000,
          direction: 'expense',
          entryDate: DateTime.utc(2026, 1, 2),
          paymentMethod: 'cash',
          dueDate: Value(DateTime.utc(2026, 1, 10)),
          note: const Value('یادداشت آزمایشی'),
          createdAt: DateTime.utc(2026, 1, 2),
        ),
      );

  await database
      .into(database.payments)
      .insert(
        PaymentsCompanion.insert(
          id: 'payment-1',
          financialEntryId: 'entry-1',
          amountRial: 125000,
          paidAt: Value(DateTime.utc(2026, 1, 3)),
          status: 'paid',
        ),
      );

  await database
      .into(database.scheduleItems)
      .insert(
        ScheduleItemsCompanion.insert(
          id: 'schedule-1',
          flockId: 'flock-1',
          kind: 'payment',
          title: 'سررسید چک دان',
          scheduledAt: DateTime.utc(2026, 1, 3),
          status: 'completed',
          completedAt: Value(DateTime.utc(2026, 1, 3, 9)),
          createdAt: DateTime.utc(2026, 1, 1),
          updatedAt: DateTime.utc(2026, 1, 3, 9),
        ),
      );

  await database
      .into(database.notificationRecords)
      .insert(
        NotificationRecordsCompanion.insert(
          id: 'notification-1',
          scheduleItemId: 'schedule-1',
          platformNotificationId: 42,
          operation: 'scheduled',
          createdAt: DateTime.utc(2026, 1, 1),
        ),
      );

  await database
      .into(database.backupRecords)
      .insert(
        BackupRecordsCompanion.insert(
          id: 'backup-1',
          exportedAt: DateTime.utc(2026, 1, 4),
          formatVersion: 1,
          fileName: 'poultryfarm-backup-2026-01-04.pfbak',
        ),
      );
}

Map<String, dynamic> _deepCopy(Map<String, Object?> source) {
  return source.map((key, value) {
    if (value is List) {
      return MapEntry(
        key,
        value
            .map((row) => row is Map ? Map<String, dynamic>.from(row) : row)
            .toList(),
      );
    }
    return MapEntry(key, value);
  });
}
