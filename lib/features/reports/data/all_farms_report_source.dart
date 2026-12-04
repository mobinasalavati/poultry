import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart' as db;
import '../../../core/money/money.dart';
import '../../daily_logs/data/daily_log_repository.dart' show dailyLogFromRow;
import '../../daily_logs/domain/daily_log_models.dart';
import '../../finance/data/finance_repository.dart' show financialEntryFromRow;
import '../../finance/domain/finance_models.dart';
import '../../flocks/domain/flock_models.dart';
import '../../farms/domain/farm_models.dart';
import '../../schedules/domain/schedule_models.dart';
import '../domain/report_event_models.dart';
import '../domain/report_financial_models.dart';

/// Read-only access to every farm's records for the all-farms report. It
/// lives apart from `FinanceRepository`/`DailyLogRepository` so those
/// interfaces stay scoped to one flock.
abstract interface class AllFarmsReportSource {
  /// Every finance entry of every flock of every farm (archived farms
  /// included), newest first.
  Stream<List<FinancialEntry>> watchEntries();

  /// Every daily log of every flock of every farm (archived farms included),
  /// oldest first.
  Stream<List<DailyLog>> watchLogs();

  /// Every settlement-document share of every flock, with the document's
  /// date. Despite the class name, farm reports use it too: they slice it by
  /// the entries they hold.
  Stream<List<ReportAllocation>> watchAllocations();

  /// Every flock with its farm's name (archived farms included).
  Stream<List<ReportFlockFarm>> watchFlockFarms();

  /// Every sale of every flock.
  Stream<List<ReportSale>> watchSales();

  /// Every completed medication schedule item of every flock.
  Stream<List<ReportMedicationDone>> watchMedicationsDone();

  /// Every flock close-out.
  Stream<List<ReportCloseout>> watchCloseouts();
}

final class DriftAllFarmsReportSource implements AllFarmsReportSource {
  DriftAllFarmsReportSource(this.database);

  final db.AppDatabase database;

  @override
  Stream<List<FinancialEntry>> watchEntries() {
    return (database.select(database.financialEntries)..orderBy([
          // Same ordering as `DriftFinanceRepository.watchEntries`.
          (entry) => OrderingTerm.desc(entry.entryDate),
          (entry) => OrderingTerm.desc(entry.createdAt),
        ]))
        .watch()
        .map((rows) => rows.map(financialEntryFromRow).toList(growable: false));
  }

  @override
  Stream<List<DailyLog>> watchLogs() {
    return (database.select(database.dailyFlockLogs)
          ..orderBy([(log) => OrderingTerm.asc(log.logDate)]))
        .watch()
        .map((rows) => rows.map(dailyLogFromRow).toList(growable: false));
  }

  @override
  Stream<List<ReportAllocation>> watchAllocations() {
    final query = database.select(database.settlementAllocations).join([
      innerJoin(
        database.settlements,
        database.settlements.id.equalsExp(
          database.settlementAllocations.settlementId,
        ),
      ),
    ]);
    return query.watch().map(
      (rows) => [
        for (final row in rows)
          ReportAllocation(
            entryId: row
                .readTable(database.settlementAllocations)
                .financialEntryId,
            // Drift reads dates back local-flagged; keep them UTC.
            date: row.readTable(database.settlements).settledOn.toUtc(),
            amount: MoneyRial(
              row.readTable(database.settlementAllocations).amountRial,
            ),
          ),
      ],
    );
  }

  @override
  Stream<List<ReportFlockFarm>> watchFlockFarms() {
    final query = database.select(database.flocks).join([
      innerJoin(
        database.farms,
        database.farms.id.equalsExp(database.flocks.farmId),
      ),
    ]);
    return query.watch().map(
      (rows) => [
        for (final row in rows)
          ReportFlockFarm(
            flockId: FlockId(row.readTable(database.flocks).id),
            farmId: FarmId(row.readTable(database.farms).id),
            farmName: row.readTable(database.farms).name,
            arrivalDate: row.readTable(database.flocks).arrivalDate.toUtc(),
            initialBirds: row.readTable(database.flocks).initialBirds,
          ),
      ],
    );
  }

  @override
  Stream<List<ReportSale>> watchSales() {
    return database
        .select(database.flockSales)
        .watch()
        .map(
          (rows) => [
            for (final row in rows)
              ReportSale(
                flockId: FlockId(row.flockId),
                date: row.saleDate.toUtc(),
                birds: row.birds,
                amount: MoneyRial(row.totalAmountRial),
              ),
          ],
        );
  }

  @override
  Stream<List<ReportMedicationDone>> watchMedicationsDone() {
    return (database.select(database.scheduleItems)..where(
          (item) =>
              item.kind.equals(ScheduleKind.medication.name) &
              item.status.equals(ScheduleStatus.completed.name) &
              item.completedAt.isNotNull(),
        ))
        .watch()
        .map(
          (rows) => [
            for (final row in rows)
              ReportMedicationDone(
                flockId: FlockId(row.flockId),
                title: row.title,
                scheduledAt: row.scheduledAt.toUtc(),
                completedAt: row.completedAt!.toUtc(),
              ),
          ],
        );
  }

  @override
  Stream<List<ReportCloseout>> watchCloseouts() {
    return database
        .select(database.flockCloseouts)
        .watch()
        .map(
          (rows) => [
            for (final row in rows)
              ReportCloseout(
                flockId: FlockId(row.flockId),
                closedAt: row.closedAt.toUtc(),
              ),
          ],
        );
  }
}
