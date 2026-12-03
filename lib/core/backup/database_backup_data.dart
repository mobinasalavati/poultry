import 'package:drift/drift.dart' show Value;

import '../database/app_database.dart';

/// Serialises every farm-data table into the backup document's `data` map.
/// Keys are table names; values are lists of row maps with primitive values.
///
/// `DateTime` values are stored as ISO-8601 UTC strings so the format stays
/// portable to a future non-Dart (e.g. iPhone) client. No secrets (database
/// key, PIN hash, backup password) are ever read from a table here — none of
/// `lib/core/database/tables.dart`'s columns hold one.
///
/// `replaceDatabaseData` below is the single most dangerous function in this
/// codebase: it unconditionally deletes and replaces every farm-data table
/// inside one transaction. See `_rowsFor`'s doc comment for a known,
/// currently-safe-but-fragile leniency in how it reads restore input.
Future<Map<String, Object?>> exportDatabaseData(AppDatabase database) async {
  final appProfiles = await database.select(database.appProfiles).get();
  final farms = await database.select(database.farms).get();
  final flocks = await database.select(database.flocks).get();
  final dailyFlockLogs = await database.select(database.dailyFlockLogs).get();
  final flockCloseouts =
      await database.select(database.flockCloseouts).get();
  final financialEntries =
      await database.select(database.financialEntries).get();
  final flockSales = await database.select(database.flockSales).get();
  final scheduleItems = await database.select(database.scheduleItems).get();
  final notificationRecords =
      await database.select(database.notificationRecords).get();
  final backupRecords = await database.select(database.backupRecords).get();
  final counterparties = await database.select(database.counterparties).get();
  final settlements = await database.select(database.settlements).get();
  final settlementAllocations =
      await database.select(database.settlementAllocations).get();

  return <String, Object?>{
    'appProfiles': appProfiles
        .map((row) => <String, Object?>{
              'id': row.id,
              'displayName': row.displayName,
              'currencyUnit': row.currencyUnit,
              'feedUnit': row.feedUnit,
              'waterUnit': row.waterUnit,
              'locale': row.locale,
              'biometricEnabled': row.biometricEnabled,
              'createdAt': _isoUtc(row.createdAt),
              'updatedAt': _isoUtc(row.updatedAt),
              'schemaVersion': row.schemaVersion,
              'lastSelectedFarmId': row.lastSelectedFarmId,
            })
        .toList(),
    'farms': farms
        .map((row) => <String, Object?>{
              'id': row.id,
              'name': row.name,
              'kind': row.kind,
              'status': row.status,
              'createdAt': _isoUtc(row.createdAt),
              'updatedAt': _isoUtc(row.updatedAt),
            })
        .toList(),
    'flocks': flocks
        .map((row) => <String, Object?>{
              'id': row.id,
              'farmId': row.farmId,
              'name': row.name,
              'initialBirds': row.initialBirds,
              'arrivalDate': _isoUtc(row.arrivalDate),
              'status': row.status,
              'createdAt': _isoUtc(row.createdAt),
              'updatedAt': _isoUtc(row.updatedAt),
            })
        .toList(),
    'dailyFlockLogs': dailyFlockLogs
        .map((row) => <String, Object?>{
              'id': row.id,
              'flockId': row.flockId,
              'logDate': _isoUtc(row.logDate),
              'mortalityCount': row.mortalityCount,
              'feedKg': row.feedKg,
              'waterLiters': row.waterLiters,
              'temperatureCelsius': row.temperatureCelsius,
              'liveWeightGainKg': row.liveWeightGainKg,
              'lastEditedAt': _isoUtc(row.lastEditedAt),
            })
        .toList(),
    'flockCloseouts': flockCloseouts
        .map((row) => <String, Object?>{
              'id': row.id,
              'flockId': row.flockId,
              'closedAt': _isoUtc(row.closedAt),
              'soldBirds': row.soldBirds,
              'soldKg': row.soldKg,
              'incomeRial': row.incomeRial,
            })
        .toList(),
    'financialEntries': financialEntries
        .map((row) => <String, Object?>{
              'id': row.id,
              'flockId': row.flockId,
              'category': row.category,
              'amountRial': row.amountRial,
              'direction': row.direction,
              'entryDate': _isoUtc(row.entryDate),
              'paymentMethod': row.paymentMethod,
              'dueDate': _isoUtcOrNull(row.dueDate),
              'note': row.note,
              'createdAt': _isoUtc(row.createdAt),
              'counterpartyId': row.counterpartyId,
              'settlementState': row.settlementState,
            })
        .toList(),
    'counterparties': counterparties
        .map((row) => <String, Object?>{
              'id': row.id,
              'name': row.name,
              'phone': row.phone,
              'note': row.note,
              'status': row.status,
              'createdAt': _isoUtc(row.createdAt),
              'updatedAt': _isoUtc(row.updatedAt),
            })
        .toList(),
    'settlements': settlements
        .map((row) => <String, Object?>{
              'id': row.id,
              'direction': row.direction,
              'counterpartyId': row.counterpartyId,
              'settledOn': _isoUtc(row.settledOn),
              'amountRial': row.amountRial,
              'method': row.method,
              'note': row.note,
              'originEntryId': row.originEntryId,
              'createdAt': _isoUtc(row.createdAt),
              'updatedAt': _isoUtc(row.updatedAt),
            })
        .toList(),
    'settlementAllocations': settlementAllocations
        .map((row) => <String, Object?>{
              'id': row.id,
              'settlementId': row.settlementId,
              'financialEntryId': row.financialEntryId,
              'amountRial': row.amountRial,
            })
        .toList(),
    'flockSales': flockSales
        .map((row) => <String, Object?>{
              'id': row.id,
              'flockId': row.flockId,
              'saleDate': _isoUtc(row.saleDate),
              'birds': row.birds,
              'totalWeightKg': row.totalWeightKg,
              'totalAmountRial': row.totalAmountRial,
              'financialEntryId': row.financialEntryId,
              'entryAdopted': row.entryAdopted,
              'note': row.note,
              'createdAt': _isoUtc(row.createdAt),
              'updatedAt': _isoUtc(row.updatedAt),
            })
        .toList(),
    'scheduleItems': scheduleItems
        .map((row) => <String, Object?>{
              'id': row.id,
              'flockId': row.flockId,
              'kind': row.kind,
              'title': row.title,
              'scheduledAt': _isoUtc(row.scheduledAt),
              'status': row.status,
              'completedAt': _isoUtcOrNull(row.completedAt),
              'createdAt': _isoUtc(row.createdAt),
              'updatedAt': _isoUtc(row.updatedAt),
            })
        .toList(),
    'notificationRecords': notificationRecords
        .map((row) => <String, Object?>{
              'id': row.id,
              'scheduleItemId': row.scheduleItemId,
              'platformNotificationId': row.platformNotificationId,
              'operation': row.operation,
              'createdAt': _isoUtc(row.createdAt),
            })
        .toList(),
    'backupRecords': backupRecords
        .map((row) => <String, Object?>{
              'id': row.id,
              'exportedAt': _isoUtc(row.exportedAt),
              'formatVersion': row.formatVersion,
              'fileName': row.fileName,
            })
        .toList(),
  };
}

