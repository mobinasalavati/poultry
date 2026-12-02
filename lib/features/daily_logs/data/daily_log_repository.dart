import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/date/day_key.dart';
import '../../../core/messages.dart';
import '../domain/daily_log_models.dart';
import '../../flocks/domain/flock_models.dart';
import '../../sales/data/stock_ledger.dart';

abstract interface class DailyLogRepository {
  Future<DailyLog?> forDate(FlockId flockId, DateTime date);

  Future<void> upsert(DailyLogDraft draft);

  Stream<List<DailyLog>> watch(FlockId flockId, {DateTime? start, DateTime? end});
}

final class DriftDailyLogRepository implements DailyLogRepository {
  DriftDailyLogRepository(this.database, {Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  final AppDatabase database;
  final Uuid _uuid;

  @override
  Future<DailyLog?> forDate(FlockId flockId, DateTime date) async {
    final key = utcDayKey(date);
    final row = await (database.select(database.dailyFlockLogs)
          ..where(
            (log) =>
                log.flockId.equals(flockId.value) & log.logDate.equals(key),
          ))
        .getSingleOrNull();
    return row == null ? null : dailyLogFromRow(row);
  }

  @override
  Future<void> upsert(DailyLogDraft draft) async {
    final flockId = draft.flockId;
    final date = draft.date;
    if (flockId == null || date == null) {
      throw ArgumentError(CoreMessages.errorDailyLogFlockDateRequired);
    }
    final key = utcDayKey(date);

    // One transaction: the stock check runs after the write and a violation
    // (birds already sold or dead would exceed the flock on some day) rolls
    // the write back.
    await database.transaction(() async {
      final existing = await (database.select(database.dailyFlockLogs)
            ..where(
              (log) =>
                  log.flockId.equals(flockId.value) & log.logDate.equals(key),
            ))
          .getSingleOrNull();
      final values = DailyFlockLogsCompanion(
        flockId: Value(flockId.value),
        logDate: Value(key),
        mortalityCount: Value(draft.mortalityCount),
        feedKg: Value(draft.feedKg),
        waterLiters: Value(draft.waterLiters),
        temperatureCelsius: Value(draft.temperatureCelsius),
        liveWeightGainKg: Value(draft.liveWeightGainKg),
        lastEditedAt: Value(DateTime.now().toUtc()),
      );

      if (existing == null) {
        await database.into(database.dailyFlockLogs).insert(
              values.copyWith(id: Value(_uuid.v4())),
            );
      } else {
        await (database.update(database.dailyFlockLogs)
              ..where((log) => log.id.equals(existing.id)))
            .write(values);
      }
      await ensureStockNotNegative(database, flockId.value);
    });
  }

  @override
  Stream<List<DailyLog>> watch(FlockId flockId, {DateTime? start, DateTime? end}) {
    return (database.select(database.dailyFlockLogs)
          ..where((log) => log.flockId.equals(flockId.value))
          ..where((log) {
            if (start != null && end != null) {
              return log.logDate.isBetweenValues(start.toUtc(), end.toUtc());
            }
            return const Constant(true);
          })
          ..orderBy([(log) => OrderingTerm.asc(log.logDate)]))
        .watch()
        .map((rows) => rows.map(dailyLogFromRow).toList(growable: false));
  }
}

/// Maps a stored row to the domain log. Package-visible so the all-farms
/// report source reads rows exactly the way [DriftDailyLogRepository] does.
DailyLog dailyLogFromRow(DailyFlockLog row) {
  return DailyLog(
    flockId: FlockId(row.flockId),
    date: row.logDate,
    mortalityCount: row.mortalityCount,
    feedKg: row.feedKg,
    waterLiters: row.waterLiters,
    temperatureCelsius: row.temperatureCelsius,
    liveWeightGainKg: row.liveWeightGainKg,
  );
}
