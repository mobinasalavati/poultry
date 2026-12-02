import 'package:uuid/uuid.dart';

import '../messages.dart';
import 'backup_service.dart';

/// The backup *document* version (the `formatVersion` inside the encrypted
/// payload). It is not the encryption envelope's version (`backup_crypto.dart`
/// / `backup_format.dart`), which stays 1.
const currentBackupDocumentVersion = 3;

typedef _Step = Map<String, dynamic> Function(
  Map<String, dynamic> data,
  String Function() newId,
);

/// One upgrade per version: `_steps[v]` turns a version-`v` document into
/// version `v + 1`. A new document version adds one entry here.
final _steps = <int, _Step>{1: _v1ToV2, 2: _v2ToV3};

/// Upgrades [data] from [formatVersion] to [currentBackupDocumentVersion].
/// Never mutates [data]. [newId] only exists so tests can pin the id of the
/// default farm a v1 document gains.
Map<String, dynamic> upgradeBackupData(
  Map<String, dynamic> data, {
  required int formatVersion,
  String Function()? newId,
}) {
  final nextId = newId ?? const Uuid().v4;
  var upgraded = data;
  var version = formatVersion;
  while (version < currentBackupDocumentVersion) {
    final step = _steps[version];
    if (step == null) {
      throw BackupRestoreException('Unsupported backup version: $version');
    }
    upgraded = step(upgraded, nextId);
    version++;
  }
  return _withValidSelection(upgraded);
}

/// v1 had no farms: every flock belongs to one farm created here, named after
/// the profile (the farm the app showed), and that farm is the selected one.
Map<String, dynamic> _v1ToV2(
  Map<String, dynamic> data,
  String Function() newId,
) {
  final profiles = _maps(data['appProfiles']);
  final farmId = newId();
  final profileName = profiles.isEmpty
      ? null
      : (profiles.first['displayName'] as String?)?.trim();
  final createdAt =
      (profiles.isEmpty ? null : profiles.first['createdAt'] as String?) ??
      DateTime.now().toUtc().toIso8601String();
  return {
    ...data,
    'farms': [
      {
        'id': farmId,
        'name': (profileName == null || profileName.isEmpty)
            ? CoreMessages.defaultFarmName
            : profileName,
        'kind': 'unspecified',
        'status': 'active',
        'createdAt': createdAt,
        'updatedAt': createdAt,
      },
    ],
    'flocks': [
      for (final flock in _maps(data['flocks'])) {...flock, 'farmId': farmId},
    ],
    'appProfiles': [
      for (var i = 0; i < profiles.length; i++)
        {...profiles[i], if (i == 0) 'lastSelectedFarmId': farmId},
    ],
  };
}

/// v3 added staged sales: an older document has none, so it gains an empty
/// list (its flocks keep whatever close-out snapshot they had).
Map<String, dynamic> _v2ToV3(
  Map<String, dynamic> data,
  String Function() newId,
) => {...data, 'flockSales': <Map<String, dynamic>>[]};

/// A `lastSelectedFarmId` that names no farm in the document becomes null, so
/// the selection falls back to the oldest active farm.
Map<String, dynamic> _withValidSelection(Map<String, dynamic> data) {
  final farmIds = {for (final farm in _maps(data['farms'])) farm['id']};
  final profiles = _maps(data['appProfiles']);
  if (profiles.every(
    (p) =>
        p['lastSelectedFarmId'] == null ||
        farmIds.contains(p['lastSelectedFarmId']),
  )) {
    return data;
  }
  return {
    ...data,
    'appProfiles': [
      for (final profile in profiles)
        farmIds.contains(profile['lastSelectedFarmId'])
            ? profile
            : {...profile, 'lastSelectedFarmId': null},
    ],
  };
}

/// Checks the document's outline *before* anything reads it as typed rows, so
/// a malformed backup is a [BackupRestoreException], not a cast error.
void validateBackupShape(
  Map<String, dynamic> data, {
  required int formatVersion,
}) {
  _requireRows(data['flocks'], 'Backup flock data is invalid');
  _requireRows(data['appProfiles'], 'Backup profile data is invalid');
  if (formatVersion >= 2) {
    _requireRows(data['farms'], 'Backup farm data is invalid');
  }
  if (formatVersion >= 3) {
    _requireRows(data['flockSales'], 'Backup sales data is invalid');
  }
}

/// Checks the upgraded document's invariants before `replaceData` touches the
/// database: every flock belongs to a farm of the document, no farm has two
/// active flocks, and every sale owns exactly one income entry of its own
/// flock with the same amount.
void validateBackupData(Map<String, dynamic> data) {
  final farmIds = {for (final farm in _maps(data['farms'])) farm['id']};
  final activeFarms = <Object?>{};
  for (final flock in _maps(data['flocks'])) {
    final farmId = flock['farmId'];
    if (farmId == null || !farmIds.contains(farmId)) {
      throw const BackupRestoreException(
        'Backup flock refers to an unknown farm',
      );
    }
    if (flock['status'] == 'active' && !activeFarms.add(farmId)) {
      throw const BackupRestoreException(
        'Backup contains more than one active flock',
      );
    }
  }
  _validateSales(data);
}

void _validateSales(Map<String, dynamic> data) {
  final flockIds = {for (final flock in _maps(data['flocks'])) flock['id']};
  final entries = {
    for (final entry in _maps(data['financialEntries'])) entry['id']: entry,
  };
  final linked = <Object?>{};
  for (final sale in _maps(data['flockSales'])) {
    if (!flockIds.contains(sale['flockId'])) {
      throw const BackupRestoreException(
        'Backup sale refers to an unknown flock',
      );
    }
    final entry = entries[sale['financialEntryId']];
    if (entry == null) {
      throw const BackupRestoreException(
        'Backup sale refers to an unknown entry',
      );
    }
    if (entry['direction'] != 'income' ||
        entry['flockId'] != sale['flockId'] ||
        entry['amountRial'] != sale['totalAmountRial']) {
      throw const BackupRestoreException(
        'Backup sale does not match its income entry',
      );
    }
    if (!linked.add(sale['financialEntryId'])) {
      throw const BackupRestoreException(
        'Backup entry is linked by two sales',
      );
    }
  }
}

void _requireRows(Object? value, String message) {
  if (value is! List || value.any((row) => row is! Map)) {
    throw BackupRestoreException(message);
  }
}

List<Map<String, dynamic>> _maps(Object? value) => value is List
    ? [
        for (final row in value)
          if (row is Map) Map<String, dynamic>.from(row),
      ]
    : const [];