/// Replaces all farm data with [data], inside a single transaction.
/// On any failure the transaction rolls back and existing data is untouched.
///
/// Deletes children before parents and inserts in the reverse order, so
/// referential integrity holds at every intermediate step. Unknown top-level
/// keys in [data] (e.g. from a future backup format with an extra table) are
/// ignored rather than causing a failure.
Future<void> replaceDatabaseData(
  AppDatabase database,
  Map<String, dynamic> data,
) async {
  await database.transaction(() async {
    // Delete children before parents (foreign-key-safe order).
    await database.delete(database.notificationRecords).go();
    await database.delete(database.settlementAllocations).go();
    await database.delete(database.settlements).go();
    await database.delete(database.flockSales).go();
    await database.delete(database.dailyFlockLogs).go();
    await database.delete(database.flockCloseouts).go();
    await database.delete(database.financialEntries).go();
    await database.delete(database.scheduleItems).go();
    await database.delete(database.flocks).go();
    await database.delete(database.counterparties).go();
    await database.delete(database.farms).go();
    await database.delete(database.appProfiles).go();
    await database.delete(database.backupRecords).go();

    // Insert in the reverse order: parents before children.
    for (final row in _rowsFor(data, 'backupRecords')) {
      await database.into(database.backupRecords).insert(
            BackupRecordsCompanion.insert(
              id: row['id'] as String,
              exportedAt: _parseUtc(row['exportedAt'] as String),
              formatVersion: row['formatVersion'] as int,
              fileName: row['fileName'] as String,
            ),
          );
    }
    for (final row in _rowsFor(data, 'appProfiles')) {
      await database.into(database.appProfiles).insert(
            AppProfile(
              id: row['id'] as String,
              displayName: row['displayName'] as String,
              currencyUnit: row['currencyUnit'] as String,
              // Backups made before feed/water units existed carry neither
              // key — default to the original fixed units (kg/L) rather than
              // fail the restore.
              feedUnit: row['feedUnit'] as String? ?? 'kilogram',
              waterUnit: row['waterUnit'] as String? ?? 'liter',
              locale: row['locale'] as String,
              biometricEnabled: row['biometricEnabled'] as bool,
              createdAt: _parseUtc(row['createdAt'] as String),
              updatedAt: _parseUtc(row['updatedAt'] as String),
              schemaVersion: row['schemaVersion'] as int,
              lastSelectedFarmId: row['lastSelectedFarmId'] as String?,
            ),
          );
    }
    for (final row in _rowsFor(data, 'farms')) {
      await database.into(database.farms).insert(
            FarmsCompanion.insert(
              id: row['id'] as String,
              name: row['name'] as String,
              kind: row['kind'] as String,
              status: row['status'] as String,
              createdAt: _parseUtc(row['createdAt'] as String),
              updatedAt: _parseUtc(row['updatedAt'] as String),
            ),
          );
    }
    for (final row in _rowsFor(data, 'flocks')) {
      await database.into(database.flocks).insert(
            FlocksCompanion.insert(
              id: row['id'] as String,
              farmId: row['farmId'] as String,
              name: row['name'] as String,
              initialBirds: row['initialBirds'] as int,
              arrivalDate: _parseUtc(row['arrivalDate'] as String),
              status: row['status'] as String,
              createdAt: _parseUtc(row['createdAt'] as String),
              updatedAt: _parseUtc(row['updatedAt'] as String),
            ),
          );
    }
    for (final row in _rowsFor(data, 'scheduleItems')) {
      await database.into(database.scheduleItems).insert(
            ScheduleItemsCompanion.insert(
              id: row['id'] as String,
              flockId: row['flockId'] as String,
              kind: row['kind'] as String,
              title: row['title'] as String,
              scheduledAt: _parseUtc(row['scheduledAt'] as String),
              status: row['status'] as String,
              completedAt: Value(_parseUtcOrNull(row['completedAt'] as String?)),
              createdAt: _parseUtc(row['createdAt'] as String),
              updatedAt: _parseUtc(row['updatedAt'] as String),
            ),
          );
    }
    for (final row in _rowsFor(data, 'counterparties')) {
      await database.into(database.counterparties).insert(
            CounterpartiesCompanion.insert(
              id: row['id'] as String,
              name: row['name'] as String,
              phone: Value(row['phone'] as String?),
              note: Value(row['note'] as String?),
              status: row['status'] as String,
              createdAt: _parseUtc(row['createdAt'] as String),
              updatedAt: _parseUtc(row['updatedAt'] as String),
            ),
          );
    }
    for (final row in _rowsFor(data, 'financialEntries')) {
      await database.into(database.financialEntries).insert(
            FinancialEntriesCompanion.insert(
              id: row['id'] as String,
              flockId: row['flockId'] as String,
              category: row['category'] as String,
              amountRial: row['amountRial'] as int,
              direction: row['direction'] as String,
              entryDate: _parseUtc(row['entryDate'] as String),
              paymentMethod: row['paymentMethod'] as String,
              dueDate: Value(_parseUtcOrNull(row['dueDate'] as String?)),
              note: Value(row['note'] as String?),
              createdAt: _parseUtc(row['createdAt'] as String),
              counterpartyId: Value(row['counterpartyId'] as String?),
              settlementState:
                  Value(row['settlementState'] as String? ?? 'unreviewed'),
            ),
          );
    }
    for (final row in _rowsFor(data, 'settlements')) {
      await database.into(database.settlements).insert(
            SettlementsCompanion.insert(
              id: row['id'] as String,
              direction: row['direction'] as String,
              counterpartyId: Value(row['counterpartyId'] as String?),
              settledOn: _parseUtc(row['settledOn'] as String),
              amountRial: row['amountRial'] as int,
              method: row['method'] as String,
              note: Value(row['note'] as String?),
              originEntryId: Value(row['originEntryId'] as String?),
              createdAt: _parseUtc(row['createdAt'] as String),
              updatedAt: _parseUtc(row['updatedAt'] as String),
            ),
          );
    }
    for (final row in _rowsFor(data, 'settlementAllocations')) {
      await database.into(database.settlementAllocations).insert(
            SettlementAllocationsCompanion.insert(
              id: row['id'] as String,
              settlementId: row['settlementId'] as String,
              financialEntryId: row['financialEntryId'] as String,
              amountRial: row['amountRial'] as int,
            ),
          );
    }
    for (final row in _rowsFor(data, 'flockSales')) {
      await database.into(database.flockSales).insert(
            FlockSalesCompanion.insert(
              id: row['id'] as String,
              flockId: row['flockId'] as String,
              saleDate: _parseUtc(row['saleDate'] as String),
              birds: row['birds'] as int,
              totalWeightKg: Value((row['totalWeightKg'] as num?)?.toDouble()),
              totalAmountRial: row['totalAmountRial'] as int,
              financialEntryId: row['financialEntryId'] as String,
              entryAdopted: Value(row['entryAdopted'] as bool),
              note: Value(row['note'] as String?),
              createdAt: _parseUtc(row['createdAt'] as String),
              updatedAt: _parseUtc(row['updatedAt'] as String),
            ),
          );
    }
    for (final row in _rowsFor(data, 'flockCloseouts')) {
      await database.into(database.flockCloseouts).insert(
            FlockCloseoutsCompanion.insert(
              id: row['id'] as String,
              flockId: row['flockId'] as String,
              closedAt: _parseUtc(row['closedAt'] as String),
              soldBirds: row['soldBirds'] as int,
              soldKg: Value(row['soldKg'] as double?),
              incomeRial: Value(row['incomeRial'] as int?),
            ),
          );
    }
    for (final row in _rowsFor(data, 'dailyFlockLogs')) {
      await database.into(database.dailyFlockLogs).insert(
            DailyFlockLogsCompanion.insert(
              id: row['id'] as String,
              flockId: row['flockId'] as String,
              logDate: _parseUtc(row['logDate'] as String),
              mortalityCount: row['mortalityCount'] as int,
              feedKg: row['feedKg'] as double,
              waterLiters: row['waterLiters'] as double,
              temperatureCelsius: Value(row['temperatureCelsius'] as double?),
              liveWeightGainKg: Value(row['liveWeightGainKg'] as double?),
              lastEditedAt: _parseUtc(row['lastEditedAt'] as String),
            ),
          );
    }
    for (final row in _rowsFor(data, 'notificationRecords')) {
      await database.into(database.notificationRecords).insert(
            NotificationRecordsCompanion.insert(
              id: row['id'] as String,
              scheduleItemId: row['scheduleItemId'] as String,
              platformNotificationId: row['platformNotificationId'] as int,
              operation: row['operation'] as String,
              createdAt: _parseUtc(row['createdAt'] as String),
            ),
          );
    }
  });
}

