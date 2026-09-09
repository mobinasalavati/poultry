import 'package:drift/native.dart';
import 'package:poultryfarm/core/database/app_database.dart';

/// An in-memory [AppDatabase]. Caller is responsible for `addTearDown`/close.
AppDatabase newTestDatabase() => AppDatabase(NativeDatabase.memory());

/// Seeds one active flock and returns its id. Defaults match the values most
/// repository tests already use (see
/// `test/features/daily_logs/data/daily_log_repository_test.dart`).
Future<String> seedActiveFlock(
  AppDatabase database, {
  String id = 'flock-1',
  String name = 'گله اول',
  int initialBirds = 100,
  DateTime? arrivalDate,
}) async {
  await database.createActiveFlock(
    FlocksCompanion.insert(
      id: id,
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
