import 'package:drift/drift.dart';

enum AppProfileCurrency {
  toman,
  rial;

  static AppProfileCurrency parse(String value) {
    return switch (value) {
      'toman' => AppProfileCurrency.toman,
      'rial' => AppProfileCurrency.rial,
      _ => throw FormatException('Unsupported currency unit: $value'),
    };
  }

  String get storageValue => name;
}

enum AppProfileFeedUnit {
  kilogram,
  gram,
  tonne;

  static AppProfileFeedUnit parse(String value) {
    return switch (value) {
      'kilogram' => AppProfileFeedUnit.kilogram,
      'gram' => AppProfileFeedUnit.gram,
      'tonne' => AppProfileFeedUnit.tonne,
      _ => throw FormatException('Unsupported feed unit: $value'),
    };
  }

  String get storageValue => name;
}

enum AppProfileWaterUnit {
  liter,
  milliliter;

  static AppProfileWaterUnit parse(String value) {
    return switch (value) {
      'liter' => AppProfileWaterUnit.liter,
      'milliliter' => AppProfileWaterUnit.milliliter,
      _ => throw FormatException('Unsupported water unit: $value'),
    };
  }

  String get storageValue => name;
}

class AppProfiles extends Table {
  TextColumn get id => text()();

  TextColumn get displayName => text()();

  TextColumn get currencyUnit => text().withDefault(const Constant('rial'))();

  TextColumn get feedUnit => text().withDefault(const Constant('kilogram'))();

  TextColumn get waterUnit => text().withDefault(const Constant('liter'))();

  TextColumn get locale => text().withDefault(const Constant('fa'))();

  BoolColumn get biometricEnabled =>
      boolean().withDefault(const Constant(false))();

  DateTimeColumn get createdAt => dateTime()();

  DateTimeColumn get updatedAt => dateTime()();

  IntColumn get schemaVersion => integer().withDefault(const Constant(1))();

  TextColumn get lastSelectedFarmId => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// A poultry farm (site). `kind` is `'owned' | 'rented' | 'unspecified'` and
/// `status` is `'active' | 'archived'`; both are validated above the schema.
class Farms extends Table {
  TextColumn get id => text()();

  TextColumn get name => text()();

  TextColumn get kind => text()();

  TextColumn get status => text()();

  DateTimeColumn get createdAt => dateTime()();

  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@TableIndex.sql(
  'CREATE UNIQUE INDEX one_active_flock_per_farm '
  "ON flocks (farm_id) WHERE status = 'active'",
)
class Flocks extends Table {
  TextColumn get id => text()();