/// Reads the rows for [key] out of [data] as a list of string-keyed maps.
/// A missing key yields no rows (so a backup lacking a table this version
/// added later still restores); a present-but-wrong-shaped value throws,
/// which is exactly the failure `replaceDatabaseData`'s transaction must
/// roll back from.
///
/// CAUTION — missing vs. empty is not distinguished here: a [key] absent
/// from [data] and a [key] present with an empty list both fall through to
/// `return const []`, so a *missing* expected table key silently deletes
/// that table's existing rows during restore, exactly as an *intentionally
/// empty* table would. This is safe today only because every producer of
/// [data] that exists — this app's own export (`exportDatabaseData` above)
/// under the only backup format version that exists (version 1) — always
/// emits all 9 expected keys, so "missing" never actually occurs in
/// practice. If a future format version, or a restore source other than
/// this app's own exporter, can omit an expected key, this function must
/// stop conflating the two cases before that ships: check
/// `data.containsKey(key)` explicitly and treat an absent key as a restore
/// error (or otherwise fail loudly) rather than as "delete this table's
/// rows". This function is called from `replaceDatabaseData`, the single
/// most dangerous function in this codebase (it unconditionally deletes and
/// replaces every farm-data table); do not change this behavior without the
/// same rollback-tested scrutiny that function's own logic requires.
List<Map<String, dynamic>> _rowsFor(Map<String, dynamic> data, String key) {
  final value = data[key];
  if (value == null) return const [];
  return (value as List).cast<Map<String, dynamic>>();
}

String _isoUtc(DateTime value) => value.toUtc().toIso8601String();

String? _isoUtcOrNull(DateTime? value) => value?.toUtc().toIso8601String();

DateTime _parseUtc(String value) => DateTime.parse(value).toUtc();

DateTime? _parseUtcOrNull(String? value) =>
    value == null ? null : DateTime.parse(value).toUtc();
