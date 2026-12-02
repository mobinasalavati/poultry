import '../../../core/database/app_database.dart' as db;
import '../../../core/date/day_key.dart';
import '../../../core/messages.dart';
import '../domain/stock_timeline.dart';

/// The one place that enforces "live birds never go below zero at the end of
/// any calendar day". Every write that can lower stock (a sale, a daily log,
/// an initial-bird correction) calls this after writing, **inside its own
/// transaction**, so a violation rolls the write back.
///
/// Day keys are built in Dart from the rows (never by SQL `GROUP BY` on the
/// stored seconds) so they agree with `utcDayKey` everywhere else.
Future<void> ensureStockNotNegative(
  db.AppDatabase database,
  String flockId,
) async {
  final flock = await (database.select(
    database.flocks,
  )..where((row) => row.id.equals(flockId))).getSingleOrNull();
  if (flock == null) return;

  final logs = await (database.select(
    database.dailyFlockLogs,
  )..where((row) => row.flockId.equals(flockId))).get();
  final sales = await (database.select(
    database.flockSales,
  )..where((row) => row.flockId.equals(flockId))).get();

  final mortalityByDay = <DateTime, int>{};
  for (final log in logs) {
    final key = utcDayKey(log.logDate);
    mortalityByDay[key] = (mortalityByDay[key] ?? 0) + log.mortalityCount;
  }
  final soldByDay = <DateTime, int>{};
  for (final sale in sales) {
    final key = utcDayKey(sale.saleDate);
    soldByDay[key] = (soldByDay[key] ?? 0) + sale.birds;
  }

  final negativeDay = firstNegativeStockDay(
    initialBirds: flock.initialBirds,
    mortalityByDay: mortalityByDay,
    soldByDay: soldByDay,
  );
  if (negativeDay != null) {
    throw StateError(CoreMessages.errorStockNegative);
  }
}
