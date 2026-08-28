import 'package:drift/drift.dart';

import '../messages.dart';
import 'tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    AppProfiles,
    Flocks,
    DailyFlockLogs,
    FlockCloseouts,
    FinancialEntries,
    Payments,
    ScheduleItems,
    NotificationRecords,
    BackupRecords,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator migrator) => migrator.createAll(),
      );

  Future<void> createActiveFlock(FlocksCompanion flock) {
    return transaction(() async {
      final activeFlocks = await (select(flocks)
            ..where((row) => row.status.equals('active')))
          .get();
      if (activeFlocks.isNotEmpty) {
        throw StateError(CoreMessages.errorFlockAlreadyActive);
      }
      await into(flocks).insert(flock);
    });
  }
}
