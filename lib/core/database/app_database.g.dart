// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $AppProfilesTable extends AppProfiles
    with TableInfo<$AppProfilesTable, AppProfile> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AppProfilesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _displayNameMeta = const VerificationMeta(
    'displayName',
  );
  @override
  late final GeneratedColumn<String> displayName = GeneratedColumn<String>(
    'display_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _currencyUnitMeta = const VerificationMeta(
    'currencyUnit',
  );
  @override
  late final GeneratedColumn<String> currencyUnit = GeneratedColumn<String>(
    'currency_unit',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('rial'),
  );
  static const VerificationMeta _feedUnitMeta = const VerificationMeta(
    'feedUnit',
  );
  @override
  late final GeneratedColumn<String> feedUnit = GeneratedColumn<String>(
    'feed_unit',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('kilogram'),
  );
  static const VerificationMeta _waterUnitMeta = const VerificationMeta(
    'waterUnit',
  );
  @override
  late final GeneratedColumn<String> waterUnit = GeneratedColumn<String>(
    'water_unit',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('liter'),
  );
  static const VerificationMeta _localeMeta = const VerificationMeta('locale');
  @override
  late final GeneratedColumn<String> locale = GeneratedColumn<String>(
    'locale',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('fa'),
  );
  static const VerificationMeta _biometricEnabledMeta = const VerificationMeta(
    'biometricEnabled',
  );
  @override
  late final GeneratedColumn<bool> biometricEnabled = GeneratedColumn<bool>(
    'biometric_enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("biometric_enabled" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _schemaVersionMeta = const VerificationMeta(
    'schemaVersion',
  );
  @override
  late final GeneratedColumn<int> schemaVersion = GeneratedColumn<int>(
    'schema_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _lastSelectedFarmIdMeta =
      const VerificationMeta('lastSelectedFarmId');
  @override
  late final GeneratedColumn<String> lastSelectedFarmId =
      GeneratedColumn<String>(
        'last_selected_farm_id',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    displayName,
    currencyUnit,
    feedUnit,
    waterUnit,
    locale,
    biometricEnabled,
    createdAt,
    updatedAt,
    schemaVersion,
    lastSelectedFarmId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'app_profiles';
  @override
  VerificationContext validateIntegrity(
    Insertable<AppProfile> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('display_name')) {
      context.handle(
        _displayNameMeta,
        displayName.isAcceptableOrUnknown(
          data['display_name']!,
          _displayNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_displayNameMeta);
    }
    if (data.containsKey('currency_unit')) {
      context.handle(
        _currencyUnitMeta,
        currencyUnit.isAcceptableOrUnknown(
          data['currency_unit']!,
          _currencyUnitMeta,
        ),
      );
    }
    if (data.containsKey('feed_unit')) {
      context.handle(
        _feedUnitMeta,
        feedUnit.isAcceptableOrUnknown(data['feed_unit']!, _feedUnitMeta),
      );
    }
    if (data.containsKey('water_unit')) {
      context.handle(
        _waterUnitMeta,
        waterUnit.isAcceptableOrUnknown(data['water_unit']!, _waterUnitMeta),
      );
    }
    if (data.containsKey('locale')) {
      context.handle(
        _localeMeta,
        locale.isAcceptableOrUnknown(data['locale']!, _localeMeta),
      );
    }
    if (data.containsKey('biometric_enabled')) {
      context.handle(
        _biometricEnabledMeta,
        biometricEnabled.isAcceptableOrUnknown(
          data['biometric_enabled']!,
          _biometricEnabledMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('schema_version')) {
      context.handle(
        _schemaVersionMeta,
        schemaVersion.isAcceptableOrUnknown(
          data['schema_version']!,
          _schemaVersionMeta,
        ),
      );
    }
    if (data.containsKey('last_selected_farm_id')) {
      context.handle(
        _lastSelectedFarmIdMeta,
        lastSelectedFarmId.isAcceptableOrUnknown(
          data['last_selected_farm_id']!,
          _lastSelectedFarmIdMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AppProfile map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AppProfile(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      displayName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_name'],
      )!,
      currencyUnit: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency_unit'],
      )!,
      feedUnit: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}feed_unit'],
      )!,
      waterUnit: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}water_unit'],
      )!,
      locale: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}locale'],
      )!,
      biometricEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}biometric_enabled'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      schemaVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}schema_version'],
      )!,
      lastSelectedFarmId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_selected_farm_id'],
      ),
    );
  }

  @override
  $AppProfilesTable createAlias(String alias) {
    return $AppProfilesTable(attachedDatabase, alias);
  }
}

