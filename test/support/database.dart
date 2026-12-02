import 'package:drift/drift.dart' show InsertMode;
import 'package:drift/native.dart';
import 'package:poultryfarm/core/database/app_database.dart';

/// An in-memory [AppDatabase]. Caller is responsible for `addTearDown`/close.
AppDatabase newTestDatabase() => AppDatabase(NativeDatabase.memory());

/// Seeds one active farm and returns its id. Idempotent: a second call with
/// the same [id] leaves the existing row untouched.
Future<String> seedFarm(
  AppDatabase database, {
  String id = 'farm-1',
  String name = 'مرغداری آزمون',
}) async {
  await database
      .into(database.farms)
      .insert(
        FarmsCompanion.insert(
          id: id,
          name: name,
          kind: 'owned',
          status: 'active',
          createdAt: DateTime.utc(2026, 1, 1),
          updatedAt: DateTime.utc(2026, 1, 1),
        ),
        mode: InsertMode.insertOrIgnore,
      );
  return id;
}

/// Seeds one active flock (in [farmId], created first if needed) and returns
/// its id. Defaults match the values most repository tests already use (see
/// `test/features/daily_logs/data/daily_log_repository_test.dart`).
Future<String> seedActiveFlock(
  AppDatabase database, {
  String id = 'flock-1',
  String name = 'گله اول',
  int initialBirds = 100,
  DateTime? arrivalDate,
  String farmId = 'farm-1',
}) async {
  await seedFarm(database, id: farmId);
  await database.createActiveFlock(
    FlocksCompanion.insert(
      id: id,
      farmId: farmId,
      name: name,
      initialBirds: initialBirds,
      arrivalDate: arrivalDate ?? DateTime.utc(2026, 1, 1),
      status: 'active',
      createdAt: DateTime.utc(2026, 1, 1),
      updatedAt: DateTime.utc(2026, 1, 1),
    ),
  );
  return id;
}