  TextColumn get farmId => text().references(Farms, #id)();

  TextColumn get name => text()();

  IntColumn get initialBirds => integer()();

  DateTimeColumn get arrivalDate => dateTime()();

  TextColumn get status => text()();

  DateTimeColumn get createdAt => dateTime()();

  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class DailyFlockLogs extends Table {
  TextColumn get id => text()();

  TextColumn get flockId => text().references(Flocks, #id)();

  DateTimeColumn get logDate => dateTime()();

  IntColumn get mortalityCount => integer()();

  RealColumn get feedKg => real()();

  RealColumn get waterLiters => real()();

  RealColumn get temperatureCelsius => real().nullable()();

  RealColumn get liveWeightGainKg => real().nullable()();

  DateTimeColumn get lastEditedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
        {flockId, logDate},
      ];
}

class FlockCloseouts extends Table {
  TextColumn get id => text()();

  TextColumn get flockId => text().references(Flocks, #id)();

  DateTimeColumn get closedAt => dateTime()();

  IntColumn get soldBirds => integer()();

  RealColumn get soldKg => real().nullable()();

  IntColumn get incomeRial => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class FinancialEntries extends Table {
  TextColumn get id => text()();

  TextColumn get flockId => text().references(Flocks, #id)();

  TextColumn get category => text()();

  IntColumn get amountRial => integer()();

  TextColumn get direction => text()();

  DateTimeColumn get entryDate => dateTime()();

  TextColumn get paymentMethod => text()();

  DateTimeColumn get dueDate => dateTime().nullable()();

  TextColumn get note => text().nullable()();

  DateTimeColumn get createdAt => dateTime()();

  /// The other party of a deal (null for an entry without one).
  TextColumn get counterpartyId =>
      text().nullable().references(Counterparties, #id)();

  /// `'unreviewed'` (default: rows of the old data model and any writer that
  /// forgets it) or `'tracked'`. Only tracked entries have a balance.
  TextColumn get settlementState =>
      text().withDefault(const Constant('unreviewed'))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// One staged sale of a flock. Every sale owns exactly one income row in
/// `financial_entries` (`financialEntryId`); both are written in one
/// transaction. `entryAdopted` marks a sale that took over an income entry that
/// already existed, so deleting the sale must keep that entry.
@TableIndex(name: 'flock_sales_flock', columns: {#flockId})
class FlockSales extends Table {
  TextColumn get id => text()();

  TextColumn get flockId => text().references(Flocks, #id)();

  DateTimeColumn get saleDate => dateTime()();

  IntColumn get birds => integer()();

  RealColumn get totalWeightKg => real().nullable()();

  IntColumn get totalAmountRial => integer()();

  TextColumn get financialEntryId =>
      text().references(FinancialEntries, #id)();

  BoolColumn get entryAdopted =>
      boolean().withDefault(const Constant(false))();

  TextColumn get note => text().nullable()();

  DateTimeColumn get createdAt => dateTime()();

  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
        {financialEntryId},
      ];
}

/// A person or business the farm sells to or buys from. Never deleted, only
/// archived (`status` is `'active'` or `'archived'`, checked above the schema).
class Counterparties extends Table {
  TextColumn get id => text()();

  TextColumn get name => text()();

  TextColumn get phone => text().nullable()();

  TextColumn get note => text().nullable()();

  TextColumn get status => text()();

  DateTimeColumn get createdAt => dateTime()();

  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// One receipt or payment document. It is spread over deals
/// (`financial_entries`) through `settlement_allocations`. `originEntryId` is
/// set on the document written together with a deal (or by deciding an old
/// entry): such a document follows its deal when the deal is edited.
class Settlements extends Table {
  TextColumn get id => text()();

  /// `'receipt'` or `'payment'`.
  TextColumn get direction => text()();

  TextColumn get counterpartyId =>
      text().nullable().references(Counterparties, #id)();

  DateTimeColumn get settledOn => dateTime()();

  IntColumn get amountRial => integer()();

  /// `'cash'`, `'transfer'`, `'check'` or `'other'`.
  TextColumn get method => text()();

  TextColumn get note => text().nullable()();

  TextColumn get originEntryId =>
      text().nullable().references(FinancialEntries, #id)();

  DateTimeColumn get createdAt => dateTime()();

  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// The share of one settlement document that pays one deal.
@TableIndex(name: 'settlement_allocations_entry', columns: {#financialEntryId})
class SettlementAllocations extends Table {
  TextColumn get id => text()();

  TextColumn get settlementId => text().references(Settlements, #id)();

  TextColumn get financialEntryId =>
      text().references(FinancialEntries, #id)();

  IntColumn get amountRial => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
        {settlementId, financialEntryId},
      ];
}

class ScheduleItems extends Table {
  TextColumn get id => text()();

  TextColumn get flockId => text().references(Flocks, #id)();

  TextColumn get kind => text()();

  TextColumn get title => text()();

  DateTimeColumn get scheduledAt => dateTime()();

  TextColumn get status => text()();

  DateTimeColumn get completedAt => dateTime().nullable()();

  DateTimeColumn get createdAt => dateTime()();

  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class NotificationRecords extends Table {
  TextColumn get id => text()();

  TextColumn get scheduleItemId =>
      text().references(ScheduleItems, #id)();

  IntColumn get platformNotificationId => integer()();

  TextColumn get operation => text()();

  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class BackupRecords extends Table {
  TextColumn get id => text()();

  DateTimeColumn get exportedAt => dateTime()();

  IntColumn get formatVersion => integer()();

  TextColumn get fileName => text()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}