class AppProfile extends DataClass implements Insertable<AppProfile> {
  final String id;
  final String displayName;
  final String currencyUnit;
  final String feedUnit;
  final String waterUnit;
  final String locale;
  final bool biometricEnabled;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int schemaVersion;
  final String? lastSelectedFarmId;
  const AppProfile({
    required this.id,
    required this.displayName,
    required this.currencyUnit,
    required this.feedUnit,
    required this.waterUnit,
    required this.locale,
    required this.biometricEnabled,
    required this.createdAt,
    required this.updatedAt,
    required this.schemaVersion,
    this.lastSelectedFarmId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['display_name'] = Variable<String>(displayName);
    map['currency_unit'] = Variable<String>(currencyUnit);
    map['feed_unit'] = Variable<String>(feedUnit);
    map['water_unit'] = Variable<String>(waterUnit);
    map['locale'] = Variable<String>(locale);
    map['biometric_enabled'] = Variable<bool>(biometricEnabled);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    map['schema_version'] = Variable<int>(schemaVersion);
    if (!nullToAbsent || lastSelectedFarmId != null) {
      map['last_selected_farm_id'] = Variable<String>(lastSelectedFarmId);
    }
    return map;
  }

  AppProfilesCompanion toCompanion(bool nullToAbsent) {
    return AppProfilesCompanion(
      id: Value(id),
      displayName: Value(displayName),
      currencyUnit: Value(currencyUnit),
      feedUnit: Value(feedUnit),
      waterUnit: Value(waterUnit),
      locale: Value(locale),
      biometricEnabled: Value(biometricEnabled),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      schemaVersion: Value(schemaVersion),
      lastSelectedFarmId: lastSelectedFarmId == null && nullToAbsent
          ? const Value.absent()
          : Value(lastSelectedFarmId),
    );
  }

  factory AppProfile.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AppProfile(
      id: serializer.fromJson<String>(json['id']),
      displayName: serializer.fromJson<String>(json['displayName']),
      currencyUnit: serializer.fromJson<String>(json['currencyUnit']),
      feedUnit: serializer.fromJson<String>(json['feedUnit']),
      waterUnit: serializer.fromJson<String>(json['waterUnit']),
      locale: serializer.fromJson<String>(json['locale']),
      biometricEnabled: serializer.fromJson<bool>(json['biometricEnabled']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      schemaVersion: serializer.fromJson<int>(json['schemaVersion']),
      lastSelectedFarmId: serializer.fromJson<String?>(
        json['lastSelectedFarmId'],
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'displayName': serializer.toJson<String>(displayName),
      'currencyUnit': serializer.toJson<String>(currencyUnit),
      'feedUnit': serializer.toJson<String>(feedUnit),
      'waterUnit': serializer.toJson<String>(waterUnit),
      'locale': serializer.toJson<String>(locale),
      'biometricEnabled': serializer.toJson<bool>(biometricEnabled),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'schemaVersion': serializer.toJson<int>(schemaVersion),
      'lastSelectedFarmId': serializer.toJson<String?>(lastSelectedFarmId),
    };
  }

  AppProfile copyWith({
    String? id,
    String? displayName,
    String? currencyUnit,
    String? feedUnit,
    String? waterUnit,
    String? locale,
    bool? biometricEnabled,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? schemaVersion,
    Value<String?> lastSelectedFarmId = const Value.absent(),
  }) => AppProfile(
    id: id ?? this.id,
    displayName: displayName ?? this.displayName,
    currencyUnit: currencyUnit ?? this.currencyUnit,
    feedUnit: feedUnit ?? this.feedUnit,
    waterUnit: waterUnit ?? this.waterUnit,
    locale: locale ?? this.locale,
    biometricEnabled: biometricEnabled ?? this.biometricEnabled,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    schemaVersion: schemaVersion ?? this.schemaVersion,
    lastSelectedFarmId: lastSelectedFarmId.present
        ? lastSelectedFarmId.value
        : this.lastSelectedFarmId,
  );
  AppProfile copyWithCompanion(AppProfilesCompanion data) {
    return AppProfile(
      id: data.id.present ? data.id.value : this.id,
      displayName: data.displayName.present
          ? data.displayName.value
          : this.displayName,
      currencyUnit: data.currencyUnit.present
          ? data.currencyUnit.value
          : this.currencyUnit,
      feedUnit: data.feedUnit.present ? data.feedUnit.value : this.feedUnit,
      waterUnit: data.waterUnit.present ? data.waterUnit.value : this.waterUnit,
      locale: data.locale.present ? data.locale.value : this.locale,
      biometricEnabled: data.biometricEnabled.present
          ? data.biometricEnabled.value
          : this.biometricEnabled,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      schemaVersion: data.schemaVersion.present
          ? data.schemaVersion.value
          : this.schemaVersion,
      lastSelectedFarmId: data.lastSelectedFarmId.present
          ? data.lastSelectedFarmId.value
          : this.lastSelectedFarmId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AppProfile(')
          ..write('id: $id, ')
          ..write('displayName: $displayName, ')
          ..write('currencyUnit: $currencyUnit, ')
          ..write('feedUnit: $feedUnit, ')
          ..write('waterUnit: $waterUnit, ')
          ..write('locale: $locale, ')
          ..write('biometricEnabled: $biometricEnabled, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('schemaVersion: $schemaVersion, ')
          ..write('lastSelectedFarmId: $lastSelectedFarmId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    displayName,
    currencyUnit,
    feedUnit,
    waterUnit,
    locale,
    biometricEnabled,
    createdAt,
    updatedAt,
    schemaVersion,
    lastSelectedFarmId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AppProfile &&
          other.id == this.id &&
          other.displayName == this.displayName &&
          other.currencyUnit == this.currencyUnit &&
          other.feedUnit == this.feedUnit &&
          other.waterUnit == this.waterUnit &&
          other.locale == this.locale &&
          other.biometricEnabled == this.biometricEnabled &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.schemaVersion == this.schemaVersion &&
          other.lastSelectedFarmId == this.lastSelectedFarmId);
}

class AppProfilesCompanion extends UpdateCompanion<AppProfile> {
  final Value<String> id;
  final Value<String> displayName;
  final Value<String> currencyUnit;
  final Value<String> feedUnit;
  final Value<String> waterUnit;
  final Value<String> locale;
  final Value<bool> biometricEnabled;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> schemaVersion;
  final Value<String?> lastSelectedFarmId;
  final Value<int> rowid;
  const AppProfilesCompanion({
    this.id = const Value.absent(),
    this.displayName = const Value.absent(),
    this.currencyUnit = const Value.absent(),
    this.feedUnit = const Value.absent(),
    this.waterUnit = const Value.absent(),
    this.locale = const Value.absent(),
    this.biometricEnabled = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.schemaVersion = const Value.absent(),
    this.lastSelectedFarmId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AppProfilesCompanion.insert({
    required String id,
    required String displayName,
    this.currencyUnit = const Value.absent(),
    this.feedUnit = const Value.absent(),
    this.waterUnit = const Value.absent(),
    this.locale = const Value.absent(),
    this.biometricEnabled = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.schemaVersion = const Value.absent(),
    this.lastSelectedFarmId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       displayName = Value(displayName),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<AppProfile> custom({
    Expression<String>? id,
    Expression<String>? displayName,
    Expression<String>? currencyUnit,
    Expression<String>? feedUnit,
    Expression<String>? waterUnit,
    Expression<String>? locale,
    Expression<bool>? biometricEnabled,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? schemaVersion,
    Expression<String>? lastSelectedFarmId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (displayName != null) 'display_name': displayName,
      if (currencyUnit != null) 'currency_unit': currencyUnit,
      if (feedUnit != null) 'feed_unit': feedUnit,
      if (waterUnit != null) 'water_unit': waterUnit,
      if (locale != null) 'locale': locale,
      if (biometricEnabled != null) 'biometric_enabled': biometricEnabled,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (schemaVersion != null) 'schema_version': schemaVersion,
      if (lastSelectedFarmId != null)
        'last_selected_farm_id': lastSelectedFarmId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AppProfilesCompanion copyWith({
    Value<String>? id,
    Value<String>? displayName,
    Value<String>? currencyUnit,
    Value<String>? feedUnit,
    Value<String>? waterUnit,
    Value<String>? locale,
    Value<bool>? biometricEnabled,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? schemaVersion,
    Value<String?>? lastSelectedFarmId,
    Value<int>? rowid,
  }) {
    return AppProfilesCompanion(
      id: id ?? this.id,
      displayName: displayName ?? this.displayName,
      currencyUnit: currencyUnit ?? this.currencyUnit,
      feedUnit: feedUnit ?? this.feedUnit,
      waterUnit: waterUnit ?? this.waterUnit,
      locale: locale ?? this.locale,
      biometricEnabled: biometricEnabled ?? this.biometricEnabled,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      schemaVersion: schemaVersion ?? this.schemaVersion,
      lastSelectedFarmId: lastSelectedFarmId ?? this.lastSelectedFarmId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (displayName.present) {
      map['display_name'] = Variable<String>(displayName.value);
    }
    if (currencyUnit.present) {
      map['currency_unit'] = Variable<String>(currencyUnit.value);
    }
    if (feedUnit.present) {
      map['feed_unit'] = Variable<String>(feedUnit.value);
    }
    if (waterUnit.present) {
      map['water_unit'] = Variable<String>(waterUnit.value);
    }
    if (locale.present) {
      map['locale'] = Variable<String>(locale.value);
    }
    if (biometricEnabled.present) {
      map['biometric_enabled'] = Variable<bool>(biometricEnabled.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (schemaVersion.present) {
      map['schema_version'] = Variable<int>(schemaVersion.value);
    }
    if (lastSelectedFarmId.present) {
      map['last_selected_farm_id'] = Variable<String>(lastSelectedFarmId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AppProfilesCompanion(')
          ..write('id: $id, ')
          ..write('displayName: $displayName, ')
          ..write('currencyUnit: $currencyUnit, ')
          ..write('feedUnit: $feedUnit, ')
          ..write('waterUnit: $waterUnit, ')
          ..write('locale: $locale, ')
          ..write('biometricEnabled: $biometricEnabled, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('schemaVersion: $schemaVersion, ')
          ..write('lastSelectedFarmId: $lastSelectedFarmId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $FarmsTable extends Farms with TableInfo<$FarmsTable, Farm> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FarmsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    kind,
    status,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'farms';
  @override
  VerificationContext validateIntegrity(
    Insertable<Farm> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Farm map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Farm(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $FarmsTable createAlias(String alias) {
    return $FarmsTable(attachedDatabase, alias);
  }
}

class Farm extends DataClass implements Insertable<Farm> {
  final String id;
  final String name;
  final String kind;
  final String status;
  final DateTime createdAt;
  final DateTime updatedAt;
  const Farm({
    required this.id,
    required this.name,
    required this.kind,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['kind'] = Variable<String>(kind);
    map['status'] = Variable<String>(status);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  FarmsCompanion toCompanion(bool nullToAbsent) {
    return FarmsCompanion(
      id: Value(id),
      name: Value(name),
      kind: Value(kind),
      status: Value(status),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory Farm.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Farm(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      kind: serializer.fromJson<String>(json['kind']),
      status: serializer.fromJson<String>(json['status']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'kind': serializer.toJson<String>(kind),
      'status': serializer.toJson<String>(status),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  Farm copyWith({
    String? id,
    String? name,
    String? kind,
    String? status,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => Farm(
    id: id ?? this.id,
    name: name ?? this.name,
    kind: kind ?? this.kind,
    status: status ?? this.status,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  Farm copyWithCompanion(FarmsCompanion data) {
    return Farm(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      kind: data.kind.present ? data.kind.value : this.kind,
      status: data.status.present ? data.status.value : this.status,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Farm(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('kind: $kind, ')
          ..write('status: $status, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, kind, status, createdAt, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Farm &&
          other.id == this.id &&
          other.name == this.name &&
          other.kind == this.kind &&
          other.status == this.status &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class FarmsCompanion extends UpdateCompanion<Farm> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> kind;
  final Value<String> status;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const FarmsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.kind = const Value.absent(),
    this.status = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FarmsCompanion.insert({
    required String id,
    required String name,
    required String kind,
    required String status,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       kind = Value(kind),
       status = Value(status),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<Farm> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? kind,
    Expression<String>? status,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (kind != null) 'kind': kind,
      if (status != null) 'status': status,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FarmsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? kind,
    Value<String>? status,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return FarmsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      kind: kind ?? this.kind,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FarmsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('kind: $kind, ')
          ..write('status: $status, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $FlocksTable extends Flocks with TableInfo<$FlocksTable, Flock> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FlocksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _farmIdMeta = const VerificationMeta('farmId');
  @override
  late final GeneratedColumn<String> farmId = GeneratedColumn<String>(
    'farm_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES farms (id)',
    ),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _initialBirdsMeta = const VerificationMeta(
    'initialBirds',
  );
  @override
  late final GeneratedColumn<int> initialBirds = GeneratedColumn<int>(
    'initial_birds',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _arrivalDateMeta = const VerificationMeta(
    'arrivalDate',
  );
  @override
  late final GeneratedColumn<DateTime> arrivalDate = GeneratedColumn<DateTime>(
    'arrival_date',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    farmId,
    name,
    initialBirds,
    arrivalDate,
    status,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'flocks';
  @override
  VerificationContext validateIntegrity(
    Insertable<Flock> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('farm_id')) {
      context.handle(
        _farmIdMeta,
        farmId.isAcceptableOrUnknown(data['farm_id']!, _farmIdMeta),
      );
    } else if (isInserting) {
      context.missing(_farmIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('initial_birds')) {
      context.handle(
        _initialBirdsMeta,
        initialBirds.isAcceptableOrUnknown(
          data['initial_birds']!,
          _initialBirdsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_initialBirdsMeta);
    }
    if (data.containsKey('arrival_date')) {
      context.handle(
        _arrivalDateMeta,
        arrivalDate.isAcceptableOrUnknown(
          data['arrival_date']!,
          _arrivalDateMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_arrivalDateMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Flock map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Flock(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      farmId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}farm_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      initialBirds: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}initial_birds'],
      )!,
      arrivalDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}arrival_date'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $FlocksTable createAlias(String alias) {
    return $FlocksTable(attachedDatabase, alias);
  }
}

class Flock extends DataClass implements Insertable<Flock> {
  final String id;
  final String farmId;
  final String name;
  final int initialBirds;
  final DateTime arrivalDate;
  final String status;
  final DateTime createdAt;
  final DateTime updatedAt;
  const Flock({
    required this.id,
    required this.farmId,
    required this.name,
    required this.initialBirds,
    required this.arrivalDate,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['farm_id'] = Variable<String>(farmId);
    map['name'] = Variable<String>(name);
    map['initial_birds'] = Variable<int>(initialBirds);
    map['arrival_date'] = Variable<DateTime>(arrivalDate);
    map['status'] = Variable<String>(status);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  FlocksCompanion toCompanion(bool nullToAbsent) {
    return FlocksCompanion(
      id: Value(id),
      farmId: Value(farmId),
      name: Value(name),
      initialBirds: Value(initialBirds),
      arrivalDate: Value(arrivalDate),
      status: Value(status),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory Flock.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Flock(
      id: serializer.fromJson<String>(json['id']),
      farmId: serializer.fromJson<String>(json['farmId']),
      name: serializer.fromJson<String>(json['name']),
      initialBirds: serializer.fromJson<int>(json['initialBirds']),
      arrivalDate: serializer.fromJson<DateTime>(json['arrivalDate']),
      status: serializer.fromJson<String>(json['status']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'farmId': serializer.toJson<String>(farmId),
      'name': serializer.toJson<String>(name),
      'initialBirds': serializer.toJson<int>(initialBirds),
      'arrivalDate': serializer.toJson<DateTime>(arrivalDate),
      'status': serializer.toJson<String>(status),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  Flock copyWith({
    String? id,
    String? farmId,
    String? name,
    int? initialBirds,
    DateTime? arrivalDate,
    String? status,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => Flock(
    id: id ?? this.id,
    farmId: farmId ?? this.farmId,
    name: name ?? this.name,
    initialBirds: initialBirds ?? this.initialBirds,
    arrivalDate: arrivalDate ?? this.arrivalDate,
    status: status ?? this.status,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  Flock copyWithCompanion(FlocksCompanion data) {
    return Flock(
      id: data.id.present ? data.id.value : this.id,
      farmId: data.farmId.present ? data.farmId.value : this.farmId,
      name: data.name.present ? data.name.value : this.name,
      initialBirds: data.initialBirds.present
          ? data.initialBirds.value
          : this.initialBirds,
      arrivalDate: data.arrivalDate.present
          ? data.arrivalDate.value
          : this.arrivalDate,
      status: data.status.present ? data.status.value : this.status,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Flock(')
          ..write('id: $id, ')
          ..write('farmId: $farmId, ')
          ..write('name: $name, ')
          ..write('initialBirds: $initialBirds, ')
          ..write('arrivalDate: $arrivalDate, ')
          ..write('status: $status, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    farmId,
    name,
    initialBirds,
    arrivalDate,
    status,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Flock &&
          other.id == this.id &&
          other.farmId == this.farmId &&
          other.name == this.name &&
          other.initialBirds == this.initialBirds &&
          other.arrivalDate == this.arrivalDate &&
          other.status == this.status &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class FlocksCompanion extends UpdateCompanion<Flock> {
  final Value<String> id;
  final Value<String> farmId;
  final Value<String> name;
  final Value<int> initialBirds;
  final Value<DateTime> arrivalDate;
  final Value<String> status;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const FlocksCompanion({
    this.id = const Value.absent(),
    this.farmId = const Value.absent(),
    this.name = const Value.absent(),
    this.initialBirds = const Value.absent(),
    this.arrivalDate = const Value.absent(),
    this.status = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FlocksCompanion.insert({
    required String id,
    required String farmId,
    required String name,
    required int initialBirds,
    required DateTime arrivalDate,
    required String status,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       farmId = Value(farmId),
       name = Value(name),
       initialBirds = Value(initialBirds),
       arrivalDate = Value(arrivalDate),
       status = Value(status),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<Flock> custom({
    Expression<String>? id,
    Expression<String>? farmId,
    Expression<String>? name,
    Expression<int>? initialBirds,
    Expression<DateTime>? arrivalDate,
    Expression<String>? status,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (farmId != null) 'farm_id': farmId,
      if (name != null) 'name': name,
      if (initialBirds != null) 'initial_birds': initialBirds,
      if (arrivalDate != null) 'arrival_date': arrivalDate,
      if (status != null) 'status': status,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FlocksCompanion copyWith({
    Value<String>? id,
    Value<String>? farmId,
    Value<String>? name,
    Value<int>? initialBirds,
    Value<DateTime>? arrivalDate,
    Value<String>? status,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return FlocksCompanion(
      id: id ?? this.id,
      farmId: farmId ?? this.farmId,
      name: name ?? this.name,
      initialBirds: initialBirds ?? this.initialBirds,
      arrivalDate: arrivalDate ?? this.arrivalDate,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (farmId.present) {
      map['farm_id'] = Variable<String>(farmId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (initialBirds.present) {
      map['initial_birds'] = Variable<int>(initialBirds.value);
    }
    if (arrivalDate.present) {
      map['arrival_date'] = Variable<DateTime>(arrivalDate.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FlocksCompanion(')
          ..write('id: $id, ')
          ..write('farmId: $farmId, ')
          ..write('name: $name, ')
          ..write('initialBirds: $initialBirds, ')
          ..write('arrivalDate: $arrivalDate, ')
          ..write('status: $status, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DailyFlockLogsTable extends DailyFlockLogs
    with TableInfo<$DailyFlockLogsTable, DailyFlockLog> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DailyFlockLogsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _flockIdMeta = const VerificationMeta(
    'flockId',
  );
  @override
  late final GeneratedColumn<String> flockId = GeneratedColumn<String>(
    'flock_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES flocks (id)',
    ),
  );
  static const VerificationMeta _logDateMeta = const VerificationMeta(
    'logDate',
  );
  @override
  late final GeneratedColumn<DateTime> logDate = GeneratedColumn<DateTime>(
    'log_date',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _mortalityCountMeta = const VerificationMeta(
    'mortalityCount',
  );
  @override
  late final GeneratedColumn<int> mortalityCount = GeneratedColumn<int>(
    'mortality_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _feedKgMeta = const VerificationMeta('feedKg');
  @override
  late final GeneratedColumn<double> feedKg = GeneratedColumn<double>(
    'feed_kg',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _waterLitersMeta = const VerificationMeta(
    'waterLiters',
  );
  @override
  late final GeneratedColumn<double> waterLiters = GeneratedColumn<double>(
    'water_liters',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _temperatureCelsiusMeta =
      const VerificationMeta('temperatureCelsius');
  @override
  late final GeneratedColumn<double> temperatureCelsius =
      GeneratedColumn<double>(
        'temperature_celsius',
        aliasedName,
        true,
        type: DriftSqlType.double,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _liveWeightGainKgMeta = const VerificationMeta(
    'liveWeightGainKg',
  );
  @override
  late final GeneratedColumn<double> liveWeightGainKg = GeneratedColumn<double>(
    'live_weight_gain_kg',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastEditedAtMeta = const VerificationMeta(
    'lastEditedAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastEditedAt = GeneratedColumn<DateTime>(
    'last_edited_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    flockId,
    logDate,
    mortalityCount,
    feedKg,
    waterLiters,
    temperatureCelsius,
    liveWeightGainKg,
    lastEditedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'daily_flock_logs';
  @override
  VerificationContext validateIntegrity(
    Insertable<DailyFlockLog> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('flock_id')) {
      context.handle(
        _flockIdMeta,
        flockId.isAcceptableOrUnknown(data['flock_id']!, _flockIdMeta),
      );
    } else if (isInserting) {
      context.missing(_flockIdMeta);
    }
    if (data.containsKey('log_date')) {
      context.handle(
        _logDateMeta,
        logDate.isAcceptableOrUnknown(data['log_date']!, _logDateMeta),
      );
    } else if (isInserting) {
      context.missing(_logDateMeta);
    }
    if (data.containsKey('mortality_count')) {
      context.handle(
        _mortalityCountMeta,
        mortalityCount.isAcceptableOrUnknown(
          data['mortality_count']!,
          _mortalityCountMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_mortalityCountMeta);
    }
    if (data.containsKey('feed_kg')) {
      context.handle(
        _feedKgMeta,
        feedKg.isAcceptableOrUnknown(data['feed_kg']!, _feedKgMeta),
      );
    } else if (isInserting) {
      context.missing(_feedKgMeta);
    }
    if (data.containsKey('water_liters')) {
      context.handle(
        _waterLitersMeta,
        waterLiters.isAcceptableOrUnknown(
          data['water_liters']!,
          _waterLitersMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_waterLitersMeta);
    }
    if (data.containsKey('temperature_celsius')) {
      context.handle(
        _temperatureCelsiusMeta,
        temperatureCelsius.isAcceptableOrUnknown(
          data['temperature_celsius']!,
          _temperatureCelsiusMeta,
        ),
      );
    }
    if (data.containsKey('live_weight_gain_kg')) {
      context.handle(
        _liveWeightGainKgMeta,
        liveWeightGainKg.isAcceptableOrUnknown(
          data['live_weight_gain_kg']!,
          _liveWeightGainKgMeta,
        ),
      );
    }
    if (data.containsKey('last_edited_at')) {
      context.handle(
        _lastEditedAtMeta,
        lastEditedAt.isAcceptableOrUnknown(
          data['last_edited_at']!,
          _lastEditedAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_lastEditedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {flockId, logDate},
  ];
  @override
  DailyFlockLog map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DailyFlockLog(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      flockId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}flock_id'],
      )!,
      logDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}log_date'],
      )!,
      mortalityCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}mortality_count'],
      )!,
      feedKg: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}feed_kg'],
      )!,
      waterLiters: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}water_liters'],
      )!,
      temperatureCelsius: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}temperature_celsius'],
      ),
      liveWeightGainKg: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}live_weight_gain_kg'],
      ),
      lastEditedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_edited_at'],
      )!,
    );
  }

  @override
  $DailyFlockLogsTable createAlias(String alias) {
    return $DailyFlockLogsTable(attachedDatabase, alias);
  }
}

class DailyFlockLog extends DataClass implements Insertable<DailyFlockLog> {
  final String id;
  final String flockId;
  final DateTime logDate;
  final int mortalityCount;
  final double feedKg;
  final double waterLiters;
  final double? temperatureCelsius;
  final double? liveWeightGainKg;
  final DateTime lastEditedAt;
  const DailyFlockLog({
    required this.id,
    required this.flockId,
    required this.logDate,
    required this.mortalityCount,
    required this.feedKg,
    required this.waterLiters,
    this.temperatureCelsius,
    this.liveWeightGainKg,
    required this.lastEditedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['flock_id'] = Variable<String>(flockId);
    map['log_date'] = Variable<DateTime>(logDate);
    map['mortality_count'] = Variable<int>(mortalityCount);
    map['feed_kg'] = Variable<double>(feedKg);
    map['water_liters'] = Variable<double>(waterLiters);
    if (!nullToAbsent || temperatureCelsius != null) {
      map['temperature_celsius'] = Variable<double>(temperatureCelsius);
    }
    if (!nullToAbsent || liveWeightGainKg != null) {
      map['live_weight_gain_kg'] = Variable<double>(liveWeightGainKg);
    }
    map['last_edited_at'] = Variable<DateTime>(lastEditedAt);
    return map;
  }

  DailyFlockLogsCompanion toCompanion(bool nullToAbsent) {
    return DailyFlockLogsCompanion(
      id: Value(id),
      flockId: Value(flockId),
      logDate: Value(logDate),
      mortalityCount: Value(mortalityCount),
      feedKg: Value(feedKg),
      waterLiters: Value(waterLiters),
      temperatureCelsius: temperatureCelsius == null && nullToAbsent
          ? const Value.absent()
          : Value(temperatureCelsius),
      liveWeightGainKg: liveWeightGainKg == null && nullToAbsent
          ? const Value.absent()
          : Value(liveWeightGainKg),
      lastEditedAt: Value(lastEditedAt),
    );
  }

  factory DailyFlockLog.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DailyFlockLog(
      id: serializer.fromJson<String>(json['id']),
      flockId: serializer.fromJson<String>(json['flockId']),
      logDate: serializer.fromJson<DateTime>(json['logDate']),
      mortalityCount: serializer.fromJson<int>(json['mortalityCount']),
      feedKg: serializer.fromJson<double>(json['feedKg']),
      waterLiters: serializer.fromJson<double>(json['waterLiters']),
      temperatureCelsius: serializer.fromJson<double?>(
        json['temperatureCelsius'],
      ),
      liveWeightGainKg: serializer.fromJson<double?>(json['liveWeightGainKg']),
      lastEditedAt: serializer.fromJson<DateTime>(json['lastEditedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'flockId': serializer.toJson<String>(flockId),
      'logDate': serializer.toJson<DateTime>(logDate),
      'mortalityCount': serializer.toJson<int>(mortalityCount),
      'feedKg': serializer.toJson<double>(feedKg),
      'waterLiters': serializer.toJson<double>(waterLiters),
      'temperatureCelsius': serializer.toJson<double?>(temperatureCelsius),
      'liveWeightGainKg': serializer.toJson<double?>(liveWeightGainKg),
      'lastEditedAt': serializer.toJson<DateTime>(lastEditedAt),
    };
  }

  DailyFlockLog copyWith({
    String? id,
    String? flockId,
    DateTime? logDate,
    int? mortalityCount,
    double? feedKg,
    double? waterLiters,
    Value<double?> temperatureCelsius = const Value.absent(),
    Value<double?> liveWeightGainKg = const Value.absent(),
    DateTime? lastEditedAt,
  }) => DailyFlockLog(
    id: id ?? this.id,
    flockId: flockId ?? this.flockId,
    logDate: logDate ?? this.logDate,
    mortalityCount: mortalityCount ?? this.mortalityCount,
    feedKg: feedKg ?? this.feedKg,
    waterLiters: waterLiters ?? this.waterLiters,
    temperatureCelsius: temperatureCelsius.present
        ? temperatureCelsius.value
        : this.temperatureCelsius,
    liveWeightGainKg: liveWeightGainKg.present
        ? liveWeightGainKg.value
        : this.liveWeightGainKg,
    lastEditedAt: lastEditedAt ?? this.lastEditedAt,
  );
  DailyFlockLog copyWithCompanion(DailyFlockLogsCompanion data) {
    return DailyFlockLog(
      id: data.id.present ? data.id.value : this.id,
      flockId: data.flockId.present ? data.flockId.value : this.flockId,
      logDate: data.logDate.present ? data.logDate.value : this.logDate,
      mortalityCount: data.mortalityCount.present
          ? data.mortalityCount.value
          : this.mortalityCount,
      feedKg: data.feedKg.present ? data.feedKg.value : this.feedKg,
      waterLiters: data.waterLiters.present
          ? data.waterLiters.value
          : this.waterLiters,
      temperatureCelsius: data.temperatureCelsius.present
          ? data.temperatureCelsius.value
          : this.temperatureCelsius,
      liveWeightGainKg: data.liveWeightGainKg.present
          ? data.liveWeightGainKg.value
          : this.liveWeightGainKg,
      lastEditedAt: data.lastEditedAt.present
          ? data.lastEditedAt.value
          : this.lastEditedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DailyFlockLog(')
          ..write('id: $id, ')
          ..write('flockId: $flockId, ')
          ..write('logDate: $logDate, ')
          ..write('mortalityCount: $mortalityCount, ')
          ..write('feedKg: $feedKg, ')
          ..write('waterLiters: $waterLiters, ')
          ..write('temperatureCelsius: $temperatureCelsius, ')
          ..write('liveWeightGainKg: $liveWeightGainKg, ')
          ..write('lastEditedAt: $lastEditedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    flockId,
    logDate,
    mortalityCount,
    feedKg,
    waterLiters,
    temperatureCelsius,
    liveWeightGainKg,
    lastEditedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DailyFlockLog &&
          other.id == this.id &&
          other.flockId == this.flockId &&
          other.logDate == this.logDate &&
          other.mortalityCount == this.mortalityCount &&
          other.feedKg == this.feedKg &&
          other.waterLiters == this.waterLiters &&
          other.temperatureCelsius == this.temperatureCelsius &&
          other.liveWeightGainKg == this.liveWeightGainKg &&
          other.lastEditedAt == this.lastEditedAt);
}

class DailyFlockLogsCompanion extends UpdateCompanion<DailyFlockLog> {
  final Value<String> id;
  final Value<String> flockId;
  final Value<DateTime> logDate;
  final Value<int> mortalityCount;
  final Value<double> feedKg;
  final Value<double> waterLiters;
  final Value<double?> temperatureCelsius;
  final Value<double?> liveWeightGainKg;
  final Value<DateTime> lastEditedAt;
  final Value<int> rowid;
  const DailyFlockLogsCompanion({
    this.id = const Value.absent(),
    this.flockId = const Value.absent(),
    this.logDate = const Value.absent(),
    this.mortalityCount = const Value.absent(),
    this.feedKg = const Value.absent(),
    this.waterLiters = const Value.absent(),
    this.temperatureCelsius = const Value.absent(),
    this.liveWeightGainKg = const Value.absent(),
    this.lastEditedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DailyFlockLogsCompanion.insert({
    required String id,
    required String flockId,
    required DateTime logDate,
    required int mortalityCount,
    required double feedKg,
    required double waterLiters,
    this.temperatureCelsius = const Value.absent(),
    this.liveWeightGainKg = const Value.absent(),
    required DateTime lastEditedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       flockId = Value(flockId),
       logDate = Value(logDate),
       mortalityCount = Value(mortalityCount),
       feedKg = Value(feedKg),
       waterLiters = Value(waterLiters),
       lastEditedAt = Value(lastEditedAt);
  static Insertable<DailyFlockLog> custom({
    Expression<String>? id,
    Expression<String>? flockId,
    Expression<DateTime>? logDate,
    Expression<int>? mortalityCount,
    Expression<double>? feedKg,
    Expression<double>? waterLiters,
    Expression<double>? temperatureCelsius,
    Expression<double>? liveWeightGainKg,
    Expression<DateTime>? lastEditedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (flockId != null) 'flock_id': flockId,
      if (logDate != null) 'log_date': logDate,
      if (mortalityCount != null) 'mortality_count': mortalityCount,
      if (feedKg != null) 'feed_kg': feedKg,
      if (waterLiters != null) 'water_liters': waterLiters,
      if (temperatureCelsius != null) 'temperature_celsius': temperatureCelsius,
      if (liveWeightGainKg != null) 'live_weight_gain_kg': liveWeightGainKg,
      if (lastEditedAt != null) 'last_edited_at': lastEditedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DailyFlockLogsCompanion copyWith({
    Value<String>? id,
    Value<String>? flockId,
    Value<DateTime>? logDate,
    Value<int>? mortalityCount,
    Value<double>? feedKg,
    Value<double>? waterLiters,
    Value<double?>? temperatureCelsius,
    Value<double?>? liveWeightGainKg,
    Value<DateTime>? lastEditedAt,
    Value<int>? rowid,
  }) {
    return DailyFlockLogsCompanion(
      id: id ?? this.id,
      flockId: flockId ?? this.flockId,
      logDate: logDate ?? this.logDate,
      mortalityCount: mortalityCount ?? this.mortalityCount,
      feedKg: feedKg ?? this.feedKg,
      waterLiters: waterLiters ?? this.waterLiters,
      temperatureCelsius: temperatureCelsius ?? this.temperatureCelsius,
      liveWeightGainKg: liveWeightGainKg ?? this.liveWeightGainKg,
      lastEditedAt: lastEditedAt ?? this.lastEditedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (flockId.present) {
      map['flock_id'] = Variable<String>(flockId.value);
    }
    if (logDate.present) {
      map['log_date'] = Variable<DateTime>(logDate.value);
    }
    if (mortalityCount.present) {
      map['mortality_count'] = Variable<int>(mortalityCount.value);
    }
    if (feedKg.present) {
      map['feed_kg'] = Variable<double>(feedKg.value);
    }
    if (waterLiters.present) {
      map['water_liters'] = Variable<double>(waterLiters.value);
    }
    if (temperatureCelsius.present) {
      map['temperature_celsius'] = Variable<double>(temperatureCelsius.value);
    }
    if (liveWeightGainKg.present) {
      map['live_weight_gain_kg'] = Variable<double>(liveWeightGainKg.value);
    }
    if (lastEditedAt.present) {
      map['last_edited_at'] = Variable<DateTime>(lastEditedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DailyFlockLogsCompanion(')
          ..write('id: $id, ')
          ..write('flockId: $flockId, ')
          ..write('logDate: $logDate, ')
          ..write('mortalityCount: $mortalityCount, ')
          ..write('feedKg: $feedKg, ')
          ..write('waterLiters: $waterLiters, ')
          ..write('temperatureCelsius: $temperatureCelsius, ')
          ..write('liveWeightGainKg: $liveWeightGainKg, ')
          ..write('lastEditedAt: $lastEditedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $FlockCloseoutsTable extends FlockCloseouts
    with TableInfo<$FlockCloseoutsTable, FlockCloseout> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FlockCloseoutsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _flockIdMeta = const VerificationMeta(
    'flockId',
  );
  @override
  late final GeneratedColumn<String> flockId = GeneratedColumn<String>(
    'flock_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES flocks (id)',
    ),
  );
  static const VerificationMeta _closedAtMeta = const VerificationMeta(
    'closedAt',
  );
  @override
  late final GeneratedColumn<DateTime> closedAt = GeneratedColumn<DateTime>(
    'closed_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _soldBirdsMeta = const VerificationMeta(
    'soldBirds',
  );
  @override
  late final GeneratedColumn<int> soldBirds = GeneratedColumn<int>(
    'sold_birds',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _soldKgMeta = const VerificationMeta('soldKg');
  @override
  late final GeneratedColumn<double> soldKg = GeneratedColumn<double>(
    'sold_kg',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _incomeRialMeta = const VerificationMeta(
    'incomeRial',
  );
  @override
  late final GeneratedColumn<int> incomeRial = GeneratedColumn<int>(
    'income_rial',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    flockId,
    closedAt,
    soldBirds,
    soldKg,
    incomeRial,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'flock_closeouts';
  @override
  VerificationContext validateIntegrity(
    Insertable<FlockCloseout> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('flock_id')) {
      context.handle(
        _flockIdMeta,
        flockId.isAcceptableOrUnknown(data['flock_id']!, _flockIdMeta),
      );
    } else if (isInserting) {
      context.missing(_flockIdMeta);
    }
    if (data.containsKey('closed_at')) {
      context.handle(
        _closedAtMeta,
        closedAt.isAcceptableOrUnknown(data['closed_at']!, _closedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_closedAtMeta);
    }
    if (data.containsKey('sold_birds')) {
      context.handle(
        _soldBirdsMeta,
        soldBirds.isAcceptableOrUnknown(data['sold_birds']!, _soldBirdsMeta),
      );
    } else if (isInserting) {
      context.missing(_soldBirdsMeta);
    }
    if (data.containsKey('sold_kg')) {
      context.handle(
        _soldKgMeta,
        soldKg.isAcceptableOrUnknown(data['sold_kg']!, _soldKgMeta),
      );
    }
    if (data.containsKey('income_rial')) {
      context.handle(
        _incomeRialMeta,
        incomeRial.isAcceptableOrUnknown(data['income_rial']!, _incomeRialMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FlockCloseout map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FlockCloseout(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      flockId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}flock_id'],
      )!,
      closedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}closed_at'],
      )!,
      soldBirds: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sold_birds'],
      )!,
      soldKg: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}sold_kg'],
      ),
      incomeRial: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}income_rial'],
      ),
    );
  }

  @override
  $FlockCloseoutsTable createAlias(String alias) {
    return $FlockCloseoutsTable(attachedDatabase, alias);
  }
}

class FlockCloseout extends DataClass implements Insertable<FlockCloseout> {
  final String id;
  final String flockId;
  final DateTime closedAt;
  final int soldBirds;
  final double? soldKg;
  final int? incomeRial;
  const FlockCloseout({
    required this.id,
    required this.flockId,
    required this.closedAt,
    required this.soldBirds,
    this.soldKg,
    this.incomeRial,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['flock_id'] = Variable<String>(flockId);
    map['closed_at'] = Variable<DateTime>(closedAt);
    map['sold_birds'] = Variable<int>(soldBirds);
    if (!nullToAbsent || soldKg != null) {
      map['sold_kg'] = Variable<double>(soldKg);
    }
    if (!nullToAbsent || incomeRial != null) {
      map['income_rial'] = Variable<int>(incomeRial);
    }
    return map;
  }

  FlockCloseoutsCompanion toCompanion(bool nullToAbsent) {
    return FlockCloseoutsCompanion(
      id: Value(id),
      flockId: Value(flockId),
      closedAt: Value(closedAt),
      soldBirds: Value(soldBirds),
      soldKg: soldKg == null && nullToAbsent
          ? const Value.absent()
          : Value(soldKg),
      incomeRial: incomeRial == null && nullToAbsent
          ? const Value.absent()
          : Value(incomeRial),
    );
  }

  factory FlockCloseout.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FlockCloseout(
      id: serializer.fromJson<String>(json['id']),
      flockId: serializer.fromJson<String>(json['flockId']),
      closedAt: serializer.fromJson<DateTime>(json['closedAt']),
      soldBirds: serializer.fromJson<int>(json['soldBirds']),
      soldKg: serializer.fromJson<double?>(json['soldKg']),
      incomeRial: serializer.fromJson<int?>(json['incomeRial']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'flockId': serializer.toJson<String>(flockId),
      'closedAt': serializer.toJson<DateTime>(closedAt),
      'soldBirds': serializer.toJson<int>(soldBirds),
      'soldKg': serializer.toJson<double?>(soldKg),
      'incomeRial': serializer.toJson<int?>(incomeRial),
    };
  }

  FlockCloseout copyWith({
    String? id,
    String? flockId,
    DateTime? closedAt,
    int? soldBirds,
    Value<double?> soldKg = const Value.absent(),
    Value<int?> incomeRial = const Value.absent(),
  }) => FlockCloseout(
    id: id ?? this.id,
    flockId: flockId ?? this.flockId,
    closedAt: closedAt ?? this.closedAt,
    soldBirds: soldBirds ?? this.soldBirds,
    soldKg: soldKg.present ? soldKg.value : this.soldKg,
    incomeRial: incomeRial.present ? incomeRial.value : this.incomeRial,
  );
  FlockCloseout copyWithCompanion(FlockCloseoutsCompanion data) {
    return FlockCloseout(
      id: data.id.present ? data.id.value : this.id,
      flockId: data.flockId.present ? data.flockId.value : this.flockId,
      closedAt: data.closedAt.present ? data.closedAt.value : this.closedAt,
      soldBirds: data.soldBirds.present ? data.soldBirds.value : this.soldBirds,
      soldKg: data.soldKg.present ? data.soldKg.value : this.soldKg,
      incomeRial: data.incomeRial.present
          ? data.incomeRial.value
          : this.incomeRial,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FlockCloseout(')
          ..write('id: $id, ')
          ..write('flockId: $flockId, ')
          ..write('closedAt: $closedAt, ')
          ..write('soldBirds: $soldBirds, ')
          ..write('soldKg: $soldKg, ')
          ..write('incomeRial: $incomeRial')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, flockId, closedAt, soldBirds, soldKg, incomeRial);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FlockCloseout &&
          other.id == this.id &&
          other.flockId == this.flockId &&
          other.closedAt == this.closedAt &&
          other.soldBirds == this.soldBirds &&
          other.soldKg == this.soldKg &&
          other.incomeRial == this.incomeRial);
}

class FlockCloseoutsCompanion extends UpdateCompanion<FlockCloseout> {
  final Value<String> id;
  final Value<String> flockId;
  final Value<DateTime> closedAt;
  final Value<int> soldBirds;
  final Value<double?> soldKg;
  final Value<int?> incomeRial;
  final Value<int> rowid;
  const FlockCloseoutsCompanion({
    this.id = const Value.absent(),
    this.flockId = const Value.absent(),
    this.closedAt = const Value.absent(),
    this.soldBirds = const Value.absent(),
    this.soldKg = const Value.absent(),
    this.incomeRial = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FlockCloseoutsCompanion.insert({
    required String id,
    required String flockId,
    required DateTime closedAt,
    required int soldBirds,
    this.soldKg = const Value.absent(),
    this.incomeRial = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       flockId = Value(flockId),
       closedAt = Value(closedAt),
       soldBirds = Value(soldBirds);
  static Insertable<FlockCloseout> custom({
    Expression<String>? id,
    Expression<String>? flockId,
    Expression<DateTime>? closedAt,
    Expression<int>? soldBirds,
    Expression<double>? soldKg,
    Expression<int>? incomeRial,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (flockId != null) 'flock_id': flockId,
      if (closedAt != null) 'closed_at': closedAt,
      if (soldBirds != null) 'sold_birds': soldBirds,
      if (soldKg != null) 'sold_kg': soldKg,
      if (incomeRial != null) 'income_rial': incomeRial,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FlockCloseoutsCompanion copyWith({
    Value<String>? id,
    Value<String>? flockId,
    Value<DateTime>? closedAt,
    Value<int>? soldBirds,
    Value<double?>? soldKg,
    Value<int?>? incomeRial,
    Value<int>? rowid,
  }) {
    return FlockCloseoutsCompanion(
      id: id ?? this.id,
      flockId: flockId ?? this.flockId,
      closedAt: closedAt ?? this.closedAt,
      soldBirds: soldBirds ?? this.soldBirds,
      soldKg: soldKg ?? this.soldKg,
      incomeRial: incomeRial ?? this.incomeRial,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (flockId.present) {
      map['flock_id'] = Variable<String>(flockId.value);
    }
    if (closedAt.present) {
      map['closed_at'] = Variable<DateTime>(closedAt.value);
    }
    if (soldBirds.present) {
      map['sold_birds'] = Variable<int>(soldBirds.value);
    }
    if (soldKg.present) {
      map['sold_kg'] = Variable<double>(soldKg.value);
    }
    if (incomeRial.present) {
      map['income_rial'] = Variable<int>(incomeRial.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FlockCloseoutsCompanion(')
          ..write('id: $id, ')
          ..write('flockId: $flockId, ')
          ..write('closedAt: $closedAt, ')
          ..write('soldBirds: $soldBirds, ')
          ..write('soldKg: $soldKg, ')
          ..write('incomeRial: $incomeRial, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CounterpartiesTable extends Counterparties
    with TableInfo<$CounterpartiesTable, Counterparty> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CounterpartiesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _phoneMeta = const VerificationMeta('phone');
  @override
  late final GeneratedColumn<String> phone = GeneratedColumn<String>(
    'phone',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    phone,
    note,
    status,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'counterparties';
  @override
  VerificationContext validateIntegrity(
    Insertable<Counterparty> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('phone')) {
      context.handle(
        _phoneMeta,
        phone.isAcceptableOrUnknown(data['phone']!, _phoneMeta),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Counterparty map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Counterparty(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      phone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}phone'],
      ),
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $CounterpartiesTable createAlias(String alias) {
    return $CounterpartiesTable(attachedDatabase, alias);
  }
}

class Counterparty extends DataClass implements Insertable<Counterparty> {
  final String id;
  final String name;
  final String? phone;
  final String? note;
  final String status;
  final DateTime createdAt;
  final DateTime updatedAt;
  const Counterparty({
    required this.id,
    required this.name,
    this.phone,
    this.note,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || phone != null) {
      map['phone'] = Variable<String>(phone);
    }
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['status'] = Variable<String>(status);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  CounterpartiesCompanion toCompanion(bool nullToAbsent) {
    return CounterpartiesCompanion(
      id: Value(id),
      name: Value(name),
      phone: phone == null && nullToAbsent
          ? const Value.absent()
          : Value(phone),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      status: Value(status),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory Counterparty.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Counterparty(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      phone: serializer.fromJson<String?>(json['phone']),
      note: serializer.fromJson<String?>(json['note']),
      status: serializer.fromJson<String>(json['status']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'phone': serializer.toJson<String?>(phone),
      'note': serializer.toJson<String?>(note),
      'status': serializer.toJson<String>(status),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  Counterparty copyWith({
    String? id,
    String? name,
    Value<String?> phone = const Value.absent(),
    Value<String?> note = const Value.absent(),
    String? status,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => Counterparty(
    id: id ?? this.id,
    name: name ?? this.name,
    phone: phone.present ? phone.value : this.phone,
    note: note.present ? note.value : this.note,
    status: status ?? this.status,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  Counterparty copyWithCompanion(CounterpartiesCompanion data) {
    return Counterparty(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      phone: data.phone.present ? data.phone.value : this.phone,
      note: data.note.present ? data.note.value : this.note,
      status: data.status.present ? data.status.value : this.status,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Counterparty(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('phone: $phone, ')
          ..write('note: $note, ')
          ..write('status: $status, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, name, phone, note, status, createdAt, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Counterparty &&
          other.id == this.id &&
          other.name == this.name &&
          other.phone == this.phone &&
          other.note == this.note &&
          other.status == this.status &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class CounterpartiesCompanion extends UpdateCompanion<Counterparty> {
  final Value<String> id;
  final Value<String> name;
  final Value<String?> phone;
  final Value<String?> note;
  final Value<String> status;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const CounterpartiesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.phone = const Value.absent(),
    this.note = const Value.absent(),
    this.status = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CounterpartiesCompanion.insert({
    required String id,
    required String name,
    this.phone = const Value.absent(),
    this.note = const Value.absent(),
    required String status,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       status = Value(status),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<Counterparty> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? phone,
    Expression<String>? note,
    Expression<String>? status,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (phone != null) 'phone': phone,
      if (note != null) 'note': note,
      if (status != null) 'status': status,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CounterpartiesCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String?>? phone,
    Value<String?>? note,
    Value<String>? status,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return CounterpartiesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      note: note ?? this.note,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (phone.present) {
      map['phone'] = Variable<String>(phone.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CounterpartiesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('phone: $phone, ')
          ..write('note: $note, ')
          ..write('status: $status, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $FinancialEntriesTable extends FinancialEntries
    with TableInfo<$FinancialEntriesTable, FinancialEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FinancialEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _flockIdMeta = const VerificationMeta(
    'flockId',
  );
  @override
  late final GeneratedColumn<String> flockId = GeneratedColumn<String>(
    'flock_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES flocks (id)',
    ),
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta(
    'category',
  );
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountRialMeta = const VerificationMeta(
    'amountRial',
  );
  @override
  late final GeneratedColumn<int> amountRial = GeneratedColumn<int>(
    'amount_rial',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _directionMeta = const VerificationMeta(
    'direction',
  );
  @override
  late final GeneratedColumn<String> direction = GeneratedColumn<String>(
    'direction',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entryDateMeta = const VerificationMeta(
    'entryDate',
  );
  @override
  late final GeneratedColumn<DateTime> entryDate = GeneratedColumn<DateTime>(
    'entry_date',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _paymentMethodMeta = const VerificationMeta(
    'paymentMethod',
  );
  @override
  late final GeneratedColumn<String> paymentMethod = GeneratedColumn<String>(
    'payment_method',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dueDateMeta = const VerificationMeta(
    'dueDate',
  );
  @override
  late final GeneratedColumn<DateTime> dueDate = GeneratedColumn<DateTime>(
    'due_date',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _counterpartyIdMeta = const VerificationMeta(
    'counterpartyId',
  );
  @override
  late final GeneratedColumn<String> counterpartyId = GeneratedColumn<String>(
    'counterparty_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES counterparties (id)',
    ),
  );
  static const VerificationMeta _settlementStateMeta = const VerificationMeta(
    'settlementState',
  );
  @override
  late final GeneratedColumn<String> settlementState = GeneratedColumn<String>(
    'settlement_state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('unreviewed'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    flockId,
    category,
    amountRial,
    direction,
    entryDate,
    paymentMethod,
    dueDate,
    note,
    createdAt,
    counterpartyId,
    settlementState,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'financial_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<FinancialEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('flock_id')) {
      context.handle(
        _flockIdMeta,
        flockId.isAcceptableOrUnknown(data['flock_id']!, _flockIdMeta),
      );
    } else if (isInserting) {
      context.missing(_flockIdMeta);
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryMeta);
    }
    if (data.containsKey('amount_rial')) {
      context.handle(
        _amountRialMeta,
        amountRial.isAcceptableOrUnknown(data['amount_rial']!, _amountRialMeta),
      );
    } else if (isInserting) {
      context.missing(_amountRialMeta);
    }
    if (data.containsKey('direction')) {
      context.handle(
        _directionMeta,
        direction.isAcceptableOrUnknown(data['direction']!, _directionMeta),
      );
    } else if (isInserting) {
      context.missing(_directionMeta);
    }
    if (data.containsKey('entry_date')) {
      context.handle(
        _entryDateMeta,
        entryDate.isAcceptableOrUnknown(data['entry_date']!, _entryDateMeta),
      );
    } else if (isInserting) {
      context.missing(_entryDateMeta);
    }
    if (data.containsKey('payment_method')) {
      context.handle(
        _paymentMethodMeta,
        paymentMethod.isAcceptableOrUnknown(
          data['payment_method']!,
          _paymentMethodMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_paymentMethodMeta);
    }
    if (data.containsKey('due_date')) {
      context.handle(
        _dueDateMeta,
        dueDate.isAcceptableOrUnknown(data['due_date']!, _dueDateMeta),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('counterparty_id')) {
      context.handle(
        _counterpartyIdMeta,
        counterpartyId.isAcceptableOrUnknown(
          data['counterparty_id']!,
          _counterpartyIdMeta,
        ),
      );
    }
    if (data.containsKey('settlement_state')) {
      context.handle(
        _settlementStateMeta,
        settlementState.isAcceptableOrUnknown(
          data['settlement_state']!,
          _settlementStateMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FinancialEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FinancialEntry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      flockId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}flock_id'],
      )!,
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      amountRial: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_rial'],
      )!,
      direction: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}direction'],
      )!,
      entryDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}entry_date'],
      )!,
      paymentMethod: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payment_method'],
      )!,
      dueDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}due_date'],
      ),
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      counterpartyId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}counterparty_id'],
      ),
      settlementState: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}settlement_state'],
      )!,
    );
  }

  @override
  $FinancialEntriesTable createAlias(String alias) {
    return $FinancialEntriesTable(attachedDatabase, alias);
  }
}

class FinancialEntry extends DataClass implements Insertable<FinancialEntry> {
  final String id;
  final String flockId;
  final String category;
  final int amountRial;
  final String direction;
  final DateTime entryDate;
  final String paymentMethod;
  final DateTime? dueDate;
  final String? note;
  final DateTime createdAt;

  /// The other party of a deal (null for an entry without one).
  final String? counterpartyId;

  /// `'unreviewed'` (default: rows of the old data model and any writer that
  /// forgets it) or `'tracked'`. Only tracked entries have a balance.
  final String settlementState;
  const FinancialEntry({
    required this.id,
    required this.flockId,
    required this.category,
    required this.amountRial,
    required this.direction,
    required this.entryDate,
    required this.paymentMethod,
    this.dueDate,
    this.note,
    required this.createdAt,
    this.counterpartyId,
    required this.settlementState,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['flock_id'] = Variable<String>(flockId);
    map['category'] = Variable<String>(category);
    map['amount_rial'] = Variable<int>(amountRial);
    map['direction'] = Variable<String>(direction);
    map['entry_date'] = Variable<DateTime>(entryDate);
    map['payment_method'] = Variable<String>(paymentMethod);
    if (!nullToAbsent || dueDate != null) {
      map['due_date'] = Variable<DateTime>(dueDate);
    }
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    if (!nullToAbsent || counterpartyId != null) {
      map['counterparty_id'] = Variable<String>(counterpartyId);
    }
    map['settlement_state'] = Variable<String>(settlementState);
    return map;
  }

  FinancialEntriesCompanion toCompanion(bool nullToAbsent) {
    return FinancialEntriesCompanion(
      id: Value(id),
      flockId: Value(flockId),
      category: Value(category),
      amountRial: Value(amountRial),
      direction: Value(direction),
      entryDate: Value(entryDate),
      paymentMethod: Value(paymentMethod),
      dueDate: dueDate == null && nullToAbsent
          ? const Value.absent()
          : Value(dueDate),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      createdAt: Value(createdAt),
      counterpartyId: counterpartyId == null && nullToAbsent
          ? const Value.absent()
          : Value(counterpartyId),
      settlementState: Value(settlementState),
    );
  }

  factory FinancialEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FinancialEntry(
      id: serializer.fromJson<String>(json['id']),
      flockId: serializer.fromJson<String>(json['flockId']),
      category: serializer.fromJson<String>(json['category']),
      amountRial: serializer.fromJson<int>(json['amountRial']),
      direction: serializer.fromJson<String>(json['direction']),
      entryDate: serializer.fromJson<DateTime>(json['entryDate']),
      paymentMethod: serializer.fromJson<String>(json['paymentMethod']),
      dueDate: serializer.fromJson<DateTime?>(json['dueDate']),
      note: serializer.fromJson<String?>(json['note']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      counterpartyId: serializer.fromJson<String?>(json['counterpartyId']),
      settlementState: serializer.fromJson<String>(json['settlementState']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'flockId': serializer.toJson<String>(flockId),
      'category': serializer.toJson<String>(category),
      'amountRial': serializer.toJson<int>(amountRial),
      'direction': serializer.toJson<String>(direction),
      'entryDate': serializer.toJson<DateTime>(entryDate),
      'paymentMethod': serializer.toJson<String>(paymentMethod),
      'dueDate': serializer.toJson<DateTime?>(dueDate),
      'note': serializer.toJson<String?>(note),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'counterpartyId': serializer.toJson<String?>(counterpartyId),
      'settlementState': serializer.toJson<String>(settlementState),
    };
  }

  FinancialEntry copyWith({
    String? id,
    String? flockId,
    String? category,
    int? amountRial,
    String? direction,
    DateTime? entryDate,
    String? paymentMethod,
    Value<DateTime?> dueDate = const Value.absent(),
    Value<String?> note = const Value.absent(),
    DateTime? createdAt,
    Value<String?> counterpartyId = const Value.absent(),
    String? settlementState,
  }) => FinancialEntry(
    id: id ?? this.id,
    flockId: flockId ?? this.flockId,
    category: category ?? this.category,
    amountRial: amountRial ?? this.amountRial,
    direction: direction ?? this.direction,
    entryDate: entryDate ?? this.entryDate,
    paymentMethod: paymentMethod ?? this.paymentMethod,
    dueDate: dueDate.present ? dueDate.value : this.dueDate,
    note: note.present ? note.value : this.note,
    createdAt: createdAt ?? this.createdAt,
    counterpartyId: counterpartyId.present
        ? counterpartyId.value
        : this.counterpartyId,
    settlementState: settlementState ?? this.settlementState,
  );
  FinancialEntry copyWithCompanion(FinancialEntriesCompanion data) {
    return FinancialEntry(
      id: data.id.present ? data.id.value : this.id,
      flockId: data.flockId.present ? data.flockId.value : this.flockId,
      category: data.category.present ? data.category.value : this.category,
      amountRial: data.amountRial.present
          ? data.amountRial.value
          : this.amountRial,
      direction: data.direction.present ? data.direction.value : this.direction,
      entryDate: data.entryDate.present ? data.entryDate.value : this.entryDate,
      paymentMethod: data.paymentMethod.present
          ? data.paymentMethod.value
          : this.paymentMethod,
      dueDate: data.dueDate.present ? data.dueDate.value : this.dueDate,
      note: data.note.present ? data.note.value : this.note,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      counterpartyId: data.counterpartyId.present
          ? data.counterpartyId.value
          : this.counterpartyId,
      settlementState: data.settlementState.present
          ? data.settlementState.value
          : this.settlementState,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FinancialEntry(')
          ..write('id: $id, ')
          ..write('flockId: $flockId, ')
          ..write('category: $category, ')
          ..write('amountRial: $amountRial, ')
          ..write('direction: $direction, ')
          ..write('entryDate: $entryDate, ')
          ..write('paymentMethod: $paymentMethod, ')
          ..write('dueDate: $dueDate, ')
          ..write('note: $note, ')
          ..write('createdAt: $createdAt, ')
          ..write('counterpartyId: $counterpartyId, ')
          ..write('settlementState: $settlementState')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    flockId,
    category,
    amountRial,
    direction,
    entryDate,
    paymentMethod,
    dueDate,
    note,
    createdAt,
    counterpartyId,
    settlementState,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FinancialEntry &&
          other.id == this.id &&
          other.flockId == this.flockId &&
          other.category == this.category &&
          other.amountRial == this.amountRial &&
          other.direction == this.direction &&
          other.entryDate == this.entryDate &&
          other.paymentMethod == this.paymentMethod &&
          other.dueDate == this.dueDate &&
          other.note == this.note &&
          other.createdAt == this.createdAt &&
          other.counterpartyId == this.counterpartyId &&
          other.settlementState == this.settlementState);
}

class FinancialEntriesCompanion extends UpdateCompanion<FinancialEntry> {
  final Value<String> id;
  final Value<String> flockId;
  final Value<String> category;
  final Value<int> amountRial;
  final Value<String> direction;
  final Value<DateTime> entryDate;
  final Value<String> paymentMethod;
  final Value<DateTime?> dueDate;
  final Value<String?> note;
  final Value<DateTime> createdAt;
  final Value<String?> counterpartyId;
  final Value<String> settlementState;
  final Value<int> rowid;
  const FinancialEntriesCompanion({
    this.id = const Value.absent(),
    this.flockId = const Value.absent(),
    this.category = const Value.absent(),
    this.amountRial = const Value.absent(),
    this.direction = const Value.absent(),
    this.entryDate = const Value.absent(),
    this.paymentMethod = const Value.absent(),
    this.dueDate = const Value.absent(),
    this.note = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.counterpartyId = const Value.absent(),
    this.settlementState = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FinancialEntriesCompanion.insert({
    required String id,
    required String flockId,
    required String category,
    required int amountRial,
    required String direction,
    required DateTime entryDate,
    required String paymentMethod,
    this.dueDate = const Value.absent(),
    this.note = const Value.absent(),
    required DateTime createdAt,
    this.counterpartyId = const Value.absent(),
    this.settlementState = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       flockId = Value(flockId),
       category = Value(category),
       amountRial = Value(amountRial),
       direction = Value(direction),
       entryDate = Value(entryDate),
       paymentMethod = Value(paymentMethod),
       createdAt = Value(createdAt);
  static Insertable<FinancialEntry> custom({
    Expression<String>? id,
    Expression<String>? flockId,
    Expression<String>? category,
    Expression<int>? amountRial,
    Expression<String>? direction,
    Expression<DateTime>? entryDate,
    Expression<String>? paymentMethod,
    Expression<DateTime>? dueDate,
    Expression<String>? note,
    Expression<DateTime>? createdAt,
    Expression<String>? counterpartyId,
    Expression<String>? settlementState,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (flockId != null) 'flock_id': flockId,
      if (category != null) 'category': category,
      if (amountRial != null) 'amount_rial': amountRial,
      if (direction != null) 'direction': direction,
      if (entryDate != null) 'entry_date': entryDate,
      if (paymentMethod != null) 'payment_method': paymentMethod,
      if (dueDate != null) 'due_date': dueDate,
      if (note != null) 'note': note,
      if (createdAt != null) 'created_at': createdAt,
      if (counterpartyId != null) 'counterparty_id': counterpartyId,
      if (settlementState != null) 'settlement_state': settlementState,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FinancialEntriesCompanion copyWith({
    Value<String>? id,
    Value<String>? flockId,
    Value<String>? category,
    Value<int>? amountRial,
    Value<String>? direction,
    Value<DateTime>? entryDate,
    Value<String>? paymentMethod,
    Value<DateTime?>? dueDate,
    Value<String?>? note,
    Value<DateTime>? createdAt,
    Value<String?>? counterpartyId,
    Value<String>? settlementState,
    Value<int>? rowid,
  }) {
    return FinancialEntriesCompanion(
      id: id ?? this.id,
      flockId: flockId ?? this.flockId,
      category: category ?? this.category,
      amountRial: amountRial ?? this.amountRial,
      direction: direction ?? this.direction,
      entryDate: entryDate ?? this.entryDate,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      dueDate: dueDate ?? this.dueDate,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
      counterpartyId: counterpartyId ?? this.counterpartyId,
      settlementState: settlementState ?? this.settlementState,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (flockId.present) {
      map['flock_id'] = Variable<String>(flockId.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (amountRial.present) {
      map['amount_rial'] = Variable<int>(amountRial.value);
    }
    if (direction.present) {
      map['direction'] = Variable<String>(direction.value);
    }
    if (entryDate.present) {
      map['entry_date'] = Variable<DateTime>(entryDate.value);
    }
    if (paymentMethod.present) {
      map['payment_method'] = Variable<String>(paymentMethod.value);
    }
    if (dueDate.present) {
      map['due_date'] = Variable<DateTime>(dueDate.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (counterpartyId.present) {
      map['counterparty_id'] = Variable<String>(counterpartyId.value);
    }
    if (settlementState.present) {
      map['settlement_state'] = Variable<String>(settlementState.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FinancialEntriesCompanion(')
          ..write('id: $id, ')
          ..write('flockId: $flockId, ')
          ..write('category: $category, ')
          ..write('amountRial: $amountRial, ')
          ..write('direction: $direction, ')
          ..write('entryDate: $entryDate, ')
          ..write('paymentMethod: $paymentMethod, ')
          ..write('dueDate: $dueDate, ')
          ..write('note: $note, ')
          ..write('createdAt: $createdAt, ')
          ..write('counterpartyId: $counterpartyId, ')
          ..write('settlementState: $settlementState, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $FlockSalesTable extends FlockSales
    with TableInfo<$FlockSalesTable, FlockSale> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FlockSalesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _flockIdMeta = const VerificationMeta(
    'flockId',
  );
  @override
  late final GeneratedColumn<String> flockId = GeneratedColumn<String>(
    'flock_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES flocks (id)',
    ),
  );
  static const VerificationMeta _saleDateMeta = const VerificationMeta(
    'saleDate',
  );
  @override
  late final GeneratedColumn<DateTime> saleDate = GeneratedColumn<DateTime>(
    'sale_date',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _birdsMeta = const VerificationMeta('birds');
  @override
  late final GeneratedColumn<int> birds = GeneratedColumn<int>(
    'birds',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _totalWeightKgMeta = const VerificationMeta(
    'totalWeightKg',
  );
  @override
  late final GeneratedColumn<double> totalWeightKg = GeneratedColumn<double>(
    'total_weight_kg',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _totalAmountRialMeta = const VerificationMeta(
    'totalAmountRial',
  );
  @override
  late final GeneratedColumn<int> totalAmountRial = GeneratedColumn<int>(
    'total_amount_rial',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _financialEntryIdMeta = const VerificationMeta(
    'financialEntryId',
  );
  @override
  late final GeneratedColumn<String> financialEntryId = GeneratedColumn<String>(
    'financial_entry_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES financial_entries (id)',
    ),
  );
  static const VerificationMeta _entryAdoptedMeta = const VerificationMeta(
    'entryAdopted',
  );
  @override
  late final GeneratedColumn<bool> entryAdopted = GeneratedColumn<bool>(
    'entry_adopted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("entry_adopted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    flockId,
    saleDate,
    birds,
    totalWeightKg,
    totalAmountRial,
    financialEntryId,
    entryAdopted,
    note,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'flock_sales';
  @override
  VerificationContext validateIntegrity(
    Insertable<FlockSale> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('flock_id')) {
      context.handle(
        _flockIdMeta,
        flockId.isAcceptableOrUnknown(data['flock_id']!, _flockIdMeta),
      );
    } else if (isInserting) {
      context.missing(_flockIdMeta);
    }
    if (data.containsKey('sale_date')) {
      context.handle(
        _saleDateMeta,
        saleDate.isAcceptableOrUnknown(data['sale_date']!, _saleDateMeta),
      );
    } else if (isInserting) {
      context.missing(_saleDateMeta);
    }
    if (data.containsKey('birds')) {
      context.handle(
        _birdsMeta,
        birds.isAcceptableOrUnknown(data['birds']!, _birdsMeta),
      );
    } else if (isInserting) {
      context.missing(_birdsMeta);
    }
    if (data.containsKey('total_weight_kg')) {
      context.handle(
        _totalWeightKgMeta,
        totalWeightKg.isAcceptableOrUnknown(
          data['total_weight_kg']!,
          _totalWeightKgMeta,
        ),
      );
    }
    if (data.containsKey('total_amount_rial')) {
      context.handle(
        _totalAmountRialMeta,
        totalAmountRial.isAcceptableOrUnknown(
          data['total_amount_rial']!,
          _totalAmountRialMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_totalAmountRialMeta);
    }
    if (data.containsKey('financial_entry_id')) {
      context.handle(
        _financialEntryIdMeta,
        financialEntryId.isAcceptableOrUnknown(
          data['financial_entry_id']!,
          _financialEntryIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_financialEntryIdMeta);
    }
    if (data.containsKey('entry_adopted')) {
      context.handle(
        _entryAdoptedMeta,
        entryAdopted.isAcceptableOrUnknown(
          data['entry_adopted']!,
          _entryAdoptedMeta,
        ),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {financialEntryId},
  ];
  @override
  FlockSale map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FlockSale(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      flockId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}flock_id'],
      )!,
      saleDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}sale_date'],
      )!,
      birds: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}birds'],
      )!,
      totalWeightKg: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}total_weight_kg'],
      ),
      totalAmountRial: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_amount_rial'],
      )!,
      financialEntryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}financial_entry_id'],
      )!,
      entryAdopted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}entry_adopted'],
      )!,
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $FlockSalesTable createAlias(String alias) {
    return $FlockSalesTable(attachedDatabase, alias);
  }
}

class FlockSale extends DataClass implements Insertable<FlockSale> {
  final String id;
  final String flockId;
  final DateTime saleDate;
  final int birds;
  final double? totalWeightKg;
  final int totalAmountRial;
  final String financialEntryId;
  final bool entryAdopted;
  final String? note;
  final DateTime createdAt;
  final DateTime updatedAt;
  const FlockSale({
    required this.id,
    required this.flockId,
    required this.saleDate,
    required this.birds,
    this.totalWeightKg,
    required this.totalAmountRial,
    required this.financialEntryId,
    required this.entryAdopted,
    this.note,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['flock_id'] = Variable<String>(flockId);
    map['sale_date'] = Variable<DateTime>(saleDate);
    map['birds'] = Variable<int>(birds);
    if (!nullToAbsent || totalWeightKg != null) {
      map['total_weight_kg'] = Variable<double>(totalWeightKg);
    }
    map['total_amount_rial'] = Variable<int>(totalAmountRial);
    map['financial_entry_id'] = Variable<String>(financialEntryId);
    map['entry_adopted'] = Variable<bool>(entryAdopted);
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  FlockSalesCompanion toCompanion(bool nullToAbsent) {
    return FlockSalesCompanion(
      id: Value(id),
      flockId: Value(flockId),
      saleDate: Value(saleDate),
      birds: Value(birds),
      totalWeightKg: totalWeightKg == null && nullToAbsent
          ? const Value.absent()
          : Value(totalWeightKg),
      totalAmountRial: Value(totalAmountRial),
      financialEntryId: Value(financialEntryId),
      entryAdopted: Value(entryAdopted),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory FlockSale.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FlockSale(
      id: serializer.fromJson<String>(json['id']),
      flockId: serializer.fromJson<String>(json['flockId']),
      saleDate: serializer.fromJson<DateTime>(json['saleDate']),
      birds: serializer.fromJson<int>(json['birds']),
      totalWeightKg: serializer.fromJson<double?>(json['totalWeightKg']),
      totalAmountRial: serializer.fromJson<int>(json['totalAmountRial']),
      financialEntryId: serializer.fromJson<String>(json['financialEntryId']),
      entryAdopted: serializer.fromJson<bool>(json['entryAdopted']),
      note: serializer.fromJson<String?>(json['note']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'flockId': serializer.toJson<String>(flockId),
      'saleDate': serializer.toJson<DateTime>(saleDate),
      'birds': serializer.toJson<int>(birds),
      'totalWeightKg': serializer.toJson<double?>(totalWeightKg),
      'totalAmountRial': serializer.toJson<int>(totalAmountRial),
      'financialEntryId': serializer.toJson<String>(financialEntryId),
      'entryAdopted': serializer.toJson<bool>(entryAdopted),
      'note': serializer.toJson<String?>(note),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  FlockSale copyWith({
    String? id,
    String? flockId,
    DateTime? saleDate,
    int? birds,
    Value<double?> totalWeightKg = const Value.absent(),
    int? totalAmountRial,
    String? financialEntryId,
    bool? entryAdopted,
    Value<String?> note = const Value.absent(),
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => FlockSale(
    id: id ?? this.id,
    flockId: flockId ?? this.flockId,
    saleDate: saleDate ?? this.saleDate,
    birds: birds ?? this.birds,
    totalWeightKg: totalWeightKg.present
        ? totalWeightKg.value
        : this.totalWeightKg,
    totalAmountRial: totalAmountRial ?? this.totalAmountRial,
    financialEntryId: financialEntryId ?? this.financialEntryId,
    entryAdopted: entryAdopted ?? this.entryAdopted,
    note: note.present ? note.value : this.note,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  FlockSale copyWithCompanion(FlockSalesCompanion data) {
    return FlockSale(
      id: data.id.present ? data.id.value : this.id,
      flockId: data.flockId.present ? data.flockId.value : this.flockId,
      saleDate: data.saleDate.present ? data.saleDate.value : this.saleDate,
      birds: data.birds.present ? data.birds.value : this.birds,
      totalWeightKg: data.totalWeightKg.present
          ? data.totalWeightKg.value
          : this.totalWeightKg,
      totalAmountRial: data.totalAmountRial.present
          ? data.totalAmountRial.value
          : this.totalAmountRial,
      financialEntryId: data.financialEntryId.present
          ? data.financialEntryId.value
          : this.financialEntryId,
      entryAdopted: data.entryAdopted.present
          ? data.entryAdopted.value
          : this.entryAdopted,
      note: data.note.present ? data.note.value : this.note,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FlockSale(')
          ..write('id: $id, ')
          ..write('flockId: $flockId, ')
          ..write('saleDate: $saleDate, ')
          ..write('birds: $birds, ')
          ..write('totalWeightKg: $totalWeightKg, ')
          ..write('totalAmountRial: $totalAmountRial, ')
          ..write('financialEntryId: $financialEntryId, ')
          ..write('entryAdopted: $entryAdopted, ')
          ..write('note: $note, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    flockId,
    saleDate,
    birds,
    totalWeightKg,
    totalAmountRial,
    financialEntryId,
    entryAdopted,
    note,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FlockSale &&
          other.id == this.id &&
          other.flockId == this.flockId &&
          other.saleDate == this.saleDate &&
          other.birds == this.birds &&
          other.totalWeightKg == this.totalWeightKg &&
          other.totalAmountRial == this.totalAmountRial &&
          other.financialEntryId == this.financialEntryId &&
          other.entryAdopted == this.entryAdopted &&
          other.note == this.note &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class FlockSalesCompanion extends UpdateCompanion<FlockSale> {
  final Value<String> id;
  final Value<String> flockId;
  final Value<DateTime> saleDate;
  final Value<int> birds;
  final Value<double?> totalWeightKg;
  final Value<int> totalAmountRial;
  final Value<String> financialEntryId;
  final Value<bool> entryAdopted;
  final Value<String?> note;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const FlockSalesCompanion({
    this.id = const Value.absent(),
    this.flockId = const Value.absent(),
    this.saleDate = const Value.absent(),
    this.birds = const Value.absent(),
    this.totalWeightKg = const Value.absent(),
    this.totalAmountRial = const Value.absent(),
    this.financialEntryId = const Value.absent(),
    this.entryAdopted = const Value.absent(),
    this.note = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FlockSalesCompanion.insert({
    required String id,
    required String flockId,
    required DateTime saleDate,
    required int birds,
    this.totalWeightKg = const Value.absent(),
    required int totalAmountRial,
    required String financialEntryId,
    this.entryAdopted = const Value.absent(),
    this.note = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       flockId = Value(flockId),
       saleDate = Value(saleDate),
       birds = Value(birds),
       totalAmountRial = Value(totalAmountRial),
       financialEntryId = Value(financialEntryId),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<FlockSale> custom({
    Expression<String>? id,
    Expression<String>? flockId,
    Expression<DateTime>? saleDate,
    Expression<int>? birds,
    Expression<double>? totalWeightKg,
    Expression<int>? totalAmountRial,
    Expression<String>? financialEntryId,
    Expression<bool>? entryAdopted,
    Expression<String>? note,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (flockId != null) 'flock_id': flockId,
      if (saleDate != null) 'sale_date': saleDate,
      if (birds != null) 'birds': birds,
      if (totalWeightKg != null) 'total_weight_kg': totalWeightKg,
      if (totalAmountRial != null) 'total_amount_rial': totalAmountRial,
      if (financialEntryId != null) 'financial_entry_id': financialEntryId,
      if (entryAdopted != null) 'entry_adopted': entryAdopted,
      if (note != null) 'note': note,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FlockSalesCompanion copyWith({
    Value<String>? id,
    Value<String>? flockId,
    Value<DateTime>? saleDate,
    Value<int>? birds,
    Value<double?>? totalWeightKg,
    Value<int>? totalAmountRial,
    Value<String>? financialEntryId,
    Value<bool>? entryAdopted,
    Value<String?>? note,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return FlockSalesCompanion(
      id: id ?? this.id,
      flockId: flockId ?? this.flockId,
      saleDate: saleDate ?? this.saleDate,
      birds: birds ?? this.birds,
      totalWeightKg: totalWeightKg ?? this.totalWeightKg,
      totalAmountRial: totalAmountRial ?? this.totalAmountRial,
      financialEntryId: financialEntryId ?? this.financialEntryId,
      entryAdopted: entryAdopted ?? this.entryAdopted,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (flockId.present) {
      map['flock_id'] = Variable<String>(flockId.value);
    }
    if (saleDate.present) {
      map['sale_date'] = Variable<DateTime>(saleDate.value);
    }
    if (birds.present) {
      map['birds'] = Variable<int>(birds.value);
    }
    if (totalWeightKg.present) {
      map['total_weight_kg'] = Variable<double>(totalWeightKg.value);
    }
    if (totalAmountRial.present) {
      map['total_amount_rial'] = Variable<int>(totalAmountRial.value);
    }
    if (financialEntryId.present) {
      map['financial_entry_id'] = Variable<String>(financialEntryId.value);
    }
    if (entryAdopted.present) {
      map['entry_adopted'] = Variable<bool>(entryAdopted.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FlockSalesCompanion(')
          ..write('id: $id, ')
          ..write('flockId: $flockId, ')
          ..write('saleDate: $saleDate, ')
          ..write('birds: $birds, ')
          ..write('totalWeightKg: $totalWeightKg, ')
          ..write('totalAmountRial: $totalAmountRial, ')
          ..write('financialEntryId: $financialEntryId, ')
          ..write('entryAdopted: $entryAdopted, ')
          ..write('note: $note, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SettlementsTable extends Settlements
    with TableInfo<$SettlementsTable, Settlement> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SettlementsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _directionMeta = const VerificationMeta(
    'direction',
  );
  @override
  late final GeneratedColumn<String> direction = GeneratedColumn<String>(
    'direction',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _counterpartyIdMeta = const VerificationMeta(
    'counterpartyId',
  );
  @override
  late final GeneratedColumn<String> counterpartyId = GeneratedColumn<String>(
    'counterparty_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES counterparties (id)',
    ),
  );
  static const VerificationMeta _settledOnMeta = const VerificationMeta(
    'settledOn',
  );
  @override
  late final GeneratedColumn<DateTime> settledOn = GeneratedColumn<DateTime>(
    'settled_on',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountRialMeta = const VerificationMeta(
    'amountRial',
  );
  @override
  late final GeneratedColumn<int> amountRial = GeneratedColumn<int>(
    'amount_rial',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _methodMeta = const VerificationMeta('method');
  @override
  late final GeneratedColumn<String> method = GeneratedColumn<String>(
    'method',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _originEntryIdMeta = const VerificationMeta(
    'originEntryId',
  );
  @override
  late final GeneratedColumn<String> originEntryId = GeneratedColumn<String>(
    'origin_entry_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES financial_entries (id)',
    ),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    direction,
    counterpartyId,
    settledOn,
    amountRial,
    method,
    note,
    originEntryId,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'settlements';
  @override
  VerificationContext validateIntegrity(
    Insertable<Settlement> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('direction')) {
      context.handle(
        _directionMeta,
        direction.isAcceptableOrUnknown(data['direction']!, _directionMeta),
      );
    } else if (isInserting) {
      context.missing(_directionMeta);
    }
    if (data.containsKey('counterparty_id')) {
      context.handle(
        _counterpartyIdMeta,
        counterpartyId.isAcceptableOrUnknown(
          data['counterparty_id']!,
          _counterpartyIdMeta,
        ),
      );
    }
    if (data.containsKey('settled_on')) {
      context.handle(
        _settledOnMeta,
        settledOn.isAcceptableOrUnknown(data['settled_on']!, _settledOnMeta),
      );
    } else if (isInserting) {
      context.missing(_settledOnMeta);
    }
    if (data.containsKey('amount_rial')) {
      context.handle(
        _amountRialMeta,
        amountRial.isAcceptableOrUnknown(data['amount_rial']!, _amountRialMeta),
      );
    } else if (isInserting) {
      context.missing(_amountRialMeta);
    }
    if (data.containsKey('method')) {
      context.handle(
        _methodMeta,
        method.isAcceptableOrUnknown(data['method']!, _methodMeta),
      );
    } else if (isInserting) {
      context.missing(_methodMeta);
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('origin_entry_id')) {
      context.handle(
        _originEntryIdMeta,
        originEntryId.isAcceptableOrUnknown(
          data['origin_entry_id']!,
          _originEntryIdMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Settlement map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Settlement(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      direction: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}direction'],
      )!,
      counterpartyId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}counterparty_id'],
      ),
      settledOn: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}settled_on'],
      )!,
      amountRial: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_rial'],
      )!,
      method: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}method'],
      )!,
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      originEntryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}origin_entry_id'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $SettlementsTable createAlias(String alias) {
    return $SettlementsTable(attachedDatabase, alias);
  }
}

class Settlement extends DataClass implements Insertable<Settlement> {
  final String id;

  /// `'receipt'` or `'payment'`.
  final String direction;
  final String? counterpartyId;
  final DateTime settledOn;
  final int amountRial;

  /// `'cash'`, `'transfer'`, `'check'` or `'other'`.
  final String method;
  final String? note;
  final String? originEntryId;
  final DateTime createdAt;
  final DateTime updatedAt;
  const Settlement({
    required this.id,
    required this.direction,
    this.counterpartyId,
    required this.settledOn,
    required this.amountRial,
    required this.method,
    this.note,
    this.originEntryId,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['direction'] = Variable<String>(direction);
    if (!nullToAbsent || counterpartyId != null) {
      map['counterparty_id'] = Variable<String>(counterpartyId);
    }
    map['settled_on'] = Variable<DateTime>(settledOn);
    map['amount_rial'] = Variable<int>(amountRial);
    map['method'] = Variable<String>(method);
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    if (!nullToAbsent || originEntryId != null) {
      map['origin_entry_id'] = Variable<String>(originEntryId);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  SettlementsCompanion toCompanion(bool nullToAbsent) {
    return SettlementsCompanion(
      id: Value(id),
      direction: Value(direction),
      counterpartyId: counterpartyId == null && nullToAbsent
          ? const Value.absent()
          : Value(counterpartyId),
      settledOn: Value(settledOn),
      amountRial: Value(amountRial),
      method: Value(method),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      originEntryId: originEntryId == null && nullToAbsent
          ? const Value.absent()
          : Value(originEntryId),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory Settlement.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Settlement(
      id: serializer.fromJson<String>(json['id']),
      direction: serializer.fromJson<String>(json['direction']),
      counterpartyId: serializer.fromJson<String?>(json['counterpartyId']),
      settledOn: serializer.fromJson<DateTime>(json['settledOn']),
      amountRial: serializer.fromJson<int>(json['amountRial']),
      method: serializer.fromJson<String>(json['method']),
      note: serializer.fromJson<String?>(json['note']),
      originEntryId: serializer.fromJson<String?>(json['originEntryId']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'direction': serializer.toJson<String>(direction),
      'counterpartyId': serializer.toJson<String?>(counterpartyId),
      'settledOn': serializer.toJson<DateTime>(settledOn),
      'amountRial': serializer.toJson<int>(amountRial),
      'method': serializer.toJson<String>(method),
      'note': serializer.toJson<String?>(note),
      'originEntryId': serializer.toJson<String?>(originEntryId),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  Settlement copyWith({
    String? id,
    String? direction,
    Value<String?> counterpartyId = const Value.absent(),
    DateTime? settledOn,
    int? amountRial,
    String? method,
    Value<String?> note = const Value.absent(),
    Value<String?> originEntryId = const Value.absent(),
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => Settlement(
    id: id ?? this.id,
    direction: direction ?? this.direction,
    counterpartyId: counterpartyId.present
        ? counterpartyId.value
        : this.counterpartyId,
    settledOn: settledOn ?? this.settledOn,
    amountRial: amountRial ?? this.amountRial,
    method: method ?? this.method,
    note: note.present ? note.value : this.note,
    originEntryId: originEntryId.present
        ? originEntryId.value
        : this.originEntryId,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  Settlement copyWithCompanion(SettlementsCompanion data) {
    return Settlement(
      id: data.id.present ? data.id.value : this.id,
      direction: data.direction.present ? data.direction.value : this.direction,
      counterpartyId: data.counterpartyId.present
          ? data.counterpartyId.value
          : this.counterpartyId,
      settledOn: data.settledOn.present ? data.settledOn.value : this.settledOn,
      amountRial: data.amountRial.present
          ? data.amountRial.value
          : this.amountRial,
      method: data.method.present ? data.method.value : this.method,
      note: data.note.present ? data.note.value : this.note,
      originEntryId: data.originEntryId.present
          ? data.originEntryId.value
          : this.originEntryId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Settlement(')
          ..write('id: $id, ')
          ..write('direction: $direction, ')
          ..write('counterpartyId: $counterpartyId, ')
          ..write('settledOn: $settledOn, ')
          ..write('amountRial: $amountRial, ')
          ..write('method: $method, ')
          ..write('note: $note, ')
          ..write('originEntryId: $originEntryId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    direction,
    counterpartyId,
    settledOn,
    amountRial,
    method,
    note,
    originEntryId,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Settlement &&
          other.id == this.id &&
          other.direction == this.direction &&
          other.counterpartyId == this.counterpartyId &&
          other.settledOn == this.settledOn &&
          other.amountRial == this.amountRial &&
          other.method == this.method &&
          other.note == this.note &&
          other.originEntryId == this.originEntryId &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class SettlementsCompanion extends UpdateCompanion<Settlement> {
  final Value<String> id;
  final Value<String> direction;
  final Value<String?> counterpartyId;
  final Value<DateTime> settledOn;
  final Value<int> amountRial;
  final Value<String> method;
  final Value<String?> note;
  final Value<String?> originEntryId;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const SettlementsCompanion({
    this.id = const Value.absent(),
    this.direction = const Value.absent(),
    this.counterpartyId = const Value.absent(),
    this.settledOn = const Value.absent(),
    this.amountRial = const Value.absent(),
    this.method = const Value.absent(),
    this.note = const Value.absent(),
    this.originEntryId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SettlementsCompanion.insert({
    required String id,
    required String direction,
    this.counterpartyId = const Value.absent(),
    required DateTime settledOn,
    required int amountRial,
    required String method,
    this.note = const Value.absent(),
    this.originEntryId = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       direction = Value(direction),
       settledOn = Value(settledOn),
       amountRial = Value(amountRial),
       method = Value(method),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<Settlement> custom({
    Expression<String>? id,
    Expression<String>? direction,
    Expression<String>? counterpartyId,
    Expression<DateTime>? settledOn,
    Expression<int>? amountRial,
    Expression<String>? method,
    Expression<String>? note,
    Expression<String>? originEntryId,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (direction != null) 'direction': direction,
      if (counterpartyId != null) 'counterparty_id': counterpartyId,
      if (settledOn != null) 'settled_on': settledOn,
      if (amountRial != null) 'amount_rial': amountRial,
      if (method != null) 'method': method,
      if (note != null) 'note': note,
      if (originEntryId != null) 'origin_entry_id': originEntryId,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SettlementsCompanion copyWith({
    Value<String>? id,
    Value<String>? direction,
    Value<String?>? counterpartyId,
    Value<DateTime>? settledOn,
    Value<int>? amountRial,
    Value<String>? method,
    Value<String?>? note,
    Value<String?>? originEntryId,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return SettlementsCompanion(
      id: id ?? this.id,
      direction: direction ?? this.direction,
      counterpartyId: counterpartyId ?? this.counterpartyId,
      settledOn: settledOn ?? this.settledOn,
      amountRial: amountRial ?? this.amountRial,
      method: method ?? this.method,
      note: note ?? this.note,
      originEntryId: originEntryId ?? this.originEntryId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (direction.present) {
      map['direction'] = Variable<String>(direction.value);
    }
    if (counterpartyId.present) {
      map['counterparty_id'] = Variable<String>(counterpartyId.value);
    }
    if (settledOn.present) {
      map['settled_on'] = Variable<DateTime>(settledOn.value);
    }
    if (amountRial.present) {
      map['amount_rial'] = Variable<int>(amountRial.value);
    }
    if (method.present) {
      map['method'] = Variable<String>(method.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (originEntryId.present) {
      map['origin_entry_id'] = Variable<String>(originEntryId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SettlementsCompanion(')
          ..write('id: $id, ')
          ..write('direction: $direction, ')
          ..write('counterpartyId: $counterpartyId, ')
          ..write('settledOn: $settledOn, ')
          ..write('amountRial: $amountRial, ')
          ..write('method: $method, ')
          ..write('note: $note, ')
          ..write('originEntryId: $originEntryId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SettlementAllocationsTable extends SettlementAllocations
    with TableInfo<$SettlementAllocationsTable, SettlementAllocation> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SettlementAllocationsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _settlementIdMeta = const VerificationMeta(
    'settlementId',
  );
  @override
  late final GeneratedColumn<String> settlementId = GeneratedColumn<String>(
    'settlement_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES settlements (id)',
    ),
  );
  static const VerificationMeta _financialEntryIdMeta = const VerificationMeta(
    'financialEntryId',
  );
  @override
  late final GeneratedColumn<String> financialEntryId = GeneratedColumn<String>(
    'financial_entry_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES financial_entries (id)',
    ),
  );
  static const VerificationMeta _amountRialMeta = const VerificationMeta(
    'amountRial',
  );
  @override
  late final GeneratedColumn<int> amountRial = GeneratedColumn<int>(
    'amount_rial',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    settlementId,
    financialEntryId,
    amountRial,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'settlement_allocations';
  @override
  VerificationContext validateIntegrity(
    Insertable<SettlementAllocation> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('settlement_id')) {
      context.handle(
        _settlementIdMeta,
        settlementId.isAcceptableOrUnknown(
          data['settlement_id']!,
          _settlementIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_settlementIdMeta);
    }
    if (data.containsKey('financial_entry_id')) {
      context.handle(
        _financialEntryIdMeta,
        financialEntryId.isAcceptableOrUnknown(
          data['financial_entry_id']!,
          _financialEntryIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_financialEntryIdMeta);
    }
    if (data.containsKey('amount_rial')) {
      context.handle(
        _amountRialMeta,
        amountRial.isAcceptableOrUnknown(data['amount_rial']!, _amountRialMeta),
      );
    } else if (isInserting) {
      context.missing(_amountRialMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {settlementId, financialEntryId},
  ];
  @override
  SettlementAllocation map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SettlementAllocation(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      settlementId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}settlement_id'],
      )!,
      financialEntryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}financial_entry_id'],
      )!,
      amountRial: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_rial'],
      )!,
    );
  }

  @override
  $SettlementAllocationsTable createAlias(String alias) {
    return $SettlementAllocationsTable(attachedDatabase, alias);
  }
}

class SettlementAllocation extends DataClass
    implements Insertable<SettlementAllocation> {
  final String id;
  final String settlementId;
  final String financialEntryId;
  final int amountRial;
  const SettlementAllocation({
    required this.id,
    required this.settlementId,
    required this.financialEntryId,
    required this.amountRial,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['settlement_id'] = Variable<String>(settlementId);
    map['financial_entry_id'] = Variable<String>(financialEntryId);
    map['amount_rial'] = Variable<int>(amountRial);
    return map;
  }

  SettlementAllocationsCompanion toCompanion(bool nullToAbsent) {
    return SettlementAllocationsCompanion(
      id: Value(id),
      settlementId: Value(settlementId),
      financialEntryId: Value(financialEntryId),
      amountRial: Value(amountRial),
    );
  }

  factory SettlementAllocation.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SettlementAllocation(
      id: serializer.fromJson<String>(json['id']),
      settlementId: serializer.fromJson<String>(json['settlementId']),
      financialEntryId: serializer.fromJson<String>(json['financialEntryId']),
      amountRial: serializer.fromJson<int>(json['amountRial']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'settlementId': serializer.toJson<String>(settlementId),
      'financialEntryId': serializer.toJson<String>(financialEntryId),
      'amountRial': serializer.toJson<int>(amountRial),
    };
  }

  SettlementAllocation copyWith({
    String? id,
    String? settlementId,
    String? financialEntryId,
    int? amountRial,
  }) => SettlementAllocation(
    id: id ?? this.id,
    settlementId: settlementId ?? this.settlementId,
    financialEntryId: financialEntryId ?? this.financialEntryId,
    amountRial: amountRial ?? this.amountRial,
  );
  SettlementAllocation copyWithCompanion(SettlementAllocationsCompanion data) {
    return SettlementAllocation(
      id: data.id.present ? data.id.value : this.id,
      settlementId: data.settlementId.present
          ? data.settlementId.value
          : this.settlementId,
      financialEntryId: data.financialEntryId.present
          ? data.financialEntryId.value
          : this.financialEntryId,
      amountRial: data.amountRial.present
          ? data.amountRial.value
          : this.amountRial,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SettlementAllocation(')
          ..write('id: $id, ')
          ..write('settlementId: $settlementId, ')
          ..write('financialEntryId: $financialEntryId, ')
          ..write('amountRial: $amountRial')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, settlementId, financialEntryId, amountRial);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SettlementAllocation &&
          other.id == this.id &&
          other.settlementId == this.settlementId &&
          other.financialEntryId == this.financialEntryId &&
          other.amountRial == this.amountRial);
}

class SettlementAllocationsCompanion
    extends UpdateCompanion<SettlementAllocation> {
  final Value<String> id;
  final Value<String> settlementId;
  final Value<String> financialEntryId;
  final Value<int> amountRial;
  final Value<int> rowid;
  const SettlementAllocationsCompanion({
    this.id = const Value.absent(),
    this.settlementId = const Value.absent(),
    this.financialEntryId = const Value.absent(),
    this.amountRial = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SettlementAllocationsCompanion.insert({
    required String id,
    required String settlementId,
    required String financialEntryId,
    required int amountRial,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       settlementId = Value(settlementId),
       financialEntryId = Value(financialEntryId),
       amountRial = Value(amountRial);
  static Insertable<SettlementAllocation> custom({
    Expression<String>? id,
    Expression<String>? settlementId,
    Expression<String>? financialEntryId,
    Expression<int>? amountRial,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (settlementId != null) 'settlement_id': settlementId,
      if (financialEntryId != null) 'financial_entry_id': financialEntryId,
      if (amountRial != null) 'amount_rial': amountRial,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SettlementAllocationsCompanion copyWith({
    Value<String>? id,
    Value<String>? settlementId,
    Value<String>? financialEntryId,
    Value<int>? amountRial,
    Value<int>? rowid,
  }) {
    return SettlementAllocationsCompanion(
      id: id ?? this.id,
      settlementId: settlementId ?? this.settlementId,
      financialEntryId: financialEntryId ?? this.financialEntryId,
      amountRial: amountRial ?? this.amountRial,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (settlementId.present) {
      map['settlement_id'] = Variable<String>(settlementId.value);
    }
    if (financialEntryId.present) {
      map['financial_entry_id'] = Variable<String>(financialEntryId.value);
    }
    if (amountRial.present) {
      map['amount_rial'] = Variable<int>(amountRial.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SettlementAllocationsCompanion(')
          ..write('id: $id, ')
          ..write('settlementId: $settlementId, ')
          ..write('financialEntryId: $financialEntryId, ')
          ..write('amountRial: $amountRial, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ScheduleItemsTable extends ScheduleItems
    with TableInfo<$ScheduleItemsTable, ScheduleItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ScheduleItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _flockIdMeta = const VerificationMeta(
    'flockId',
  );
  @override
  late final GeneratedColumn<String> flockId = GeneratedColumn<String>(
    'flock_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES flocks (id)',
    ),
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _scheduledAtMeta = const VerificationMeta(
    'scheduledAt',
  );
  @override
  late final GeneratedColumn<DateTime> scheduledAt = GeneratedColumn<DateTime>(
    'scheduled_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _completedAtMeta = const VerificationMeta(
    'completedAt',
  );
  @override
  late final GeneratedColumn<DateTime> completedAt = GeneratedColumn<DateTime>(
    'completed_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    flockId,
    kind,
    title,
    scheduledAt,
    status,
    completedAt,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'schedule_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<ScheduleItem> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('flock_id')) {
      context.handle(
        _flockIdMeta,
        flockId.isAcceptableOrUnknown(data['flock_id']!, _flockIdMeta),
      );
    } else if (isInserting) {
      context.missing(_flockIdMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('scheduled_at')) {
      context.handle(
        _scheduledAtMeta,
        scheduledAt.isAcceptableOrUnknown(
          data['scheduled_at']!,
          _scheduledAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_scheduledAtMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('completed_at')) {
      context.handle(
        _completedAtMeta,
        completedAt.isAcceptableOrUnknown(
          data['completed_at']!,
          _completedAtMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ScheduleItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ScheduleItem(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      flockId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}flock_id'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      scheduledAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}scheduled_at'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      completedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}completed_at'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $ScheduleItemsTable createAlias(String alias) {
    return $ScheduleItemsTable(attachedDatabase, alias);
  }
}

class ScheduleItem extends DataClass implements Insertable<ScheduleItem> {
  final String id;
  final String flockId;
  final String kind;
  final String title;
  final DateTime scheduledAt;
  final String status;
  final DateTime? completedAt;
  final DateTime createdAt;
  final DateTime updatedAt;
  const ScheduleItem({
    required this.id,
    required this.flockId,
    required this.kind,
    required this.title,
    required this.scheduledAt,
    required this.status,
    this.completedAt,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['flock_id'] = Variable<String>(flockId);
    map['kind'] = Variable<String>(kind);
    map['title'] = Variable<String>(title);
    map['scheduled_at'] = Variable<DateTime>(scheduledAt);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || completedAt != null) {
      map['completed_at'] = Variable<DateTime>(completedAt);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  ScheduleItemsCompanion toCompanion(bool nullToAbsent) {
    return ScheduleItemsCompanion(
      id: Value(id),
      flockId: Value(flockId),
      kind: Value(kind),
      title: Value(title),
      scheduledAt: Value(scheduledAt),
      status: Value(status),
      completedAt: completedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(completedAt),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory ScheduleItem.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ScheduleItem(
      id: serializer.fromJson<String>(json['id']),
      flockId: serializer.fromJson<String>(json['flockId']),
      kind: serializer.fromJson<String>(json['kind']),
      title: serializer.fromJson<String>(json['title']),
      scheduledAt: serializer.fromJson<DateTime>(json['scheduledAt']),
      status: serializer.fromJson<String>(json['status']),
      completedAt: serializer.fromJson<DateTime?>(json['completedAt']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'flockId': serializer.toJson<String>(flockId),
      'kind': serializer.toJson<String>(kind),
      'title': serializer.toJson<String>(title),
      'scheduledAt': serializer.toJson<DateTime>(scheduledAt),
      'status': serializer.toJson<String>(status),
      'completedAt': serializer.toJson<DateTime?>(completedAt),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  ScheduleItem copyWith({
    String? id,
    String? flockId,
    String? kind,
    String? title,
    DateTime? scheduledAt,
    String? status,
    Value<DateTime?> completedAt = const Value.absent(),
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => ScheduleItem(
    id: id ?? this.id,
    flockId: flockId ?? this.flockId,
    kind: kind ?? this.kind,
    title: title ?? this.title,
    scheduledAt: scheduledAt ?? this.scheduledAt,
    status: status ?? this.status,
    completedAt: completedAt.present ? completedAt.value : this.completedAt,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  ScheduleItem copyWithCompanion(ScheduleItemsCompanion data) {
    return ScheduleItem(
      id: data.id.present ? data.id.value : this.id,
      flockId: data.flockId.present ? data.flockId.value : this.flockId,
      kind: data.kind.present ? data.kind.value : this.kind,
      title: data.title.present ? data.title.value : this.title,
      scheduledAt: data.scheduledAt.present
          ? data.scheduledAt.value
          : this.scheduledAt,
      status: data.status.present ? data.status.value : this.status,
      completedAt: data.completedAt.present
          ? data.completedAt.value
          : this.completedAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ScheduleItem(')
          ..write('id: $id, ')
          ..write('flockId: $flockId, ')
          ..write('kind: $kind, ')
          ..write('title: $title, ')
          ..write('scheduledAt: $scheduledAt, ')
          ..write('status: $status, ')
          ..write('completedAt: $completedAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    flockId,
    kind,
    title,
    scheduledAt,
    status,
    completedAt,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ScheduleItem &&
          other.id == this.id &&
          other.flockId == this.flockId &&
          other.kind == this.kind &&
          other.title == this.title &&
          other.scheduledAt == this.scheduledAt &&
          other.status == this.status &&
          other.completedAt == this.completedAt &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class ScheduleItemsCompanion extends UpdateCompanion<ScheduleItem> {
  final Value<String> id;
  final Value<String> flockId;
  final Value<String> kind;
  final Value<String> title;
  final Value<DateTime> scheduledAt;
  final Value<String> status;
  final Value<DateTime?> completedAt;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const ScheduleItemsCompanion({
    this.id = const Value.absent(),
    this.flockId = const Value.absent(),
    this.kind = const Value.absent(),
    this.title = const Value.absent(),
    this.scheduledAt = const Value.absent(),
    this.status = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ScheduleItemsCompanion.insert({
    required String id,
    required String flockId,
    required String kind,
    required String title,
    required DateTime scheduledAt,
    required String status,
    this.completedAt = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       flockId = Value(flockId),
       kind = Value(kind),
       title = Value(title),
       scheduledAt = Value(scheduledAt),
       status = Value(status),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<ScheduleItem> custom({
    Expression<String>? id,
    Expression<String>? flockId,
    Expression<String>? kind,
    Expression<String>? title,
    Expression<DateTime>? scheduledAt,
    Expression<String>? status,
    Expression<DateTime>? completedAt,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (flockId != null) 'flock_id': flockId,
      if (kind != null) 'kind': kind,
      if (title != null) 'title': title,
      if (scheduledAt != null) 'scheduled_at': scheduledAt,
      if (status != null) 'status': status,
      if (completedAt != null) 'completed_at': completedAt,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ScheduleItemsCompanion copyWith({
    Value<String>? id,
    Value<String>? flockId,
    Value<String>? kind,
    Value<String>? title,
    Value<DateTime>? scheduledAt,
    Value<String>? status,
    Value<DateTime?>? completedAt,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return ScheduleItemsCompanion(
      id: id ?? this.id,
      flockId: flockId ?? this.flockId,
      kind: kind ?? this.kind,
      title: title ?? this.title,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      status: status ?? this.status,
      completedAt: completedAt ?? this.completedAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (flockId.present) {
      map['flock_id'] = Variable<String>(flockId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (scheduledAt.present) {
      map['scheduled_at'] = Variable<DateTime>(scheduledAt.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (completedAt.present) {
      map['completed_at'] = Variable<DateTime>(completedAt.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ScheduleItemsCompanion(')
          ..write('id: $id, ')
          ..write('flockId: $flockId, ')
          ..write('kind: $kind, ')
          ..write('title: $title, ')
          ..write('scheduledAt: $scheduledAt, ')
          ..write('status: $status, ')
          ..write('completedAt: $completedAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $NotificationRecordsTable extends NotificationRecords
    with TableInfo<$NotificationRecordsTable, NotificationRecord> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $NotificationRecordsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _scheduleItemIdMeta = const VerificationMeta(
    'scheduleItemId',
  );
  @override
  late final GeneratedColumn<String> scheduleItemId = GeneratedColumn<String>(
    'schedule_item_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES schedule_items (id)',
    ),
  );
  static const VerificationMeta _platformNotificationIdMeta =
      const VerificationMeta('platformNotificationId');
  @override
  late final GeneratedColumn<int> platformNotificationId = GeneratedColumn<int>(
    'platform_notification_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _operationMeta = const VerificationMeta(
    'operation',
  );
  @override
  late final GeneratedColumn<String> operation = GeneratedColumn<String>(
    'operation',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    scheduleItemId,
    platformNotificationId,
    operation,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'notification_records';
  @override
  VerificationContext validateIntegrity(
    Insertable<NotificationRecord> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('schedule_item_id')) {
      context.handle(
        _scheduleItemIdMeta,
        scheduleItemId.isAcceptableOrUnknown(
          data['schedule_item_id']!,
          _scheduleItemIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_scheduleItemIdMeta);
    }
    if (data.containsKey('platform_notification_id')) {
      context.handle(
        _platformNotificationIdMeta,
        platformNotificationId.isAcceptableOrUnknown(
          data['platform_notification_id']!,
          _platformNotificationIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_platformNotificationIdMeta);
    }
    if (data.containsKey('operation')) {
      context.handle(
        _operationMeta,
        operation.isAcceptableOrUnknown(data['operation']!, _operationMeta),
      );
    } else if (isInserting) {
      context.missing(_operationMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  NotificationRecord map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return NotificationRecord(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      scheduleItemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}schedule_item_id'],
      )!,
      platformNotificationId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}platform_notification_id'],
      )!,
      operation: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}operation'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $NotificationRecordsTable createAlias(String alias) {
    return $NotificationRecordsTable(attachedDatabase, alias);
  }
}

class NotificationRecord extends DataClass
    implements Insertable<NotificationRecord> {
  final String id;
  final String scheduleItemId;
  final int platformNotificationId;
  final String operation;
  final DateTime createdAt;
  const NotificationRecord({
    required this.id,
    required this.scheduleItemId,
    required this.platformNotificationId,
    required this.operation,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['schedule_item_id'] = Variable<String>(scheduleItemId);
    map['platform_notification_id'] = Variable<int>(platformNotificationId);
    map['operation'] = Variable<String>(operation);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  NotificationRecordsCompanion toCompanion(bool nullToAbsent) {
    return NotificationRecordsCompanion(
      id: Value(id),
      scheduleItemId: Value(scheduleItemId),
      platformNotificationId: Value(platformNotificationId),
      operation: Value(operation),
      createdAt: Value(createdAt),
    );
  }

  factory NotificationRecord.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return NotificationRecord(
      id: serializer.fromJson<String>(json['id']),
      scheduleItemId: serializer.fromJson<String>(json['scheduleItemId']),
      platformNotificationId: serializer.fromJson<int>(
        json['platformNotificationId'],
      ),
      operation: serializer.fromJson<String>(json['operation']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'scheduleItemId': serializer.toJson<String>(scheduleItemId),
      'platformNotificationId': serializer.toJson<int>(platformNotificationId),
      'operation': serializer.toJson<String>(operation),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  NotificationRecord copyWith({
    String? id,
    String? scheduleItemId,
    int? platformNotificationId,
    String? operation,
    DateTime? createdAt,
  }) => NotificationRecord(
    id: id ?? this.id,
    scheduleItemId: scheduleItemId ?? this.scheduleItemId,
    platformNotificationId:
        platformNotificationId ?? this.platformNotificationId,
    operation: operation ?? this.operation,
    createdAt: createdAt ?? this.createdAt,
  );
  NotificationRecord copyWithCompanion(NotificationRecordsCompanion data) {
    return NotificationRecord(
      id: data.id.present ? data.id.value : this.id,
      scheduleItemId: data.scheduleItemId.present
          ? data.scheduleItemId.value
          : this.scheduleItemId,
      platformNotificationId: data.platformNotificationId.present
          ? data.platformNotificationId.value
          : this.platformNotificationId,
      operation: data.operation.present ? data.operation.value : this.operation,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('NotificationRecord(')
          ..write('id: $id, ')
          ..write('scheduleItemId: $scheduleItemId, ')
          ..write('platformNotificationId: $platformNotificationId, ')
          ..write('operation: $operation, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    scheduleItemId,
    platformNotificationId,
    operation,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is NotificationRecord &&
          other.id == this.id &&
          other.scheduleItemId == this.scheduleItemId &&
          other.platformNotificationId == this.platformNotificationId &&
          other.operation == this.operation &&
          other.createdAt == this.createdAt);
}

class NotificationRecordsCompanion extends UpdateCompanion<NotificationRecord> {
  final Value<String> id;
  final Value<String> scheduleItemId;
  final Value<int> platformNotificationId;
  final Value<String> operation;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const NotificationRecordsCompanion({
    this.id = const Value.absent(),
    this.scheduleItemId = const Value.absent(),
    this.platformNotificationId = const Value.absent(),
    this.operation = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  NotificationRecordsCompanion.insert({
    required String id,
    required String scheduleItemId,
    required int platformNotificationId,
    required String operation,
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       scheduleItemId = Value(scheduleItemId),
       platformNotificationId = Value(platformNotificationId),
       operation = Value(operation),
       createdAt = Value(createdAt);
  static Insertable<NotificationRecord> custom({
    Expression<String>? id,
    Expression<String>? scheduleItemId,
    Expression<int>? platformNotificationId,
    Expression<String>? operation,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (scheduleItemId != null) 'schedule_item_id': scheduleItemId,
      if (platformNotificationId != null)
        'platform_notification_id': platformNotificationId,
      if (operation != null) 'operation': operation,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  NotificationRecordsCompanion copyWith({
    Value<String>? id,
    Value<String>? scheduleItemId,
    Value<int>? platformNotificationId,
    Value<String>? operation,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return NotificationRecordsCompanion(
      id: id ?? this.id,
      scheduleItemId: scheduleItemId ?? this.scheduleItemId,
      platformNotificationId:
          platformNotificationId ?? this.platformNotificationId,
      operation: operation ?? this.operation,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (scheduleItemId.present) {
      map['schedule_item_id'] = Variable<String>(scheduleItemId.value);
    }
    if (platformNotificationId.present) {
      map['platform_notification_id'] = Variable<int>(
        platformNotificationId.value,
      );
    }
    if (operation.present) {
      map['operation'] = Variable<String>(operation.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('NotificationRecordsCompanion(')
          ..write('id: $id, ')
          ..write('scheduleItemId: $scheduleItemId, ')
          ..write('platformNotificationId: $platformNotificationId, ')
          ..write('operation: $operation, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BackupRecordsTable extends BackupRecords
    with TableInfo<$BackupRecordsTable, BackupRecord> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BackupRecordsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _exportedAtMeta = const VerificationMeta(
    'exportedAt',
  );
  @override
  late final GeneratedColumn<DateTime> exportedAt = GeneratedColumn<DateTime>(
    'exported_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _formatVersionMeta = const VerificationMeta(
    'formatVersion',
  );
  @override
  late final GeneratedColumn<int> formatVersion = GeneratedColumn<int>(
    'format_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fileNameMeta = const VerificationMeta(
    'fileName',
  );
  @override
  late final GeneratedColumn<String> fileName = GeneratedColumn<String>(
    'file_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    exportedAt,
    formatVersion,
    fileName,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'backup_records';
  @override
  VerificationContext validateIntegrity(
    Insertable<BackupRecord> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('exported_at')) {
      context.handle(
        _exportedAtMeta,
        exportedAt.isAcceptableOrUnknown(data['exported_at']!, _exportedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_exportedAtMeta);
    }
    if (data.containsKey('format_version')) {
      context.handle(
        _formatVersionMeta,
        formatVersion.isAcceptableOrUnknown(
          data['format_version']!,
          _formatVersionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_formatVersionMeta);
    }
    if (data.containsKey('file_name')) {
      context.handle(
        _fileNameMeta,
        fileName.isAcceptableOrUnknown(data['file_name']!, _fileNameMeta),
      );
    } else if (isInserting) {
      context.missing(_fileNameMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  BackupRecord map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BackupRecord(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      exportedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}exported_at'],
      )!,
      formatVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}format_version'],
      )!,
      fileName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_name'],
      )!,
    );
  }

  @override
  $BackupRecordsTable createAlias(String alias) {
    return $BackupRecordsTable(attachedDatabase, alias);
  }
}

class BackupRecord extends DataClass implements Insertable<BackupRecord> {
  final String id;
  final DateTime exportedAt;
  final int formatVersion;
  final String fileName;
  const BackupRecord({
    required this.id,
    required this.exportedAt,
    required this.formatVersion,
    required this.fileName,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['exported_at'] = Variable<DateTime>(exportedAt);
    map['format_version'] = Variable<int>(formatVersion);
    map['file_name'] = Variable<String>(fileName);
    return map;
  }

  BackupRecordsCompanion toCompanion(bool nullToAbsent) {
    return BackupRecordsCompanion(
      id: Value(id),
      exportedAt: Value(exportedAt),
      formatVersion: Value(formatVersion),
      fileName: Value(fileName),
    );
  }

  factory BackupRecord.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BackupRecord(
      id: serializer.fromJson<String>(json['id']),
      exportedAt: serializer.fromJson<DateTime>(json['exportedAt']),
      formatVersion: serializer.fromJson<int>(json['formatVersion']),
      fileName: serializer.fromJson<String>(json['fileName']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'exportedAt': serializer.toJson<DateTime>(exportedAt),
      'formatVersion': serializer.toJson<int>(formatVersion),
      'fileName': serializer.toJson<String>(fileName),
    };
  }

  BackupRecord copyWith({
    String? id,
    DateTime? exportedAt,
    int? formatVersion,
    String? fileName,
  }) => BackupRecord(
    id: id ?? this.id,
    exportedAt: exportedAt ?? this.exportedAt,
    formatVersion: formatVersion ?? this.formatVersion,
    fileName: fileName ?? this.fileName,
  );
  BackupRecord copyWithCompanion(BackupRecordsCompanion data) {
    return BackupRecord(
      id: data.id.present ? data.id.value : this.id,
      exportedAt: data.exportedAt.present
          ? data.exportedAt.value
          : this.exportedAt,
      formatVersion: data.formatVersion.present
          ? data.formatVersion.value
          : this.formatVersion,
      fileName: data.fileName.present ? data.fileName.value : this.fileName,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BackupRecord(')
          ..write('id: $id, ')
          ..write('exportedAt: $exportedAt, ')
          ..write('formatVersion: $formatVersion, ')
          ..write('fileName: $fileName')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, exportedAt, formatVersion, fileName);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BackupRecord &&
          other.id == this.id &&
          other.exportedAt == this.exportedAt &&
          other.formatVersion == this.formatVersion &&
          other.fileName == this.fileName);
}

class BackupRecordsCompanion extends UpdateCompanion<BackupRecord> {
  final Value<String> id;
  final Value<DateTime> exportedAt;
  final Value<int> formatVersion;
  final Value<String> fileName;
  final Value<int> rowid;
  const BackupRecordsCompanion({
    this.id = const Value.absent(),
    this.exportedAt = const Value.absent(),
    this.formatVersion = const Value.absent(),
    this.fileName = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BackupRecordsCompanion.insert({
    required String id,
    required DateTime exportedAt,
    required int formatVersion,
    required String fileName,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       exportedAt = Value(exportedAt),
       formatVersion = Value(formatVersion),
       fileName = Value(fileName);
  static Insertable<BackupRecord> custom({
    Expression<String>? id,
    Expression<DateTime>? exportedAt,
    Expression<int>? formatVersion,
    Expression<String>? fileName,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (exportedAt != null) 'exported_at': exportedAt,
      if (formatVersion != null) 'format_version': formatVersion,
      if (fileName != null) 'file_name': fileName,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BackupRecordsCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? exportedAt,
    Value<int>? formatVersion,
    Value<String>? fileName,
    Value<int>? rowid,
  }) {
    return BackupRecordsCompanion(
      id: id ?? this.id,
      exportedAt: exportedAt ?? this.exportedAt,
      formatVersion: formatVersion ?? this.formatVersion,
      fileName: fileName ?? this.fileName,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (exportedAt.present) {
      map['exported_at'] = Variable<DateTime>(exportedAt.value);
    }
    if (formatVersion.present) {
      map['format_version'] = Variable<int>(formatVersion.value);
    }
    if (fileName.present) {
      map['file_name'] = Variable<String>(fileName.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BackupRecordsCompanion(')
          ..write('id: $id, ')
          ..write('exportedAt: $exportedAt, ')
          ..write('formatVersion: $formatVersion, ')
          ..write('fileName: $fileName, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $AppProfilesTable appProfiles = $AppProfilesTable(this);
  late final $FarmsTable farms = $FarmsTable(this);
  late final $FlocksTable flocks = $FlocksTable(this);
  late final $DailyFlockLogsTable dailyFlockLogs = $DailyFlockLogsTable(this);
  late final $FlockCloseoutsTable flockCloseouts = $FlockCloseoutsTable(this);
  late final $CounterpartiesTable counterparties = $CounterpartiesTable(this);
  late final $FinancialEntriesTable financialEntries = $FinancialEntriesTable(
    this,
  );
  late final $FlockSalesTable flockSales = $FlockSalesTable(this);
  late final $SettlementsTable settlements = $SettlementsTable(this);
  late final $SettlementAllocationsTable settlementAllocations =
      $SettlementAllocationsTable(this);
  late final $ScheduleItemsTable scheduleItems = $ScheduleItemsTable(this);
  late final $NotificationRecordsTable notificationRecords =
      $NotificationRecordsTable(this);
  late final $BackupRecordsTable backupRecords = $BackupRecordsTable(this);
  late final Index oneActiveFlockPerFarm = Index(
    'one_active_flock_per_farm',
    'CREATE UNIQUE INDEX one_active_flock_per_farm ON flocks (farm_id) WHERE status = \'active\'',
  );
  late final Index flockSalesFlock = Index(
    'flock_sales_flock',
    'CREATE INDEX flock_sales_flock ON flock_sales (flock_id)',
  );
  late final Index settlementAllocationsEntry = Index(
    'settlement_allocations_entry',
    'CREATE INDEX settlement_allocations_entry ON settlement_allocations (financial_entry_id)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    appProfiles,
    farms,
    flocks,
    dailyFlockLogs,
    flockCloseouts,
    counterparties,
    financialEntries,
    flockSales,
    settlements,
    settlementAllocations,
    scheduleItems,
    notificationRecords,
    backupRecords,
    oneActiveFlockPerFarm,
    flockSalesFlock,
    settlementAllocationsEntry,
  ];
}

typedef $$AppProfilesTableCreateCompanionBuilder =
    AppProfilesCompanion Function({
      required String id,
      required String displayName,
      Value<String> currencyUnit,
      Value<String> feedUnit,
      Value<String> waterUnit,
      Value<String> locale,
      Value<bool> biometricEnabled,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<int> schemaVersion,
      Value<String?> lastSelectedFarmId,
      Value<int> rowid,
    });
typedef $$AppProfilesTableUpdateCompanionBuilder =
    AppProfilesCompanion Function({
      Value<String> id,
      Value<String> displayName,
      Value<String> currencyUnit,
      Value<String> feedUnit,
      Value<String> waterUnit,
      Value<String> locale,
      Value<bool> biometricEnabled,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> schemaVersion,
      Value<String?> lastSelectedFarmId,
      Value<int> rowid,
    });

class $$AppProfilesTableFilterComposer
    extends Composer<_$AppDatabase, $AppProfilesTable> {
  $$AppProfilesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get currencyUnit => $composableBuilder(
    column: $table.currencyUnit,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get feedUnit => $composableBuilder(
    column: $table.feedUnit,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get waterUnit => $composableBuilder(
    column: $table.waterUnit,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get locale => $composableBuilder(
    column: $table.locale,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get biometricEnabled => $composableBuilder(
    column: $table.biometricEnabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get schemaVersion => $composableBuilder(
    column: $table.schemaVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastSelectedFarmId => $composableBuilder(
    column: $table.lastSelectedFarmId,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AppProfilesTableOrderingComposer
    extends Composer<_$AppDatabase, $AppProfilesTable> {
  $$AppProfilesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get currencyUnit => $composableBuilder(
    column: $table.currencyUnit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get feedUnit => $composableBuilder(
    column: $table.feedUnit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get waterUnit => $composableBuilder(
    column: $table.waterUnit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get locale => $composableBuilder(
    column: $table.locale,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get biometricEnabled => $composableBuilder(
    column: $table.biometricEnabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get schemaVersion => $composableBuilder(
    column: $table.schemaVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastSelectedFarmId => $composableBuilder(
    column: $table.lastSelectedFarmId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AppProfilesTableAnnotationComposer
    extends Composer<_$AppDatabase, $AppProfilesTable> {
  $$AppProfilesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get currencyUnit => $composableBuilder(
    column: $table.currencyUnit,
    builder: (column) => column,
  );

  GeneratedColumn<String> get feedUnit =>
      $composableBuilder(column: $table.feedUnit, builder: (column) => column);

  GeneratedColumn<String> get waterUnit =>
      $composableBuilder(column: $table.waterUnit, builder: (column) => column);

  GeneratedColumn<String> get locale =>
      $composableBuilder(column: $table.locale, builder: (column) => column);

  GeneratedColumn<bool> get biometricEnabled => $composableBuilder(
    column: $table.biometricEnabled,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get schemaVersion => $composableBuilder(
    column: $table.schemaVersion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastSelectedFarmId => $composableBuilder(
    column: $table.lastSelectedFarmId,
    builder: (column) => column,
  );
}

class $$AppProfilesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AppProfilesTable,
          AppProfile,
          $$AppProfilesTableFilterComposer,
          $$AppProfilesTableOrderingComposer,
          $$AppProfilesTableAnnotationComposer,
          $$AppProfilesTableCreateCompanionBuilder,
          $$AppProfilesTableUpdateCompanionBuilder,
          (
            AppProfile,
            BaseReferences<_$AppDatabase, $AppProfilesTable, AppProfile>,
          ),
          AppProfile,
          PrefetchHooks Function()
        > {
  $$AppProfilesTableTableManager(_$AppDatabase db, $AppProfilesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AppProfilesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AppProfilesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AppProfilesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> displayName = const Value.absent(),
                Value<String> currencyUnit = const Value.absent(),
                Value<String> feedUnit = const Value.absent(),
                Value<String> waterUnit = const Value.absent(),
                Value<String> locale = const Value.absent(),
                Value<bool> biometricEnabled = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> schemaVersion = const Value.absent(),
                Value<String?> lastSelectedFarmId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AppProfilesCompanion(
                id: id,
                displayName: displayName,
                currencyUnit: currencyUnit,
                feedUnit: feedUnit,
                waterUnit: waterUnit,
                locale: locale,
                biometricEnabled: biometricEnabled,
                createdAt: createdAt,
                updatedAt: updatedAt,
                schemaVersion: schemaVersion,
                lastSelectedFarmId: lastSelectedFarmId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String displayName,
                Value<String> currencyUnit = const Value.absent(),
                Value<String> feedUnit = const Value.absent(),
                Value<String> waterUnit = const Value.absent(),
                Value<String> locale = const Value.absent(),
                Value<bool> biometricEnabled = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<int> schemaVersion = const Value.absent(),
                Value<String?> lastSelectedFarmId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AppProfilesCompanion.insert(
                id: id,
                displayName: displayName,
                currencyUnit: currencyUnit,
                feedUnit: feedUnit,
                waterUnit: waterUnit,
                locale: locale,
                biometricEnabled: biometricEnabled,
                createdAt: createdAt,
                updatedAt: updatedAt,
                schemaVersion: schemaVersion,
                lastSelectedFarmId: lastSelectedFarmId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AppProfilesTable, AppProfile>(table),
                  BaseReferences<_$AppDatabase, $AppProfilesTable, AppProfile>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AppProfilesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AppProfilesTable,
      AppProfile,
      $$AppProfilesTableFilterComposer,
      $$AppProfilesTableOrderingComposer,
      $$AppProfilesTableAnnotationComposer,
      $$AppProfilesTableCreateCompanionBuilder,
      $$AppProfilesTableUpdateCompanionBuilder,
      (
        AppProfile,
        BaseReferences<_$AppDatabase, $AppProfilesTable, AppProfile>,
      ),
      AppProfile,
      PrefetchHooks Function()
    >;
typedef $$FarmsTableCreateCompanionBuilder = FarmsCompanion Function({
  required String id,
  required String name,
  required String kind,
  required String status,
  required DateTime createdAt,
  required DateTime updatedAt,
  Value<int> rowid,
});
typedef $$FarmsTableUpdateCompanionBuilder = FarmsCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<String> kind,
  Value<String> status,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

final class $$FarmsTableReferences
    extends BaseReferences<_$AppDatabase, $FarmsTable, Farm> {
  $$FarmsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$FlocksTable, List<Flock>> _flocksRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.flocks,
    aliasName: 'farms__id__flocks__farm_id',
  );

  $$FlocksTableProcessedTableManager get flocksRefs {
    final manager = $$FlocksTableTableManager(
      $_db,
      $_db.flocks,
    ).filter((f) => f.farmId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_flocksRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$FarmsTableFilterComposer extends Composer<_$AppDatabase, $FarmsTable> {
  $$FarmsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> flocksRefs(
    Expression<bool> Function($$FlocksTableFilterComposer f) f,
  ) {
    final $$FlocksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.flocks,
      getReferencedColumn: (t) => t.farmId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FlocksTableFilterComposer(
            $db: $db,
            $table: $db.flocks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$FarmsTableOrderingComposer
    extends Composer<_$AppDatabase, $FarmsTable> {
  $$FarmsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$FarmsTableAnnotationComposer
    extends Composer<_$AppDatabase, $FarmsTable> {
  $$FarmsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  Expression<T> flocksRefs<T extends Object>(
    Expression<T> Function($$FlocksTableAnnotationComposer a) f,
  ) {
    final $$FlocksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.flocks,
      getReferencedColumn: (t) => t.farmId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FlocksTableAnnotationComposer(
            $db: $db,
            $table: $db.flocks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$FarmsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $FarmsTable,
          Farm,
          $$FarmsTableFilterComposer,
          $$FarmsTableOrderingComposer,
          $$FarmsTableAnnotationComposer,
          $$FarmsTableCreateCompanionBuilder,
          $$FarmsTableUpdateCompanionBuilder,
          (Farm, $$FarmsTableReferences),
          Farm,
          PrefetchHooks Function({bool flocksRefs})
        > {
  $$FarmsTableTableManager(_$AppDatabase db, $FarmsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FarmsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FarmsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FarmsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FarmsCompanion(
                id: id,
                name: name,
                kind: kind,
                status: status,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String kind,
                required String status,
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => FarmsCompanion.insert(
                id: id,
                name: name,
                kind: kind,
                status: status,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$FarmsTable, Farm>(table),
                  $$FarmsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({flocksRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (flocksRefs) db.flocks],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (flocksRefs)
                    await $_getPrefetchedData<Farm, $FarmsTable, Flock>(
                      currentTable: table,
                      referencedTable: $$FarmsTableReferences._flocksRefsTable(
                        db,
                      ),
                      managerFromTypedResult: (p0) =>
                          $$FarmsTableReferences(db, table, p0).flocksRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where((e) => e.farmId == item.id),
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$FarmsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $FarmsTable,
      Farm,
      $$FarmsTableFilterComposer,
      $$FarmsTableOrderingComposer,
      $$FarmsTableAnnotationComposer,
      $$FarmsTableCreateCompanionBuilder,
      $$FarmsTableUpdateCompanionBuilder,
      (Farm, $$FarmsTableReferences),
      Farm,
      PrefetchHooks Function({bool flocksRefs})
    >;
typedef $$FlocksTableCreateCompanionBuilder = FlocksCompanion Function({
  required String id,
  required String farmId,
  required String name,
  required int initialBirds,
  required DateTime arrivalDate,
  required String status,
  required DateTime createdAt,
  required DateTime updatedAt,
  Value<int> rowid,
});
typedef $$FlocksTableUpdateCompanionBuilder = FlocksCompanion Function({
  Value<String> id,
  Value<String> farmId,
  Value<String> name,
  Value<int> initialBirds,
  Value<DateTime> arrivalDate,
  Value<String> status,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

final class $$FlocksTableReferences
    extends BaseReferences<_$AppDatabase, $FlocksTable, Flock> {
  $$FlocksTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $FarmsTable _farmIdTable(_$AppDatabase db) =>
      db.farms.createAlias('flocks__farm_id__farms__id');

  $$FarmsTableProcessedTableManager get farmId {
    final $_column = $_itemColumn<String>('farm_id')!;

    final manager = $$FarmsTableTableManager(
      $_db,
      $_db.farms,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_farmIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$DailyFlockLogsTable, List<DailyFlockLog>>
  _dailyFlockLogsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.dailyFlockLogs,
    aliasName: 'flocks__id__daily_flock_logs__flock_id',
  );

  $$DailyFlockLogsTableProcessedTableManager get dailyFlockLogsRefs {
    final manager = $$DailyFlockLogsTableTableManager(
      $_db,
      $_db.dailyFlockLogs,
    ).filter((f) => f.flockId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_dailyFlockLogsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$FlockCloseoutsTable, List<FlockCloseout>>
  _flockCloseoutsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.flockCloseouts,
    aliasName: 'flocks__id__flock_closeouts__flock_id',
  );

  $$FlockCloseoutsTableProcessedTableManager get flockCloseoutsRefs {
    final manager = $$FlockCloseoutsTableTableManager(
      $_db,
      $_db.flockCloseouts,
    ).filter((f) => f.flockId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_flockCloseoutsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$FinancialEntriesTable, List<FinancialEntry>>
  _financialEntriesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.financialEntries,
    aliasName: 'flocks__id__financial_entries__flock_id',
  );

  $$FinancialEntriesTableProcessedTableManager get financialEntriesRefs {
    final manager = $$FinancialEntriesTableTableManager(
      $_db,
      $_db.financialEntries,
    ).filter((f) => f.flockId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _financialEntriesRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$FlockSalesTable, List<FlockSale>>
  _flockSalesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.flockSales,
    aliasName: 'flocks__id__flock_sales__flock_id',
  );

  $$FlockSalesTableProcessedTableManager get flockSalesRefs {
    final manager = $$FlockSalesTableTableManager(
      $_db,
      $_db.flockSales,
    ).filter((f) => f.flockId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_flockSalesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$ScheduleItemsTable, List<ScheduleItem>>
  _scheduleItemsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.scheduleItems,
    aliasName: 'flocks__id__schedule_items__flock_id',
  );

  $$ScheduleItemsTableProcessedTableManager get scheduleItemsRefs {
    final manager = $$ScheduleItemsTableTableManager(
      $_db,
      $_db.scheduleItems,
    ).filter((f) => f.flockId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_scheduleItemsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$FlocksTableFilterComposer
    extends Composer<_$AppDatabase, $FlocksTable> {
  $$FlocksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get initialBirds => $composableBuilder(
    column: $table.initialBirds,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get arrivalDate => $composableBuilder(
    column: $table.arrivalDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$FarmsTableFilterComposer get farmId {
    final $$FarmsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.farmId,
      referencedTable: $db.farms,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FarmsTableFilterComposer(
            $db: $db,
            $table: $db.farms,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> dailyFlockLogsRefs(
    Expression<bool> Function($$DailyFlockLogsTableFilterComposer f) f,
  ) {
    final $$DailyFlockLogsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.dailyFlockLogs,
      getReferencedColumn: (t) => t.flockId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DailyFlockLogsTableFilterComposer(
            $db: $db,
            $table: $db.dailyFlockLogs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> flockCloseoutsRefs(
    Expression<bool> Function($$FlockCloseoutsTableFilterComposer f) f,
  ) {
    final $$FlockCloseoutsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.flockCloseouts,
      getReferencedColumn: (t) => t.flockId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FlockCloseoutsTableFilterComposer(
            $db: $db,
            $table: $db.flockCloseouts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> financialEntriesRefs(
    Expression<bool> Function($$FinancialEntriesTableFilterComposer f) f,
  ) {
    final $$FinancialEntriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.financialEntries,
      getReferencedColumn: (t) => t.flockId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FinancialEntriesTableFilterComposer(
            $db: $db,
            $table: $db.financialEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> flockSalesRefs(
    Expression<bool> Function($$FlockSalesTableFilterComposer f) f,
  ) {
    final $$FlockSalesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.flockSales,
      getReferencedColumn: (t) => t.flockId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FlockSalesTableFilterComposer(
            $db: $db,
            $table: $db.flockSales,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> scheduleItemsRefs(
    Expression<bool> Function($$ScheduleItemsTableFilterComposer f) f,
  ) {
    final $$ScheduleItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.scheduleItems,
      getReferencedColumn: (t) => t.flockId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ScheduleItemsTableFilterComposer(
            $db: $db,
            $table: $db.scheduleItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$FlocksTableOrderingComposer
    extends Composer<_$AppDatabase, $FlocksTable> {
  $$FlocksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get initialBirds => $composableBuilder(
    column: $table.initialBirds,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get arrivalDate => $composableBuilder(
    column: $table.arrivalDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$FarmsTableOrderingComposer get farmId {
    final $$FarmsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.farmId,
      referencedTable: $db.farms,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FarmsTableOrderingComposer(
            $db: $db,
            $table: $db.farms,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FlocksTableAnnotationComposer
    extends Composer<_$AppDatabase, $FlocksTable> {
  $$FlocksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get initialBirds => $composableBuilder(
    column: $table.initialBirds,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get arrivalDate => $composableBuilder(
    column: $table.arrivalDate,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$FarmsTableAnnotationComposer get farmId {
    final $$FarmsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.farmId,
      referencedTable: $db.farms,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FarmsTableAnnotationComposer(
            $db: $db,
            $table: $db.farms,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> dailyFlockLogsRefs<T extends Object>(
    Expression<T> Function($$DailyFlockLogsTableAnnotationComposer a) f,
  ) {
    final $$DailyFlockLogsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.dailyFlockLogs,
      getReferencedColumn: (t) => t.flockId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DailyFlockLogsTableAnnotationComposer(
            $db: $db,
            $table: $db.dailyFlockLogs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> flockCloseoutsRefs<T extends Object>(
    Expression<T> Function($$FlockCloseoutsTableAnnotationComposer a) f,
  ) {
    final $$FlockCloseoutsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.flockCloseouts,
      getReferencedColumn: (t) => t.flockId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FlockCloseoutsTableAnnotationComposer(
            $db: $db,
            $table: $db.flockCloseouts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> financialEntriesRefs<T extends Object>(
    Expression<T> Function($$FinancialEntriesTableAnnotationComposer a) f,
  ) {
    final $$FinancialEntriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.financialEntries,
      getReferencedColumn: (t) => t.flockId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FinancialEntriesTableAnnotationComposer(
            $db: $db,
            $table: $db.financialEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> flockSalesRefs<T extends Object>(
    Expression<T> Function($$FlockSalesTableAnnotationComposer a) f,
  ) {
    final $$FlockSalesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.flockSales,
      getReferencedColumn: (t) => t.flockId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FlockSalesTableAnnotationComposer(
            $db: $db,
            $table: $db.flockSales,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> scheduleItemsRefs<T extends Object>(
    Expression<T> Function($$ScheduleItemsTableAnnotationComposer a) f,
  ) {
    final $$ScheduleItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.scheduleItems,
      getReferencedColumn: (t) => t.flockId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ScheduleItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.scheduleItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$FlocksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $FlocksTable,
          Flock,
          $$FlocksTableFilterComposer,
          $$FlocksTableOrderingComposer,
          $$FlocksTableAnnotationComposer,
          $$FlocksTableCreateCompanionBuilder,
          $$FlocksTableUpdateCompanionBuilder,
          (Flock, $$FlocksTableReferences),
          Flock,
          PrefetchHooks Function({
            bool farmId,
            bool dailyFlockLogsRefs,
            bool flockCloseoutsRefs,
            bool financialEntriesRefs,
            bool flockSalesRefs,
            bool scheduleItemsRefs,
          })
        > {
  $$FlocksTableTableManager(_$AppDatabase db, $FlocksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FlocksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FlocksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FlocksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> farmId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<int> initialBirds = const Value.absent(),
                Value<DateTime> arrivalDate = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FlocksCompanion(
                id: id,
                farmId: farmId,
                name: name,
                initialBirds: initialBirds,
                arrivalDate: arrivalDate,
                status: status,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String farmId,
                required String name,
                required int initialBirds,
                required DateTime arrivalDate,
                required String status,
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => FlocksCompanion.insert(
                id: id,
                farmId: farmId,
                name: name,
                initialBirds: initialBirds,
                arrivalDate: arrivalDate,
                status: status,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$FlocksTable, Flock>(table),
                  $$FlocksTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                farmId = false,
                dailyFlockLogsRefs = false,
                flockCloseoutsRefs = false,
                financialEntriesRefs = false,
                flockSalesRefs = false,
                scheduleItemsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (dailyFlockLogsRefs) db.dailyFlockLogs,
                    if (flockCloseoutsRefs) db.flockCloseouts,
                    if (financialEntriesRefs) db.financialEntries,
                    if (flockSalesRefs) db.flockSales,
                    if (scheduleItemsRefs) db.scheduleItems,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (farmId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.farmId,
                            referencedTable: $$FlocksTableReferences
                                ._farmIdTable(db),
                            referencedColumn: $$FlocksTableReferences
                                ._farmIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (dailyFlockLogsRefs)
                        await $_getPrefetchedData<
                          Flock,
                          $FlocksTable,
                          DailyFlockLog
                        >(
                          currentTable: table,
                          referencedTable: $$FlocksTableReferences
                              ._dailyFlockLogsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$FlocksTableReferences(
                                db,
                                table,
                                p0,
                              ).dailyFlockLogsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.flockId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (flockCloseoutsRefs)
                        await $_getPrefetchedData<
                          Flock,
                          $FlocksTable,
                          FlockCloseout
                        >(
                          currentTable: table,
                          referencedTable: $$FlocksTableReferences
                              ._flockCloseoutsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$FlocksTableReferences(
                                db,
                                table,
                                p0,
                              ).flockCloseoutsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.flockId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (financialEntriesRefs)
                        await $_getPrefetchedData<
                          Flock,
                          $FlocksTable,
                          FinancialEntry
                        >(
                          currentTable: table,
                          referencedTable: $$FlocksTableReferences
                              ._financialEntriesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$FlocksTableReferences(
                                db,
                                table,
                                p0,
                              ).financialEntriesRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.flockId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (flockSalesRefs)
                        await $_getPrefetchedData<
                          Flock,
                          $FlocksTable,
                          FlockSale
                        >(
                          currentTable: table,
                          referencedTable: $$FlocksTableReferences
                              ._flockSalesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$FlocksTableReferences(
                                db,
                                table,
                                p0,
                              ).flockSalesRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.flockId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (scheduleItemsRefs)
                        await $_getPrefetchedData<
                          Flock,
                          $FlocksTable,
                          ScheduleItem
                        >(
                          currentTable: table,
                          referencedTable: $$FlocksTableReferences
                              ._scheduleItemsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$FlocksTableReferences(
                                db,
                                table,
                                p0,
                              ).scheduleItemsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.flockId == item.id,
                              ),
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$FlocksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $FlocksTable,
      Flock,
      $$FlocksTableFilterComposer,
      $$FlocksTableOrderingComposer,
      $$FlocksTableAnnotationComposer,
      $$FlocksTableCreateCompanionBuilder,
      $$FlocksTableUpdateCompanionBuilder,
      (Flock, $$FlocksTableReferences),
      Flock,
      PrefetchHooks Function({
        bool farmId,
        bool dailyFlockLogsRefs,
        bool flockCloseoutsRefs,
        bool financialEntriesRefs,
        bool flockSalesRefs,
        bool scheduleItemsRefs,
      })
    >;
typedef $$DailyFlockLogsTableCreateCompanionBuilder =
    DailyFlockLogsCompanion Function({
      required String id,
      required String flockId,
      required DateTime logDate,
      required int mortalityCount,
      required double feedKg,
      required double waterLiters,
      Value<double?> temperatureCelsius,
      Value<double?> liveWeightGainKg,
      required DateTime lastEditedAt,
      Value<int> rowid,
    });
typedef $$DailyFlockLogsTableUpdateCompanionBuilder =
    DailyFlockLogsCompanion Function({
      Value<String> id,
      Value<String> flockId,
      Value<DateTime> logDate,
      Value<int> mortalityCount,
      Value<double> feedKg,
      Value<double> waterLiters,
      Value<double?> temperatureCelsius,
      Value<double?> liveWeightGainKg,
      Value<DateTime> lastEditedAt,
      Value<int> rowid,
    });

final class $$DailyFlockLogsTableReferences
    extends BaseReferences<_$AppDatabase, $DailyFlockLogsTable, DailyFlockLog> {
  $$DailyFlockLogsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $FlocksTable _flockIdTable(_$AppDatabase db) =>
      db.flocks.createAlias('daily_flock_logs__flock_id__flocks__id');

  $$FlocksTableProcessedTableManager get flockId {
    final $_column = $_itemColumn<String>('flock_id')!;

    final manager = $$FlocksTableTableManager(
      $_db,
      $_db.flocks,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_flockIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$DailyFlockLogsTableFilterComposer
    extends Composer<_$AppDatabase, $DailyFlockLogsTable> {
  $$DailyFlockLogsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get logDate => $composableBuilder(
    column: $table.logDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get mortalityCount => $composableBuilder(
    column: $table.mortalityCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get feedKg => $composableBuilder(
    column: $table.feedKg,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get waterLiters => $composableBuilder(
    column: $table.waterLiters,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get temperatureCelsius => $composableBuilder(
    column: $table.temperatureCelsius,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get liveWeightGainKg => $composableBuilder(
    column: $table.liveWeightGainKg,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastEditedAt => $composableBuilder(
    column: $table.lastEditedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$FlocksTableFilterComposer get flockId {
    final $$FlocksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.flockId,
      referencedTable: $db.flocks,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FlocksTableFilterComposer(
            $db: $db,
            $table: $db.flocks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DailyFlockLogsTableOrderingComposer
    extends Composer<_$AppDatabase, $DailyFlockLogsTable> {
  $$DailyFlockLogsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get logDate => $composableBuilder(
    column: $table.logDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get mortalityCount => $composableBuilder(
    column: $table.mortalityCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get feedKg => $composableBuilder(
    column: $table.feedKg,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get waterLiters => $composableBuilder(
    column: $table.waterLiters,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get temperatureCelsius => $composableBuilder(
    column: $table.temperatureCelsius,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get liveWeightGainKg => $composableBuilder(
    column: $table.liveWeightGainKg,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastEditedAt => $composableBuilder(
    column: $table.lastEditedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$FlocksTableOrderingComposer get flockId {
    final $$FlocksTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.flockId,
      referencedTable: $db.flocks,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FlocksTableOrderingComposer(
            $db: $db,
            $table: $db.flocks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DailyFlockLogsTableAnnotationComposer
    extends Composer<_$AppDatabase, $DailyFlockLogsTable> {
  $$DailyFlockLogsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get logDate =>
      $composableBuilder(column: $table.logDate, builder: (column) => column);

  GeneratedColumn<int> get mortalityCount => $composableBuilder(
    column: $table.mortalityCount,
    builder: (column) => column,
  );

  GeneratedColumn<double> get feedKg =>
      $composableBuilder(column: $table.feedKg, builder: (column) => column);

  GeneratedColumn<double> get waterLiters => $composableBuilder(
    column: $table.waterLiters,
    builder: (column) => column,
  );

  GeneratedColumn<double> get temperatureCelsius => $composableBuilder(
    column: $table.temperatureCelsius,
    builder: (column) => column,
  );

  GeneratedColumn<double> get liveWeightGainKg => $composableBuilder(
    column: $table.liveWeightGainKg,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get lastEditedAt => $composableBuilder(
    column: $table.lastEditedAt,
    builder: (column) => column,
  );

  $$FlocksTableAnnotationComposer get flockId {
    final $$FlocksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.flockId,
      referencedTable: $db.flocks,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FlocksTableAnnotationComposer(
            $db: $db,
            $table: $db.flocks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DailyFlockLogsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DailyFlockLogsTable,
          DailyFlockLog,
          $$DailyFlockLogsTableFilterComposer,
          $$DailyFlockLogsTableOrderingComposer,
          $$DailyFlockLogsTableAnnotationComposer,
          $$DailyFlockLogsTableCreateCompanionBuilder,
          $$DailyFlockLogsTableUpdateCompanionBuilder,
          (DailyFlockLog, $$DailyFlockLogsTableReferences),
          DailyFlockLog,
          PrefetchHooks Function({bool flockId})
        > {
  $$DailyFlockLogsTableTableManager(
    _$AppDatabase db,
    $DailyFlockLogsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DailyFlockLogsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DailyFlockLogsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DailyFlockLogsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> flockId = const Value.absent(),
                Value<DateTime> logDate = const Value.absent(),
                Value<int> mortalityCount = const Value.absent(),
                Value<double> feedKg = const Value.absent(),
                Value<double> waterLiters = const Value.absent(),
                Value<double?> temperatureCelsius = const Value.absent(),
                Value<double?> liveWeightGainKg = const Value.absent(),
                Value<DateTime> lastEditedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DailyFlockLogsCompanion(
                id: id,
                flockId: flockId,
                logDate: logDate,
                mortalityCount: mortalityCount,
                feedKg: feedKg,
                waterLiters: waterLiters,
                temperatureCelsius: temperatureCelsius,
                liveWeightGainKg: liveWeightGainKg,
                lastEditedAt: lastEditedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String flockId,
                required DateTime logDate,
                required int mortalityCount,
                required double feedKg,
                required double waterLiters,
                Value<double?> temperatureCelsius = const Value.absent(),
                Value<double?> liveWeightGainKg = const Value.absent(),
                required DateTime lastEditedAt,
                Value<int> rowid = const Value.absent(),
              }) => DailyFlockLogsCompanion.insert(
                id: id,
                flockId: flockId,
                logDate: logDate,
                mortalityCount: mortalityCount,
                feedKg: feedKg,
                waterLiters: waterLiters,
                temperatureCelsius: temperatureCelsius,
                liveWeightGainKg: liveWeightGainKg,
                lastEditedAt: lastEditedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DailyFlockLogsTable, DailyFlockLog>(table),
                  $$DailyFlockLogsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({flockId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (flockId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.flockId,
                        referencedTable: $$DailyFlockLogsTableReferences
                            ._flockIdTable(db),
                        referencedColumn: $$DailyFlockLogsTableReferences
                            ._flockIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$DailyFlockLogsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DailyFlockLogsTable,
      DailyFlockLog,
      $$DailyFlockLogsTableFilterComposer,
      $$DailyFlockLogsTableOrderingComposer,
      $$DailyFlockLogsTableAnnotationComposer,
      $$DailyFlockLogsTableCreateCompanionBuilder,
      $$DailyFlockLogsTableUpdateCompanionBuilder,
      (DailyFlockLog, $$DailyFlockLogsTableReferences),
      DailyFlockLog,
      PrefetchHooks Function({bool flockId})
    >;
typedef $$FlockCloseoutsTableCreateCompanionBuilder =
    FlockCloseoutsCompanion Function({
      required String id,
      required String flockId,
      required DateTime closedAt,
      required int soldBirds,
      Value<double?> soldKg,
      Value<int?> incomeRial,
      Value<int> rowid,
    });
typedef $$FlockCloseoutsTableUpdateCompanionBuilder =
    FlockCloseoutsCompanion Function({
      Value<String> id,
      Value<String> flockId,
      Value<DateTime> closedAt,
      Value<int> soldBirds,
      Value<double?> soldKg,
      Value<int?> incomeRial,
      Value<int> rowid,
    });

final class $$FlockCloseoutsTableReferences
    extends BaseReferences<_$AppDatabase, $FlockCloseoutsTable, FlockCloseout> {
  $$FlockCloseoutsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $FlocksTable _flockIdTable(_$AppDatabase db) =>
      db.flocks.createAlias('flock_closeouts__flock_id__flocks__id');

  $$FlocksTableProcessedTableManager get flockId {
    final $_column = $_itemColumn<String>('flock_id')!;

    final manager = $$FlocksTableTableManager(
      $_db,
      $_db.flocks,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_flockIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$FlockCloseoutsTableFilterComposer
    extends Composer<_$AppDatabase, $FlockCloseoutsTable> {
  $$FlockCloseoutsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get closedAt => $composableBuilder(
    column: $table.closedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get soldBirds => $composableBuilder(
    column: $table.soldBirds,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get soldKg => $composableBuilder(
    column: $table.soldKg,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get incomeRial => $composableBuilder(
    column: $table.incomeRial,
    builder: (column) => ColumnFilters(column),
  );

  $$FlocksTableFilterComposer get flockId {
    final $$FlocksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.flockId,
      referencedTable: $db.flocks,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FlocksTableFilterComposer(
            $db: $db,
            $table: $db.flocks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FlockCloseoutsTableOrderingComposer
    extends Composer<_$AppDatabase, $FlockCloseoutsTable> {
  $$FlockCloseoutsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get closedAt => $composableBuilder(
    column: $table.closedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get soldBirds => $composableBuilder(
    column: $table.soldBirds,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get soldKg => $composableBuilder(
    column: $table.soldKg,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get incomeRial => $composableBuilder(
    column: $table.incomeRial,
    builder: (column) => ColumnOrderings(column),
  );

  $$FlocksTableOrderingComposer get flockId {
    final $$FlocksTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.flockId,
      referencedTable: $db.flocks,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FlocksTableOrderingComposer(
            $db: $db,
            $table: $db.flocks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FlockCloseoutsTableAnnotationComposer
    extends Composer<_$AppDatabase, $FlockCloseoutsTable> {
  $$FlockCloseoutsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get closedAt =>
      $composableBuilder(column: $table.closedAt, builder: (column) => column);

  GeneratedColumn<int> get soldBirds =>
      $composableBuilder(column: $table.soldBirds, builder: (column) => column);

  GeneratedColumn<double> get soldKg =>
      $composableBuilder(column: $table.soldKg, builder: (column) => column);

  GeneratedColumn<int> get incomeRial => $composableBuilder(
    column: $table.incomeRial,
    builder: (column) => column,
  );

  $$FlocksTableAnnotationComposer get flockId {
    final $$FlocksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.flockId,
      referencedTable: $db.flocks,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FlocksTableAnnotationComposer(
            $db: $db,
            $table: $db.flocks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FlockCloseoutsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $FlockCloseoutsTable,
          FlockCloseout,
          $$FlockCloseoutsTableFilterComposer,
          $$FlockCloseoutsTableOrderingComposer,
          $$FlockCloseoutsTableAnnotationComposer,
          $$FlockCloseoutsTableCreateCompanionBuilder,
          $$FlockCloseoutsTableUpdateCompanionBuilder,
          (FlockCloseout, $$FlockCloseoutsTableReferences),
          FlockCloseout,
          PrefetchHooks Function({bool flockId})
        > {
  $$FlockCloseoutsTableTableManager(
    _$AppDatabase db,
    $FlockCloseoutsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FlockCloseoutsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FlockCloseoutsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FlockCloseoutsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> flockId = const Value.absent(),
                Value<DateTime> closedAt = const Value.absent(),
                Value<int> soldBirds = const Value.absent(),
                Value<double?> soldKg = const Value.absent(),
                Value<int?> incomeRial = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FlockCloseoutsCompanion(
                id: id,
                flockId: flockId,
                closedAt: closedAt,
                soldBirds: soldBirds,
                soldKg: soldKg,
                incomeRial: incomeRial,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String flockId,
                required DateTime closedAt,
                required int soldBirds,
                Value<double?> soldKg = const Value.absent(),
                Value<int?> incomeRial = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FlockCloseoutsCompanion.insert(
                id: id,
                flockId: flockId,
                closedAt: closedAt,
                soldBirds: soldBirds,
                soldKg: soldKg,
                incomeRial: incomeRial,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$FlockCloseoutsTable, FlockCloseout>(table),
                  $$FlockCloseoutsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({flockId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (flockId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.flockId,
                        referencedTable: $$FlockCloseoutsTableReferences
                            ._flockIdTable(db),
                        referencedColumn: $$FlockCloseoutsTableReferences
                            ._flockIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$FlockCloseoutsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $FlockCloseoutsTable,
      FlockCloseout,
      $$FlockCloseoutsTableFilterComposer,
      $$FlockCloseoutsTableOrderingComposer,
      $$FlockCloseoutsTableAnnotationComposer,
      $$FlockCloseoutsTableCreateCompanionBuilder,
      $$FlockCloseoutsTableUpdateCompanionBuilder,
      (FlockCloseout, $$FlockCloseoutsTableReferences),
      FlockCloseout,
      PrefetchHooks Function({bool flockId})
    >;
typedef $$CounterpartiesTableCreateCompanionBuilder =
    CounterpartiesCompanion Function({
      required String id,
      required String name,
      Value<String?> phone,
      Value<String?> note,
      required String status,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$CounterpartiesTableUpdateCompanionBuilder =
    CounterpartiesCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String?> phone,
      Value<String?> note,
      Value<String> status,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

final class $$CounterpartiesTableReferences
    extends BaseReferences<_$AppDatabase, $CounterpartiesTable, Counterparty> {
  $$CounterpartiesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static MultiTypedResultKey<$FinancialEntriesTable, List<FinancialEntry>>
  _financialEntriesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.financialEntries,
    aliasName: 'counterparties__id__financial_entries__counterparty_id',
  );

  $$FinancialEntriesTableProcessedTableManager get financialEntriesRefs {
    final manager = $$FinancialEntriesTableTableManager(
      $_db,
      $_db.financialEntries,
    ).filter((f) => f.counterpartyId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _financialEntriesRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$SettlementsTable, List<Settlement>>
  _settlementsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.settlements,
    aliasName: 'counterparties__id__settlements__counterparty_id',
  );

  $$SettlementsTableProcessedTableManager get settlementsRefs {
    final manager = $$SettlementsTableTableManager(
      $_db,
      $_db.settlements,
    ).filter((f) => f.counterpartyId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_settlementsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$CounterpartiesTableFilterComposer
    extends Composer<_$AppDatabase, $CounterpartiesTable> {
  $$CounterpartiesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get phone => $composableBuilder(
    column: $table.phone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> financialEntriesRefs(
    Expression<bool> Function($$FinancialEntriesTableFilterComposer f) f,
  ) {
    final $$FinancialEntriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.financialEntries,
      getReferencedColumn: (t) => t.counterpartyId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FinancialEntriesTableFilterComposer(
            $db: $db,
            $table: $db.financialEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> settlementsRefs(
    Expression<bool> Function($$SettlementsTableFilterComposer f) f,
  ) {
    final $$SettlementsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.settlements,
      getReferencedColumn: (t) => t.counterpartyId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SettlementsTableFilterComposer(
            $db: $db,
            $table: $db.settlements,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CounterpartiesTableOrderingComposer
    extends Composer<_$AppDatabase, $CounterpartiesTable> {
  $$CounterpartiesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get phone => $composableBuilder(
    column: $table.phone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CounterpartiesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CounterpartiesTable> {
  $$CounterpartiesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get phone =>
      $composableBuilder(column: $table.phone, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  Expression<T> financialEntriesRefs<T extends Object>(
    Expression<T> Function($$FinancialEntriesTableAnnotationComposer a) f,
  ) {
    final $$FinancialEntriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.financialEntries,
      getReferencedColumn: (t) => t.counterpartyId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FinancialEntriesTableAnnotationComposer(
            $db: $db,
            $table: $db.financialEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> settlementsRefs<T extends Object>(
    Expression<T> Function($$SettlementsTableAnnotationComposer a) f,
  ) {
    final $$SettlementsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.settlements,
      getReferencedColumn: (t) => t.counterpartyId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SettlementsTableAnnotationComposer(
            $db: $db,
            $table: $db.settlements,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CounterpartiesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CounterpartiesTable,
          Counterparty,
          $$CounterpartiesTableFilterComposer,
          $$CounterpartiesTableOrderingComposer,
          $$CounterpartiesTableAnnotationComposer,
          $$CounterpartiesTableCreateCompanionBuilder,
          $$CounterpartiesTableUpdateCompanionBuilder,
          (Counterparty, $$CounterpartiesTableReferences),
          Counterparty,
          PrefetchHooks Function({
            bool financialEntriesRefs,
            bool settlementsRefs,
          })
        > {
  $$CounterpartiesTableTableManager(
    _$AppDatabase db,
    $CounterpartiesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CounterpartiesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CounterpartiesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CounterpartiesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> phone = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CounterpartiesCompanion(
                id: id,
                name: name,
                phone: phone,
                note: note,
                status: status,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                Value<String?> phone = const Value.absent(),
                Value<String?> note = const Value.absent(),
                required String status,
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => CounterpartiesCompanion.insert(
                id: id,
                name: name,
                phone: phone,
                note: note,
                status: status,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CounterpartiesTable, Counterparty>(table),
                  $$CounterpartiesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({financialEntriesRefs = false, settlementsRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (financialEntriesRefs) db.financialEntries,
                    if (settlementsRefs) db.settlements,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (financialEntriesRefs)
                        await $_getPrefetchedData<
                          Counterparty,
                          $CounterpartiesTable,
                          FinancialEntry
                        >(
                          currentTable: table,
                          referencedTable: $$CounterpartiesTableReferences
                              ._financialEntriesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CounterpartiesTableReferences(
                                db,
                                table,
                                p0,
                              ).financialEntriesRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.counterpartyId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (settlementsRefs)
                        await $_getPrefetchedData<
                          Counterparty,
                          $CounterpartiesTable,
                          Settlement
                        >(
                          currentTable: table,
                          referencedTable: $$CounterpartiesTableReferences
                              ._settlementsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CounterpartiesTableReferences(
                                db,
                                table,
                                p0,
                              ).settlementsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.counterpartyId == item.id,
                              ),
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$CounterpartiesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CounterpartiesTable,
      Counterparty,
      $$CounterpartiesTableFilterComposer,
      $$CounterpartiesTableOrderingComposer,
      $$CounterpartiesTableAnnotationComposer,
      $$CounterpartiesTableCreateCompanionBuilder,
      $$CounterpartiesTableUpdateCompanionBuilder,
      (Counterparty, $$CounterpartiesTableReferences),
      Counterparty,
      PrefetchHooks Function({bool financialEntriesRefs, bool settlementsRefs})
    >;
typedef $$FinancialEntriesTableCreateCompanionBuilder =
    FinancialEntriesCompanion Function({
      required String id,
      required String flockId,
      required String category,
      required int amountRial,
      required String direction,
      required DateTime entryDate,
      required String paymentMethod,
      Value<DateTime?> dueDate,
      Value<String?> note,
      required DateTime createdAt,
      Value<String?> counterpartyId,
      Value<String> settlementState,
      Value<int> rowid,
    });
typedef $$FinancialEntriesTableUpdateCompanionBuilder =
    FinancialEntriesCompanion Function({
      Value<String> id,
      Value<String> flockId,
      Value<String> category,
      Value<int> amountRial,
      Value<String> direction,
      Value<DateTime> entryDate,
      Value<String> paymentMethod,
      Value<DateTime?> dueDate,
      Value<String?> note,
      Value<DateTime> createdAt,
      Value<String?> counterpartyId,
      Value<String> settlementState,
      Value<int> rowid,
    });

final class $$FinancialEntriesTableReferences
    extends
        BaseReferences<_$AppDatabase, $FinancialEntriesTable, FinancialEntry> {
  $$FinancialEntriesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $FlocksTable _flockIdTable(_$AppDatabase db) =>
      db.flocks.createAlias('financial_entries__flock_id__flocks__id');

  $$FlocksTableProcessedTableManager get flockId {
    final $_column = $_itemColumn<String>('flock_id')!;

    final manager = $$FlocksTableTableManager(
      $_db,
      $_db.flocks,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_flockIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $CounterpartiesTable _counterpartyIdTable(_$AppDatabase db) => db
      .counterparties
      .createAlias('financial_entries__counterparty_id__counterparties__id');

  $$CounterpartiesTableProcessedTableManager? get counterpartyId {
    final $_column = $_itemColumn<String>('counterparty_id');
    if ($_column == null) return null;
    final manager = $$CounterpartiesTableTableManager(
      $_db,
      $_db.counterparties,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_counterpartyIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$FlockSalesTable, List<FlockSale>>
  _flockSalesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.flockSales,
    aliasName: 'financial_entries__id__flock_sales__financial_entry_id',
  );

  $$FlockSalesTableProcessedTableManager get flockSalesRefs {
    final manager = $$FlockSalesTableTableManager($_db, $_db.flockSales).filter(
      (f) => f.financialEntryId.id.sqlEquals($_itemColumn<String>('id')!),
    );

    final cache = $_typedResult.readTableOrNull(_flockSalesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$SettlementsTable, List<Settlement>>
  _settlementsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.settlements,
    aliasName: 'financial_entries__id__settlements__origin_entry_id',
  );

  $$SettlementsTableProcessedTableManager get settlementsRefs {
    final manager = $$SettlementsTableTableManager(
      $_db,
      $_db.settlements,
    ).filter((f) => f.originEntryId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_settlementsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<
    $SettlementAllocationsTable,
    List<SettlementAllocation>
  >
  _settlementAllocationsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.settlementAllocations,
        aliasName:
            'financial_entries__id__settlement_allocations__financial_entry_id',
      );

  $$SettlementAllocationsTableProcessedTableManager
  get settlementAllocationsRefs {
    final manager =
        $$SettlementAllocationsTableTableManager(
          $_db,
          $_db.settlementAllocations,
        ).filter(
          (f) => f.financialEntryId.id.sqlEquals($_itemColumn<String>('id')!),
        );

    final cache = $_typedResult.readTableOrNull(
      _settlementAllocationsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$FinancialEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $FinancialEntriesTable> {
  $$FinancialEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amountRial => $composableBuilder(
    column: $table.amountRial,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get direction => $composableBuilder(
    column: $table.direction,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get entryDate => $composableBuilder(
    column: $table.entryDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get paymentMethod => $composableBuilder(
    column: $table.paymentMethod,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get dueDate => $composableBuilder(
    column: $table.dueDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get settlementState => $composableBuilder(
    column: $table.settlementState,
    builder: (column) => ColumnFilters(column),
  );

  $$FlocksTableFilterComposer get flockId {
    final $$FlocksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.flockId,
      referencedTable: $db.flocks,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FlocksTableFilterComposer(
            $db: $db,
            $table: $db.flocks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CounterpartiesTableFilterComposer get counterpartyId {
    final $$CounterpartiesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.counterpartyId,
      referencedTable: $db.counterparties,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CounterpartiesTableFilterComposer(
            $db: $db,
            $table: $db.counterparties,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> flockSalesRefs(
    Expression<bool> Function($$FlockSalesTableFilterComposer f) f,
  ) {
    final $$FlockSalesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.flockSales,
      getReferencedColumn: (t) => t.financialEntryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FlockSalesTableFilterComposer(
            $db: $db,
            $table: $db.flockSales,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> settlementsRefs(
    Expression<bool> Function($$SettlementsTableFilterComposer f) f,
  ) {
    final $$SettlementsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.settlements,
      getReferencedColumn: (t) => t.originEntryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SettlementsTableFilterComposer(
            $db: $db,
            $table: $db.settlements,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> settlementAllocationsRefs(
    Expression<bool> Function($$SettlementAllocationsTableFilterComposer f) f,
  ) {
    final $$SettlementAllocationsTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.settlementAllocations,
          getReferencedColumn: (t) => t.financialEntryId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$SettlementAllocationsTableFilterComposer(
                $db: $db,
                $table: $db.settlementAllocations,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$FinancialEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $FinancialEntriesTable> {
  $$FinancialEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amountRial => $composableBuilder(
    column: $table.amountRial,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get direction => $composableBuilder(
    column: $table.direction,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get entryDate => $composableBuilder(
    column: $table.entryDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get paymentMethod => $composableBuilder(
    column: $table.paymentMethod,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get dueDate => $composableBuilder(
    column: $table.dueDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get settlementState => $composableBuilder(
    column: $table.settlementState,
    builder: (column) => ColumnOrderings(column),
  );

  $$FlocksTableOrderingComposer get flockId {
    final $$FlocksTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.flockId,
      referencedTable: $db.flocks,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FlocksTableOrderingComposer(
            $db: $db,
            $table: $db.flocks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CounterpartiesTableOrderingComposer get counterpartyId {
    final $$CounterpartiesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.counterpartyId,
      referencedTable: $db.counterparties,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CounterpartiesTableOrderingComposer(
            $db: $db,
            $table: $db.counterparties,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FinancialEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $FinancialEntriesTable> {
  $$FinancialEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<int> get amountRial => $composableBuilder(
    column: $table.amountRial,
    builder: (column) => column,
  );

  GeneratedColumn<String> get direction =>
      $composableBuilder(column: $table.direction, builder: (column) => column);

  GeneratedColumn<DateTime> get entryDate =>
      $composableBuilder(column: $table.entryDate, builder: (column) => column);

  GeneratedColumn<String> get paymentMethod => $composableBuilder(
    column: $table.paymentMethod,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get dueDate =>
      $composableBuilder(column: $table.dueDate, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get settlementState => $composableBuilder(
    column: $table.settlementState,
    builder: (column) => column,
  );

  $$FlocksTableAnnotationComposer get flockId {
    final $$FlocksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.flockId,
      referencedTable: $db.flocks,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FlocksTableAnnotationComposer(
            $db: $db,
            $table: $db.flocks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CounterpartiesTableAnnotationComposer get counterpartyId {
    final $$CounterpartiesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.counterpartyId,
      referencedTable: $db.counterparties,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CounterpartiesTableAnnotationComposer(
            $db: $db,
            $table: $db.counterparties,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> flockSalesRefs<T extends Object>(
    Expression<T> Function($$FlockSalesTableAnnotationComposer a) f,
  ) {
    final $$FlockSalesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.flockSales,
      getReferencedColumn: (t) => t.financialEntryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FlockSalesTableAnnotationComposer(
            $db: $db,
            $table: $db.flockSales,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> settlementsRefs<T extends Object>(
    Expression<T> Function($$SettlementsTableAnnotationComposer a) f,
  ) {
    final $$SettlementsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.settlements,
      getReferencedColumn: (t) => t.originEntryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SettlementsTableAnnotationComposer(
            $db: $db,
            $table: $db.settlements,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> settlementAllocationsRefs<T extends Object>(
    Expression<T> Function($$SettlementAllocationsTableAnnotationComposer a) f,
  ) {
    final $$SettlementAllocationsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.settlementAllocations,
          getReferencedColumn: (t) => t.financialEntryId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$SettlementAllocationsTableAnnotationComposer(
                $db: $db,
                $table: $db.settlementAllocations,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$FinancialEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $FinancialEntriesTable,
          FinancialEntry,
          $$FinancialEntriesTableFilterComposer,
          $$FinancialEntriesTableOrderingComposer,
          $$FinancialEntriesTableAnnotationComposer,
          $$FinancialEntriesTableCreateCompanionBuilder,
          $$FinancialEntriesTableUpdateCompanionBuilder,
          (FinancialEntry, $$FinancialEntriesTableReferences),
          FinancialEntry,
          PrefetchHooks Function({
            bool flockId,
            bool counterpartyId,
            bool flockSalesRefs,
            bool settlementsRefs,
            bool settlementAllocationsRefs,
          })
        > {
  $$FinancialEntriesTableTableManager(
    _$AppDatabase db,
    $FinancialEntriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FinancialEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FinancialEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FinancialEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> flockId = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<int> amountRial = const Value.absent(),
                Value<String> direction = const Value.absent(),
                Value<DateTime> entryDate = const Value.absent(),
                Value<String> paymentMethod = const Value.absent(),
                Value<DateTime?> dueDate = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<String?> counterpartyId = const Value.absent(),
                Value<String> settlementState = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FinancialEntriesCompanion(
                id: id,
                flockId: flockId,
                category: category,
                amountRial: amountRial,
                direction: direction,
                entryDate: entryDate,
                paymentMethod: paymentMethod,
                dueDate: dueDate,
                note: note,
                createdAt: createdAt,
                counterpartyId: counterpartyId,
                settlementState: settlementState,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String flockId,
                required String category,
                required int amountRial,
                required String direction,
                required DateTime entryDate,
                required String paymentMethod,
                Value<DateTime?> dueDate = const Value.absent(),
                Value<String?> note = const Value.absent(),
                required DateTime createdAt,
                Value<String?> counterpartyId = const Value.absent(),
                Value<String> settlementState = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FinancialEntriesCompanion.insert(
                id: id,
                flockId: flockId,
                category: category,
                amountRial: amountRial,
                direction: direction,
                entryDate: entryDate,
                paymentMethod: paymentMethod,
                dueDate: dueDate,
                note: note,
                createdAt: createdAt,
                counterpartyId: counterpartyId,
                settlementState: settlementState,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$FinancialEntriesTable, FinancialEntry>(table),
                  $$FinancialEntriesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                flockId = false,
                counterpartyId = false,
                flockSalesRefs = false,
                settlementsRefs = false,
                settlementAllocationsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (flockSalesRefs) db.flockSales,
                    if (settlementsRefs) db.settlements,
                    if (settlementAllocationsRefs) db.settlementAllocations,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (flockId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.flockId,
                            referencedTable: $$FinancialEntriesTableReferences
                                ._flockIdTable(db),
                            referencedColumn: $$FinancialEntriesTableReferences
                                ._flockIdTable(db)
                                .id,
                          ) as T;
                        }
                        if (counterpartyId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.counterpartyId,
                            referencedTable: $$FinancialEntriesTableReferences
                                ._counterpartyIdTable(db),
                            referencedColumn: $$FinancialEntriesTableReferences
                                ._counterpartyIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (flockSalesRefs)
                        await $_getPrefetchedData<
                          FinancialEntry,
                          $FinancialEntriesTable,
                          FlockSale
                        >(
                          currentTable: table,
                          referencedTable: $$FinancialEntriesTableReferences
                              ._flockSalesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$FinancialEntriesTableReferences(
                                db,
                                table,
                                p0,
                              ).flockSalesRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.financialEntryId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (settlementsRefs)
                        await $_getPrefetchedData<
                          FinancialEntry,
                          $FinancialEntriesTable,
                          Settlement
                        >(
                          currentTable: table,
                          referencedTable: $$FinancialEntriesTableReferences
                              ._settlementsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$FinancialEntriesTableReferences(
                                db,
                                table,
                                p0,
                              ).settlementsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.originEntryId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (settlementAllocationsRefs)
                        await $_getPrefetchedData<
                          FinancialEntry,
                          $FinancialEntriesTable,
                          SettlementAllocation
                        >(
                          currentTable: table,
                          referencedTable: $$FinancialEntriesTableReferences
                              ._settlementAllocationsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$FinancialEntriesTableReferences(
                                db,
                                table,
                                p0,
                              ).settlementAllocationsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.financialEntryId == item.id,
                              ),
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$FinancialEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $FinancialEntriesTable,
      FinancialEntry,
      $$FinancialEntriesTableFilterComposer,
      $$FinancialEntriesTableOrderingComposer,
      $$FinancialEntriesTableAnnotationComposer,
      $$FinancialEntriesTableCreateCompanionBuilder,
      $$FinancialEntriesTableUpdateCompanionBuilder,
      (FinancialEntry, $$FinancialEntriesTableReferences),
      FinancialEntry,
      PrefetchHooks Function({
        bool flockId,
        bool counterpartyId,
        bool flockSalesRefs,
        bool settlementsRefs,
        bool settlementAllocationsRefs,
      })
    >;
typedef $$FlockSalesTableCreateCompanionBuilder = FlockSalesCompanion Function({
  required String id,
  required String flockId,
  required DateTime saleDate,
  required int birds,
  Value<double?> totalWeightKg,
  required int totalAmountRial,
  required String financialEntryId,
  Value<bool> entryAdopted,
  Value<String?> note,
  required DateTime createdAt,
  required DateTime updatedAt,
  Value<int> rowid,
});
typedef $$FlockSalesTableUpdateCompanionBuilder = FlockSalesCompanion Function({
  Value<String> id,
  Value<String> flockId,
  Value<DateTime> saleDate,
  Value<int> birds,
  Value<double?> totalWeightKg,
  Value<int> totalAmountRial,
  Value<String> financialEntryId,
  Value<bool> entryAdopted,
  Value<String?> note,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

final class $$FlockSalesTableReferences
    extends BaseReferences<_$AppDatabase, $FlockSalesTable, FlockSale> {
  $$FlockSalesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $FlocksTable _flockIdTable(_$AppDatabase db) =>
      db.flocks.createAlias('flock_sales__flock_id__flocks__id');

  $$FlocksTableProcessedTableManager get flockId {
    final $_column = $_itemColumn<String>('flock_id')!;

    final manager = $$FlocksTableTableManager(
      $_db,
      $_db.flocks,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_flockIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $FinancialEntriesTable _financialEntryIdTable(_$AppDatabase db) => db
      .financialEntries
      .createAlias('flock_sales__financial_entry_id__financial_entries__id');

  $$FinancialEntriesTableProcessedTableManager get financialEntryId {
    final $_column = $_itemColumn<String>('financial_entry_id')!;

    final manager = $$FinancialEntriesTableTableManager(
      $_db,
      $_db.financialEntries,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_financialEntryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$FlockSalesTableFilterComposer
    extends Composer<_$AppDatabase, $FlockSalesTable> {
  $$FlockSalesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get saleDate => $composableBuilder(
    column: $table.saleDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get birds => $composableBuilder(
    column: $table.birds,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get totalWeightKg => $composableBuilder(
    column: $table.totalWeightKg,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get totalAmountRial => $composableBuilder(
    column: $table.totalAmountRial,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get entryAdopted => $composableBuilder(
    column: $table.entryAdopted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$FlocksTableFilterComposer get flockId {
    final $$FlocksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.flockId,
      referencedTable: $db.flocks,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FlocksTableFilterComposer(
            $db: $db,
            $table: $db.flocks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$FinancialEntriesTableFilterComposer get financialEntryId {
    final $$FinancialEntriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.financialEntryId,
      referencedTable: $db.financialEntries,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FinancialEntriesTableFilterComposer(
            $db: $db,
            $table: $db.financialEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FlockSalesTableOrderingComposer
    extends Composer<_$AppDatabase, $FlockSalesTable> {
  $$FlockSalesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get saleDate => $composableBuilder(
    column: $table.saleDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get birds => $composableBuilder(
    column: $table.birds,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get totalWeightKg => $composableBuilder(
    column: $table.totalWeightKg,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get totalAmountRial => $composableBuilder(
    column: $table.totalAmountRial,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get entryAdopted => $composableBuilder(
    column: $table.entryAdopted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$FlocksTableOrderingComposer get flockId {
    final $$FlocksTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.flockId,
      referencedTable: $db.flocks,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FlocksTableOrderingComposer(
            $db: $db,
            $table: $db.flocks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$FinancialEntriesTableOrderingComposer get financialEntryId {
    final $$FinancialEntriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.financialEntryId,
      referencedTable: $db.financialEntries,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FinancialEntriesTableOrderingComposer(
            $db: $db,
            $table: $db.financialEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FlockSalesTableAnnotationComposer
    extends Composer<_$AppDatabase, $FlockSalesTable> {
  $$FlockSalesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get saleDate =>
      $composableBuilder(column: $table.saleDate, builder: (column) => column);

  GeneratedColumn<int> get birds =>
      $composableBuilder(column: $table.birds, builder: (column) => column);

  GeneratedColumn<double> get totalWeightKg => $composableBuilder(
    column: $table.totalWeightKg,
    builder: (column) => column,
  );

  GeneratedColumn<int> get totalAmountRial => $composableBuilder(
    column: $table.totalAmountRial,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get entryAdopted => $composableBuilder(
    column: $table.entryAdopted,
    builder: (column) => column,
  );

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$FlocksTableAnnotationComposer get flockId {
    final $$FlocksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.flockId,
      referencedTable: $db.flocks,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FlocksTableAnnotationComposer(
            $db: $db,
            $table: $db.flocks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$FinancialEntriesTableAnnotationComposer get financialEntryId {
    final $$FinancialEntriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.financialEntryId,
      referencedTable: $db.financialEntries,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FinancialEntriesTableAnnotationComposer(
            $db: $db,
            $table: $db.financialEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FlockSalesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $FlockSalesTable,
          FlockSale,
          $$FlockSalesTableFilterComposer,
          $$FlockSalesTableOrderingComposer,
          $$FlockSalesTableAnnotationComposer,
          $$FlockSalesTableCreateCompanionBuilder,
          $$FlockSalesTableUpdateCompanionBuilder,
          (FlockSale, $$FlockSalesTableReferences),
          FlockSale,
          PrefetchHooks Function({bool flockId, bool financialEntryId})
        > {
  $$FlockSalesTableTableManager(_$AppDatabase db, $FlockSalesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FlockSalesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FlockSalesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FlockSalesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> flockId = const Value.absent(),
                Value<DateTime> saleDate = const Value.absent(),
                Value<int> birds = const Value.absent(),
                Value<double?> totalWeightKg = const Value.absent(),
                Value<int> totalAmountRial = const Value.absent(),
                Value<String> financialEntryId = const Value.absent(),
                Value<bool> entryAdopted = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FlockSalesCompanion(
                id: id,
                flockId: flockId,
                saleDate: saleDate,
                birds: birds,
                totalWeightKg: totalWeightKg,
                totalAmountRial: totalAmountRial,
                financialEntryId: financialEntryId,
                entryAdopted: entryAdopted,
                note: note,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String flockId,
                required DateTime saleDate,
                required int birds,
                Value<double?> totalWeightKg = const Value.absent(),
                required int totalAmountRial,
                required String financialEntryId,
                Value<bool> entryAdopted = const Value.absent(),
                Value<String?> note = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => FlockSalesCompanion.insert(
                id: id,
                flockId: flockId,
                saleDate: saleDate,
                birds: birds,
                totalWeightKg: totalWeightKg,
                totalAmountRial: totalAmountRial,
                financialEntryId: financialEntryId,
                entryAdopted: entryAdopted,
                note: note,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$FlockSalesTable, FlockSale>(table),
                  $$FlockSalesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({flockId = false, financialEntryId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (flockId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.flockId,
                        referencedTable: $$FlockSalesTableReferences
                            ._flockIdTable(db),
                        referencedColumn: $$FlockSalesTableReferences
                            ._flockIdTable(db)
                            .id,
                      ) as T;
                    }
                    if (financialEntryId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.financialEntryId,
                        referencedTable: $$FlockSalesTableReferences
                            ._financialEntryIdTable(db),
                        referencedColumn: $$FlockSalesTableReferences
                            ._financialEntryIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$FlockSalesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $FlockSalesTable,
      FlockSale,
      $$FlockSalesTableFilterComposer,
      $$FlockSalesTableOrderingComposer,
      $$FlockSalesTableAnnotationComposer,
      $$FlockSalesTableCreateCompanionBuilder,
      $$FlockSalesTableUpdateCompanionBuilder,
      (FlockSale, $$FlockSalesTableReferences),
      FlockSale,
      PrefetchHooks Function({bool flockId, bool financialEntryId})
    >;
typedef $$SettlementsTableCreateCompanionBuilder =
    SettlementsCompanion Function({
      required String id,
      required String direction,
      Value<String?> counterpartyId,
      required DateTime settledOn,
      required int amountRial,
      required String method,
      Value<String?> note,
      Value<String?> originEntryId,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$SettlementsTableUpdateCompanionBuilder =
    SettlementsCompanion Function({
      Value<String> id,
      Value<String> direction,
      Value<String?> counterpartyId,
      Value<DateTime> settledOn,
      Value<int> amountRial,
      Value<String> method,
      Value<String?> note,
      Value<String?> originEntryId,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

final class $$SettlementsTableReferences
    extends BaseReferences<_$AppDatabase, $SettlementsTable, Settlement> {
  $$SettlementsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $CounterpartiesTable _counterpartyIdTable(_$AppDatabase db) => db
      .counterparties
      .createAlias('settlements__counterparty_id__counterparties__id');

  $$CounterpartiesTableProcessedTableManager? get counterpartyId {
    final $_column = $_itemColumn<String>('counterparty_id');
    if ($_column == null) return null;
    final manager = $$CounterpartiesTableTableManager(
      $_db,
      $_db.counterparties,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_counterpartyIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $FinancialEntriesTable _originEntryIdTable(_$AppDatabase db) => db
      .financialEntries
      .createAlias('settlements__origin_entry_id__financial_entries__id');

  $$FinancialEntriesTableProcessedTableManager? get originEntryId {
    final $_column = $_itemColumn<String>('origin_entry_id');
    if ($_column == null) return null;
    final manager = $$FinancialEntriesTableTableManager(
      $_db,
      $_db.financialEntries,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_originEntryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<
    $SettlementAllocationsTable,
    List<SettlementAllocation>
  >
  _settlementAllocationsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.settlementAllocations,
        aliasName: 'settlements__id__settlement_allocations__settlement_id',
      );

  $$SettlementAllocationsTableProcessedTableManager
  get settlementAllocationsRefs {
    final manager = $$SettlementAllocationsTableTableManager(
      $_db,
      $_db.settlementAllocations,
    ).filter((f) => f.settlementId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _settlementAllocationsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$SettlementsTableFilterComposer
    extends Composer<_$AppDatabase, $SettlementsTable> {
  $$SettlementsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get direction => $composableBuilder(
    column: $table.direction,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get settledOn => $composableBuilder(
    column: $table.settledOn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amountRial => $composableBuilder(
    column: $table.amountRial,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get method => $composableBuilder(
    column: $table.method,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$CounterpartiesTableFilterComposer get counterpartyId {
    final $$CounterpartiesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.counterpartyId,
      referencedTable: $db.counterparties,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CounterpartiesTableFilterComposer(
            $db: $db,
            $table: $db.counterparties,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$FinancialEntriesTableFilterComposer get originEntryId {
    final $$FinancialEntriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.originEntryId,
      referencedTable: $db.financialEntries,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FinancialEntriesTableFilterComposer(
            $db: $db,
            $table: $db.financialEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> settlementAllocationsRefs(
    Expression<bool> Function($$SettlementAllocationsTableFilterComposer f) f,
  ) {
    final $$SettlementAllocationsTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.settlementAllocations,
          getReferencedColumn: (t) => t.settlementId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$SettlementAllocationsTableFilterComposer(
                $db: $db,
                $table: $db.settlementAllocations,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$SettlementsTableOrderingComposer
    extends Composer<_$AppDatabase, $SettlementsTable> {
  $$SettlementsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get direction => $composableBuilder(
    column: $table.direction,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get settledOn => $composableBuilder(
    column: $table.settledOn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amountRial => $composableBuilder(
    column: $table.amountRial,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get method => $composableBuilder(
    column: $table.method,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$CounterpartiesTableOrderingComposer get counterpartyId {
    final $$CounterpartiesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.counterpartyId,
      referencedTable: $db.counterparties,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CounterpartiesTableOrderingComposer(
            $db: $db,
            $table: $db.counterparties,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$FinancialEntriesTableOrderingComposer get originEntryId {
    final $$FinancialEntriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.originEntryId,
      referencedTable: $db.financialEntries,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FinancialEntriesTableOrderingComposer(
            $db: $db,
            $table: $db.financialEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SettlementsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SettlementsTable> {
  $$SettlementsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get direction =>
      $composableBuilder(column: $table.direction, builder: (column) => column);

  GeneratedColumn<DateTime> get settledOn =>
      $composableBuilder(column: $table.settledOn, builder: (column) => column);

  GeneratedColumn<int> get amountRial => $composableBuilder(
    column: $table.amountRial,
    builder: (column) => column,
  );

  GeneratedColumn<String> get method =>
      $composableBuilder(column: $table.method, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$CounterpartiesTableAnnotationComposer get counterpartyId {
    final $$CounterpartiesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.counterpartyId,
      referencedTable: $db.counterparties,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CounterpartiesTableAnnotationComposer(
            $db: $db,
            $table: $db.counterparties,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$FinancialEntriesTableAnnotationComposer get originEntryId {
    final $$FinancialEntriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.originEntryId,
      referencedTable: $db.financialEntries,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FinancialEntriesTableAnnotationComposer(
            $db: $db,
            $table: $db.financialEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> settlementAllocationsRefs<T extends Object>(
    Expression<T> Function($$SettlementAllocationsTableAnnotationComposer a) f,
  ) {
    final $$SettlementAllocationsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.settlementAllocations,
          getReferencedColumn: (t) => t.settlementId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$SettlementAllocationsTableAnnotationComposer(
                $db: $db,
                $table: $db.settlementAllocations,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$SettlementsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SettlementsTable,
          Settlement,
          $$SettlementsTableFilterComposer,
          $$SettlementsTableOrderingComposer,
          $$SettlementsTableAnnotationComposer,
          $$SettlementsTableCreateCompanionBuilder,
          $$SettlementsTableUpdateCompanionBuilder,
          (Settlement, $$SettlementsTableReferences),
          Settlement,
          PrefetchHooks Function({
            bool counterpartyId,
            bool originEntryId,
            bool settlementAllocationsRefs,
          })
        > {
  $$SettlementsTableTableManager(_$AppDatabase db, $SettlementsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SettlementsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SettlementsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SettlementsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> direction = const Value.absent(),
                Value<String?> counterpartyId = const Value.absent(),
                Value<DateTime> settledOn = const Value.absent(),
                Value<int> amountRial = const Value.absent(),
                Value<String> method = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<String?> originEntryId = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SettlementsCompanion(
                id: id,
                direction: direction,
                counterpartyId: counterpartyId,
                settledOn: settledOn,
                amountRial: amountRial,
                method: method,
                note: note,
                originEntryId: originEntryId,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String direction,
                Value<String?> counterpartyId = const Value.absent(),
                required DateTime settledOn,
                required int amountRial,
                required String method,
                Value<String?> note = const Value.absent(),
                Value<String?> originEntryId = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => SettlementsCompanion.insert(
                id: id,
                direction: direction,
                counterpartyId: counterpartyId,
                settledOn: settledOn,
                amountRial: amountRial,
                method: method,
                note: note,
                originEntryId: originEntryId,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SettlementsTable, Settlement>(table),
                  $$SettlementsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                counterpartyId = false,
                originEntryId = false,
                settlementAllocationsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (settlementAllocationsRefs) db.settlementAllocations,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (counterpartyId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.counterpartyId,
                            referencedTable: $$SettlementsTableReferences
                                ._counterpartyIdTable(db),
                            referencedColumn: $$SettlementsTableReferences
                                ._counterpartyIdTable(db)
                                .id,
                          ) as T;
                        }
                        if (originEntryId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.originEntryId,
                            referencedTable: $$SettlementsTableReferences
                                ._originEntryIdTable(db),
                            referencedColumn: $$SettlementsTableReferences
                                ._originEntryIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (settlementAllocationsRefs)
                        await $_getPrefetchedData<
                          Settlement,
                          $SettlementsTable,
                          SettlementAllocation
                        >(
                          currentTable: table,
                          referencedTable: $$SettlementsTableReferences
                              ._settlementAllocationsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$SettlementsTableReferences(
                                db,
                                table,
                                p0,
                              ).settlementAllocationsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.settlementId == item.id,
                              ),
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$SettlementsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SettlementsTable,
      Settlement,
      $$SettlementsTableFilterComposer,
      $$SettlementsTableOrderingComposer,
      $$SettlementsTableAnnotationComposer,
      $$SettlementsTableCreateCompanionBuilder,
      $$SettlementsTableUpdateCompanionBuilder,
      (Settlement, $$SettlementsTableReferences),
      Settlement,
      PrefetchHooks Function({
        bool counterpartyId,
        bool originEntryId,
        bool settlementAllocationsRefs,
      })
    >;
typedef $$SettlementAllocationsTableCreateCompanionBuilder =
    SettlementAllocationsCompanion Function({
      required String id,
      required String settlementId,
      required String financialEntryId,
      required int amountRial,
      Value<int> rowid,
    });
typedef $$SettlementAllocationsTableUpdateCompanionBuilder =
    SettlementAllocationsCompanion Function({
      Value<String> id,
      Value<String> settlementId,
      Value<String> financialEntryId,
      Value<int> amountRial,
      Value<int> rowid,
    });

final class $$SettlementAllocationsTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $SettlementAllocationsTable,
          SettlementAllocation
        > {
  $$SettlementAllocationsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $SettlementsTable _settlementIdTable(_$AppDatabase db) => db
      .settlements
      .createAlias('settlement_allocations__settlement_id__settlements__id');

  $$SettlementsTableProcessedTableManager get settlementId {
    final $_column = $_itemColumn<String>('settlement_id')!;

    final manager = $$SettlementsTableTableManager(
      $_db,
      $_db.settlements,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_settlementIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $FinancialEntriesTable _financialEntryIdTable(_$AppDatabase db) =>
      db.financialEntries.createAlias(
        'settlement_allocations__financial_entry_id__financial_entries__id',
      );

  $$FinancialEntriesTableProcessedTableManager get financialEntryId {
    final $_column = $_itemColumn<String>('financial_entry_id')!;

    final manager = $$FinancialEntriesTableTableManager(
      $_db,
      $_db.financialEntries,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_financialEntryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$SettlementAllocationsTableFilterComposer
    extends Composer<_$AppDatabase, $SettlementAllocationsTable> {
  $$SettlementAllocationsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amountRial => $composableBuilder(
    column: $table.amountRial,
    builder: (column) => ColumnFilters(column),
  );

  $$SettlementsTableFilterComposer get settlementId {
    final $$SettlementsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.settlementId,
      referencedTable: $db.settlements,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SettlementsTableFilterComposer(
            $db: $db,
            $table: $db.settlements,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$FinancialEntriesTableFilterComposer get financialEntryId {
    final $$FinancialEntriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.financialEntryId,
      referencedTable: $db.financialEntries,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FinancialEntriesTableFilterComposer(
            $db: $db,
            $table: $db.financialEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SettlementAllocationsTableOrderingComposer
    extends Composer<_$AppDatabase, $SettlementAllocationsTable> {
  $$SettlementAllocationsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amountRial => $composableBuilder(
    column: $table.amountRial,
    builder: (column) => ColumnOrderings(column),
  );

  $$SettlementsTableOrderingComposer get settlementId {
    final $$SettlementsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.settlementId,
      referencedTable: $db.settlements,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SettlementsTableOrderingComposer(
            $db: $db,
            $table: $db.settlements,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$FinancialEntriesTableOrderingComposer get financialEntryId {
    final $$FinancialEntriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.financialEntryId,
      referencedTable: $db.financialEntries,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FinancialEntriesTableOrderingComposer(
            $db: $db,
            $table: $db.financialEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SettlementAllocationsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SettlementAllocationsTable> {
  $$SettlementAllocationsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get amountRial => $composableBuilder(
    column: $table.amountRial,
    builder: (column) => column,
  );

  $$SettlementsTableAnnotationComposer get settlementId {
    final $$SettlementsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.settlementId,
      referencedTable: $db.settlements,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SettlementsTableAnnotationComposer(
            $db: $db,
            $table: $db.settlements,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$FinancialEntriesTableAnnotationComposer get financialEntryId {
    final $$FinancialEntriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.financialEntryId,
      referencedTable: $db.financialEntries,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FinancialEntriesTableAnnotationComposer(
            $db: $db,
            $table: $db.financialEntries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SettlementAllocationsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SettlementAllocationsTable,
          SettlementAllocation,
          $$SettlementAllocationsTableFilterComposer,
          $$SettlementAllocationsTableOrderingComposer,
          $$SettlementAllocationsTableAnnotationComposer,
          $$SettlementAllocationsTableCreateCompanionBuilder,
          $$SettlementAllocationsTableUpdateCompanionBuilder,
          (SettlementAllocation, $$SettlementAllocationsTableReferences),
          SettlementAllocation,
          PrefetchHooks Function({bool settlementId, bool financialEntryId})
        > {
  $$SettlementAllocationsTableTableManager(
    _$AppDatabase db,
    $SettlementAllocationsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SettlementAllocationsTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$SettlementAllocationsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$SettlementAllocationsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> settlementId = const Value.absent(),
                Value<String> financialEntryId = const Value.absent(),
                Value<int> amountRial = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SettlementAllocationsCompanion(
                id: id,
                settlementId: settlementId,
                financialEntryId: financialEntryId,
                amountRial: amountRial,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String settlementId,
                required String financialEntryId,
                required int amountRial,
                Value<int> rowid = const Value.absent(),
              }) => SettlementAllocationsCompanion.insert(
                id: id,
                settlementId: settlementId,
                financialEntryId: financialEntryId,
                amountRial: amountRial,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $SettlementAllocationsTable,
                    SettlementAllocation
                  >(table),
                  $$SettlementAllocationsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({settlementId = false, financialEntryId = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (settlementId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.settlementId,
                            referencedTable:
                                $$SettlementAllocationsTableReferences
                                    ._settlementIdTable(db),
                            referencedColumn:
                                $$SettlementAllocationsTableReferences
                                    ._settlementIdTable(db)
                                    .id,
                          ) as T;
                        }
                        if (financialEntryId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.financialEntryId,
                            referencedTable:
                                $$SettlementAllocationsTableReferences
                                    ._financialEntryIdTable(db),
                            referencedColumn:
                                $$SettlementAllocationsTableReferences
                                    ._financialEntryIdTable(db)
                                    .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [];
                  },
                );
              },
        ),
      );
}

typedef $$SettlementAllocationsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SettlementAllocationsTable,
      SettlementAllocation,
      $$SettlementAllocationsTableFilterComposer,
      $$SettlementAllocationsTableOrderingComposer,
      $$SettlementAllocationsTableAnnotationComposer,
      $$SettlementAllocationsTableCreateCompanionBuilder,
      $$SettlementAllocationsTableUpdateCompanionBuilder,
      (SettlementAllocation, $$SettlementAllocationsTableReferences),
      SettlementAllocation,
      PrefetchHooks Function({bool settlementId, bool financialEntryId})
    >;
typedef $$ScheduleItemsTableCreateCompanionBuilder =
    ScheduleItemsCompanion Function({
      required String id,
      required String flockId,
      required String kind,
      required String title,
      required DateTime scheduledAt,
      required String status,
      Value<DateTime?> completedAt,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$ScheduleItemsTableUpdateCompanionBuilder =
    ScheduleItemsCompanion Function({
      Value<String> id,
      Value<String> flockId,
      Value<String> kind,
      Value<String> title,
      Value<DateTime> scheduledAt,
      Value<String> status,
      Value<DateTime?> completedAt,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

final class $$ScheduleItemsTableReferences
    extends BaseReferences<_$AppDatabase, $ScheduleItemsTable, ScheduleItem> {
  $$ScheduleItemsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $FlocksTable _flockIdTable(_$AppDatabase db) =>
      db.flocks.createAlias('schedule_items__flock_id__flocks__id');

  $$FlocksTableProcessedTableManager get flockId {
    final $_column = $_itemColumn<String>('flock_id')!;

    final manager = $$FlocksTableTableManager(
      $_db,
      $_db.flocks,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_flockIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<
    $NotificationRecordsTable,
    List<NotificationRecord>
  >
  _notificationRecordsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.notificationRecords,
        aliasName: 'schedule_items__id__notification_records__schedule_item_id',
      );

  $$NotificationRecordsTableProcessedTableManager get notificationRecordsRefs {
    final manager = $$NotificationRecordsTableTableManager(
      $_db,
      $_db.notificationRecords,
    ).filter((f) => f.scheduleItemId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _notificationRecordsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$ScheduleItemsTableFilterComposer
    extends Composer<_$AppDatabase, $ScheduleItemsTable> {
  $$ScheduleItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get scheduledAt => $composableBuilder(
    column: $table.scheduledAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$FlocksTableFilterComposer get flockId {
    final $$FlocksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.flockId,
      referencedTable: $db.flocks,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FlocksTableFilterComposer(
            $db: $db,
            $table: $db.flocks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> notificationRecordsRefs(
    Expression<bool> Function($$NotificationRecordsTableFilterComposer f) f,
  ) {
    final $$NotificationRecordsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.notificationRecords,
      getReferencedColumn: (t) => t.scheduleItemId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$NotificationRecordsTableFilterComposer(
            $db: $db,
            $table: $db.notificationRecords,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ScheduleItemsTableOrderingComposer
    extends Composer<_$AppDatabase, $ScheduleItemsTable> {
  $$ScheduleItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get scheduledAt => $composableBuilder(
    column: $table.scheduledAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$FlocksTableOrderingComposer get flockId {
    final $$FlocksTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.flockId,
      referencedTable: $db.flocks,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FlocksTableOrderingComposer(
            $db: $db,
            $table: $db.flocks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ScheduleItemsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ScheduleItemsTable> {
  $$ScheduleItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<DateTime> get scheduledAt => $composableBuilder(
    column: $table.scheduledAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$FlocksTableAnnotationComposer get flockId {
    final $$FlocksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.flockId,
      referencedTable: $db.flocks,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FlocksTableAnnotationComposer(
            $db: $db,
            $table: $db.flocks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> notificationRecordsRefs<T extends Object>(
    Expression<T> Function($$NotificationRecordsTableAnnotationComposer a) f,
  ) {
    final $$NotificationRecordsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.notificationRecords,
          getReferencedColumn: (t) => t.scheduleItemId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$NotificationRecordsTableAnnotationComposer(
                $db: $db,
                $table: $db.notificationRecords,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$ScheduleItemsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ScheduleItemsTable,
          ScheduleItem,
          $$ScheduleItemsTableFilterComposer,
          $$ScheduleItemsTableOrderingComposer,
          $$ScheduleItemsTableAnnotationComposer,
          $$ScheduleItemsTableCreateCompanionBuilder,
          $$ScheduleItemsTableUpdateCompanionBuilder,
          (ScheduleItem, $$ScheduleItemsTableReferences),
          ScheduleItem,
          PrefetchHooks Function({bool flockId, bool notificationRecordsRefs})
        > {
  $$ScheduleItemsTableTableManager(_$AppDatabase db, $ScheduleItemsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ScheduleItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ScheduleItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ScheduleItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> flockId = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<DateTime> scheduledAt = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<DateTime?> completedAt = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ScheduleItemsCompanion(
                id: id,
                flockId: flockId,
                kind: kind,
                title: title,
                scheduledAt: scheduledAt,
                status: status,
                completedAt: completedAt,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String flockId,
                required String kind,
                required String title,
                required DateTime scheduledAt,
                required String status,
                Value<DateTime?> completedAt = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => ScheduleItemsCompanion.insert(
                id: id,
                flockId: flockId,
                kind: kind,
                title: title,
                scheduledAt: scheduledAt,
                status: status,
                completedAt: completedAt,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ScheduleItemsTable, ScheduleItem>(table),
                  $$ScheduleItemsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({flockId = false, notificationRecordsRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (notificationRecordsRefs) db.notificationRecords,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (flockId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.flockId,
                            referencedTable: $$ScheduleItemsTableReferences
                                ._flockIdTable(db),
                            referencedColumn: $$ScheduleItemsTableReferences
                                ._flockIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (notificationRecordsRefs)
                        await $_getPrefetchedData<
                          ScheduleItem,
                          $ScheduleItemsTable,
                          NotificationRecord
                        >(
                          currentTable: table,
                          referencedTable: $$ScheduleItemsTableReferences
                              ._notificationRecordsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ScheduleItemsTableReferences(
                                db,
                                table,
                                p0,
                              ).notificationRecordsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.scheduleItemId == item.id,
                              ),
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$ScheduleItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ScheduleItemsTable,
      ScheduleItem,
      $$ScheduleItemsTableFilterComposer,
      $$ScheduleItemsTableOrderingComposer,
      $$ScheduleItemsTableAnnotationComposer,
      $$ScheduleItemsTableCreateCompanionBuilder,
      $$ScheduleItemsTableUpdateCompanionBuilder,
      (ScheduleItem, $$ScheduleItemsTableReferences),
      ScheduleItem,
      PrefetchHooks Function({bool flockId, bool notificationRecordsRefs})
    >;
typedef $$NotificationRecordsTableCreateCompanionBuilder =
    NotificationRecordsCompanion Function({
      required String id,
      required String scheduleItemId,
      required int platformNotificationId,
      required String operation,
      required DateTime createdAt,
      Value<int> rowid,
    });
typedef $$NotificationRecordsTableUpdateCompanionBuilder =
    NotificationRecordsCompanion Function({
      Value<String> id,
      Value<String> scheduleItemId,
      Value<int> platformNotificationId,
      Value<String> operation,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

final class $$NotificationRecordsTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $NotificationRecordsTable,
          NotificationRecord
        > {
  $$NotificationRecordsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $ScheduleItemsTable _scheduleItemIdTable(_$AppDatabase db) =>
      db.scheduleItems.createAlias(
        'notification_records__schedule_item_id__schedule_items__id',
      );

  $$ScheduleItemsTableProcessedTableManager get scheduleItemId {
    final $_column = $_itemColumn<String>('schedule_item_id')!;

    final manager = $$ScheduleItemsTableTableManager(
      $_db,
      $_db.scheduleItems,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_scheduleItemIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$NotificationRecordsTableFilterComposer
    extends Composer<_$AppDatabase, $NotificationRecordsTable> {
  $$NotificationRecordsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get platformNotificationId => $composableBuilder(
    column: $table.platformNotificationId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get operation => $composableBuilder(
    column: $table.operation,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$ScheduleItemsTableFilterComposer get scheduleItemId {
    final $$ScheduleItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.scheduleItemId,
      referencedTable: $db.scheduleItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ScheduleItemsTableFilterComposer(
            $db: $db,
            $table: $db.scheduleItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$NotificationRecordsTableOrderingComposer
    extends Composer<_$AppDatabase, $NotificationRecordsTable> {
  $$NotificationRecordsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get platformNotificationId => $composableBuilder(
    column: $table.platformNotificationId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get operation => $composableBuilder(
    column: $table.operation,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$ScheduleItemsTableOrderingComposer get scheduleItemId {
    final $$ScheduleItemsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.scheduleItemId,
      referencedTable: $db.scheduleItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ScheduleItemsTableOrderingComposer(
            $db: $db,
            $table: $db.scheduleItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$NotificationRecordsTableAnnotationComposer
    extends Composer<_$AppDatabase, $NotificationRecordsTable> {
  $$NotificationRecordsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get platformNotificationId => $composableBuilder(
    column: $table.platformNotificationId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get operation =>
      $composableBuilder(column: $table.operation, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$ScheduleItemsTableAnnotationComposer get scheduleItemId {
    final $$ScheduleItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.scheduleItemId,
      referencedTable: $db.scheduleItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ScheduleItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.scheduleItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$NotificationRecordsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $NotificationRecordsTable,
          NotificationRecord,
          $$NotificationRecordsTableFilterComposer,
          $$NotificationRecordsTableOrderingComposer,
          $$NotificationRecordsTableAnnotationComposer,
          $$NotificationRecordsTableCreateCompanionBuilder,
          $$NotificationRecordsTableUpdateCompanionBuilder,
          (NotificationRecord, $$NotificationRecordsTableReferences),
          NotificationRecord,
          PrefetchHooks Function({bool scheduleItemId})
        > {
  $$NotificationRecordsTableTableManager(
    _$AppDatabase db,
    $NotificationRecordsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$NotificationRecordsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$NotificationRecordsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$NotificationRecordsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> scheduleItemId = const Value.absent(),
                Value<int> platformNotificationId = const Value.absent(),
                Value<String> operation = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => NotificationRecordsCompanion(
                id: id,
                scheduleItemId: scheduleItemId,
                platformNotificationId: platformNotificationId,
                operation: operation,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String scheduleItemId,
                required int platformNotificationId,
                required String operation,
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => NotificationRecordsCompanion.insert(
                id: id,
                scheduleItemId: scheduleItemId,
                platformNotificationId: platformNotificationId,
                operation: operation,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$NotificationRecordsTable, NotificationRecord>(
                    table,
                  ),
                  $$NotificationRecordsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({scheduleItemId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (scheduleItemId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.scheduleItemId,
                        referencedTable: $$NotificationRecordsTableReferences
                            ._scheduleItemIdTable(db),
                        referencedColumn: $$NotificationRecordsTableReferences
                            ._scheduleItemIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$NotificationRecordsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $NotificationRecordsTable,
      NotificationRecord,
      $$NotificationRecordsTableFilterComposer,
      $$NotificationRecordsTableOrderingComposer,
      $$NotificationRecordsTableAnnotationComposer,
      $$NotificationRecordsTableCreateCompanionBuilder,
      $$NotificationRecordsTableUpdateCompanionBuilder,
      (NotificationRecord, $$NotificationRecordsTableReferences),
      NotificationRecord,
      PrefetchHooks Function({bool scheduleItemId})
    >;
typedef $$BackupRecordsTableCreateCompanionBuilder =
    BackupRecordsCompanion Function({
      required String id,
      required DateTime exportedAt,
      required int formatVersion,
      required String fileName,
      Value<int> rowid,
    });
typedef $$BackupRecordsTableUpdateCompanionBuilder =
    BackupRecordsCompanion Function({
      Value<String> id,
      Value<DateTime> exportedAt,
      Value<int> formatVersion,
      Value<String> fileName,
      Value<int> rowid,
    });

class $$BackupRecordsTableFilterComposer
    extends Composer<_$AppDatabase, $BackupRecordsTable> {
  $$BackupRecordsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get exportedAt => $composableBuilder(
    column: $table.exportedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get formatVersion => $composableBuilder(
    column: $table.formatVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fileName => $composableBuilder(
    column: $table.fileName,
    builder: (column) => ColumnFilters(column),
  );
}

class $$BackupRecordsTableOrderingComposer
    extends Composer<_$AppDatabase, $BackupRecordsTable> {
  $$BackupRecordsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get exportedAt => $composableBuilder(
    column: $table.exportedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get formatVersion => $composableBuilder(
    column: $table.formatVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fileName => $composableBuilder(
    column: $table.fileName,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$BackupRecordsTableAnnotationComposer
    extends Composer<_$AppDatabase, $BackupRecordsTable> {
  $$BackupRecordsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get exportedAt => $composableBuilder(
    column: $table.exportedAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get formatVersion => $composableBuilder(
    column: $table.formatVersion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get fileName =>
      $composableBuilder(column: $table.fileName, builder: (column) => column);
}

class $$BackupRecordsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BackupRecordsTable,
          BackupRecord,
          $$BackupRecordsTableFilterComposer,
          $$BackupRecordsTableOrderingComposer,
          $$BackupRecordsTableAnnotationComposer,
          $$BackupRecordsTableCreateCompanionBuilder,
          $$BackupRecordsTableUpdateCompanionBuilder,
          (
            BackupRecord,
            BaseReferences<_$AppDatabase, $BackupRecordsTable, BackupRecord>,
          ),
          BackupRecord,
          PrefetchHooks Function()
        > {
  $$BackupRecordsTableTableManager(_$AppDatabase db, $BackupRecordsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BackupRecordsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BackupRecordsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BackupRecordsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<DateTime> exportedAt = const Value.absent(),
                Value<int> formatVersion = const Value.absent(),
                Value<String> fileName = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BackupRecordsCompanion(
                id: id,
                exportedAt: exportedAt,
                formatVersion: formatVersion,
                fileName: fileName,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required DateTime exportedAt,
                required int formatVersion,
                required String fileName,
                Value<int> rowid = const Value.absent(),
              }) => BackupRecordsCompanion.insert(
                id: id,
                exportedAt: exportedAt,
                formatVersion: formatVersion,
                fileName: fileName,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$BackupRecordsTable, BackupRecord>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $BackupRecordsTable,
                    BackupRecord
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$BackupRecordsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BackupRecordsTable,
      BackupRecord,
      $$BackupRecordsTableFilterComposer,
      $$BackupRecordsTableOrderingComposer,
      $$BackupRecordsTableAnnotationComposer,
      $$BackupRecordsTableCreateCompanionBuilder,
      $$BackupRecordsTableUpdateCompanionBuilder,
      (
        BackupRecord,
        BaseReferences<_$AppDatabase, $BackupRecordsTable, BackupRecord>,
      ),
      BackupRecord,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$AppProfilesTableTableManager get appProfiles =>
      $$AppProfilesTableTableManager(_db, _db.appProfiles);
  $$FarmsTableTableManager get farms =>
      $$FarmsTableTableManager(_db, _db.farms);
  $$FlocksTableTableManager get flocks =>
      $$FlocksTableTableManager(_db, _db.flocks);
  $$DailyFlockLogsTableTableManager get dailyFlockLogs =>
      $$DailyFlockLogsTableTableManager(_db, _db.dailyFlockLogs);
  $$FlockCloseoutsTableTableManager get flockCloseouts =>
      $$FlockCloseoutsTableTableManager(_db, _db.flockCloseouts);
  $$CounterpartiesTableTableManager get counterparties =>
      $$CounterpartiesTableTableManager(_db, _db.counterparties);
  $$FinancialEntriesTableTableManager get financialEntries =>
      $$FinancialEntriesTableTableManager(_db, _db.financialEntries);
  $$FlockSalesTableTableManager get flockSales =>
      $$FlockSalesTableTableManager(_db, _db.flockSales);
  $$SettlementsTableTableManager get settlements =>
      $$SettlementsTableTableManager(_db, _db.settlements);
  $$SettlementAllocationsTableTableManager get settlementAllocations =>
      $$SettlementAllocationsTableTableManager(_db, _db.settlementAllocations);
  $$ScheduleItemsTableTableManager get scheduleItems =>
      $$ScheduleItemsTableTableManager(_db, _db.scheduleItems);
  $$NotificationRecordsTableTableManager get notificationRecords =>
      $$NotificationRecordsTableTableManager(_db, _db.notificationRecords);
  $$BackupRecordsTableTableManager get backupRecords =>
      $$BackupRecordsTableTableManager(_db, _db.backupRecords);
}
