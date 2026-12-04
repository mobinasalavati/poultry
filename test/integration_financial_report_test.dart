import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/database/app_database.dart' as db;
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/features/daily_logs/data/daily_log_repository.dart';
import 'package:poultryfarm/features/daily_logs/domain/daily_log_models.dart';
import 'package:poultryfarm/features/farms/data/farm_repository.dart';
import 'package:poultryfarm/features/farms/domain/farm_models.dart';
import 'package:poultryfarm/features/finance/application/finance_controller.dart';
import 'package:poultryfarm/features/finance/application/settlement_controller.dart';
import 'package:poultryfarm/features/finance/data/counterparty_repository.dart';
import 'package:poultryfarm/features/finance/data/finance_repository.dart';
import 'package:poultryfarm/features/finance/data/settlement_repository.dart';
import 'package:poultryfarm/features/finance/domain/finance_models.dart';
import 'package:poultryfarm/features/finance/domain/settlement_models.dart';
import 'package:poultryfarm/features/flocks/data/flock_repository.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';
import 'package:poultryfarm/features/reports/application/report_controller.dart';
import 'package:poultryfarm/features/reports/data/all_farms_report_source.dart';
import 'package:poultryfarm/features/reports/domain/report_event_models.dart';
import 'package:poultryfarm/features/reports/domain/report_models.dart';
import 'package:poultryfarm/features/sales/data/sales_repository.dart';
import 'package:poultryfarm/features/sales/domain/sale_models.dart';
import 'package:poultryfarm/features/schedules/domain/schedule_models.dart';
import 'package:poultryfarm/features/sales/data/stock_repository.dart';

import 'support/database.dart';

/// The financial report end to end over the real repositories (a real
/// in-memory database, plain `test()` — see KNOWN_ISSUES.md): a credit deal
/// per farm, one shared receipt, a cash expense and an unreviewed entry.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  const flock1 = FlockId('flock-1');
  const flock2 = FlockId('flock-2');
  // Later than every date below, so nothing is "in the future".
  final now = DateTime.utc(2026, 2, 1);
  DateTime day(int d) => DateTime.utc(2026, 1, d);

  late db.AppDatabase database;
  late ReportController reports;

  FinancialEntryDraft deal({
    required FlockId flockId,
    required FinanceDirection direction,
    required int amount,
    required DateTime date,
    DealSettlement? settlement,
    DateTime? dueDate,
  }) => FinancialEntryDraft(
    flockId: flockId,
    category: direction == FinanceDirection.income ? 'فروش' : 'خوراک',
    item: 'مورد',
    amount: MoneyRial(amount),
    direction: direction,
    entryDate: date,
    settlement: settlement,
    dueDate: dueDate,
  );

  setUp(() async {
    database = newTestDatabase();
    addTearDown(database.close);
    await seedActiveFlock(database, initialBirds: 1000);
    await seedActiveFlock(
      database,
      id: 'flock-2',
      farmId: 'farm-2',
      initialBirds: 500,
    );
    final financeRepository = DriftFinanceRepository(database, now: () => now);
    final finance = FinanceController(financeRepository);
    final settlements = SettlementController(
      DriftSettlementRepository(database, now: () => now),
      now: () => now,
    );
    final buyer = (await DriftCounterpartyRepository(
      database,
    ).create(const CounterpartyDraft(name: 'خریدار'))).id;
    DealSettlement owed() =>
        DealSettlement(counterpartyId: buyer, paid: const MoneyRial(0));

    await finance.saveFinancialEntry(
      deal(
        flockId: flock1,
        direction: FinanceDirection.income,
        amount: 1000,
        date: day(5),
        settlement: owed(),
        dueDate: day(20),
      ),
    );
    await finance.saveFinancialEntry(
      deal(
        flockId: flock2,
        direction: FinanceDirection.income,
        amount: 500,
        date: day(6),
        settlement: owed(),
        dueDate: DateTime.utc(2026, 2, 15),
      ),
    );
    // Paid in cash at creation: an origin payment document of 300.
    await finance.saveFinancialEntry(
      deal(
        flockId: flock2,
        direction: FinanceDirection.expense,
        amount: 300,
        date: day(7),
        settlement: const DealSettlement(paid: MoneyRial(300)),
      ),
    );
    // A plain entry, like an Excel import: unreviewed.
    await finance.saveFinancialEntry(
      deal(
        flockId: flock2,
        direction: FinanceDirection.income,
        amount: 200,
        date: day(8),
      ),
    );

    final all = await database.select(database.financialEntries).get();
    final a = all.singleWhere((e) => e.amountRial == 1000);
    final b = all.singleWhere((e) => e.amountRial == 500);
    await settlements.create(
      SettlementDraft(
        direction: SettlementDirection.receipt,
        counterpartyId: buyer,
        date: day(10),
        amount: const MoneyRial(550),
        method: SettlementMethod.cash,
        allocations: [
          SettlementAllocationDraft(
            entryId: a.id,
            amount: const MoneyRial(400),
          ),
          SettlementAllocationDraft(
            entryId: b.id,
            amount: const MoneyRial(150),
          ),
        ],
      ),
    );

    reports = ReportController(
      stockRepository: DriftStockRepository(database),
      flockRepository: DriftFlockRepository(database),
      dailyLogRepository: DriftDailyLogRepository(database),
      financeRepository: financeRepository,
      farmRepository: DriftFarmRepository(database),
      allFarmsSource: DriftAllFarmsReportSource(database),
      // The balance date is then 2026-01-31 in any timezone.
      clock: () => DateTime.utc(2026, 2, 10),
    );
  });

  // January in the Gregorian calendar (the monthly period is a Jalali month).
  Future<ReportState> report(ReportScope scope) => reports
      .watchReport(
        scope: scope,
        period: ReportPeriod.custom,
        customStart: DateTime.utc(2026, 1, 1),
        customEnd: DateTime.utc(2026, 1, 31),
      )
      .first;

  test(
    "farm 1's report counts only its own share and its overdue deal",
    () async {
      final f = (await report(const FarmReportScope(FarmId('farm-1'))))
          .financials!;

      expect(f.asOf, DateTime.utc(2026, 1, 31));
      expect(f.receipts, const MoneyRial(400));
      expect(f.payments, const MoneyRial(0));
      expect(f.receivable.remaining, const MoneyRial(600));
      expect(f.receivable.overdueCount, 1);
      expect(f.receivable.overdueAmount, const MoneyRial(600));
      expect(f.payable.remaining, const MoneyRial(0));
      expect(f.unreviewedIncomeCount, 0);
      expect(f.farmResults, isEmpty);
    },
  );

  test(
    "farm 2's report keeps the unreviewed entry out of money and balances",
    () async {
      final f = (await report(const FarmReportScope(FarmId('farm-2'))))
          .financials!;

      expect(f.receipts, const MoneyRial(150));
      expect(f.payments, const MoneyRial(300));
      expect(f.receivable.remaining, const MoneyRial(350));
      expect(f.receivable.overdueCount, 0);
      expect(f.unreviewedIncomeCount, 1);
      expect(f.unreviewedIncome, const MoneyRial(200));
    },
  );

  test('the all-farms report counts the shared receipt once and ranks the '
      'farms', () async {
    final state = await report(const AllFarmsReportScope());
    final f = state.financials!;

    expect(f.receipts, const MoneyRial(550));
    expect(f.payments, const MoneyRial(300));
    expect(f.receivable.remaining, const MoneyRial(950));
    expect(f.receivable.overdueCount, 1);
    expect(f.unreviewedIncomeCount, 1);
    expect(
      [for (final r in f.farmResults) (r.farmId.value, r.resultRial)],
      [('farm-1', 1000), ('farm-2', 400)],
    );
    // The records summary is untouched by this feature (unreviewed included).
    expect(state.financeSummary!.totalIncome, const MoneyRial(1700));
    expect(state.financeSummary!.totalExpenses, const MoneyRial(300));
    expect(f.hasCumulativeData, isTrue);
    expect(f.cumulative.last.moneyRial, 250);
    expect(f.cumulative.last.recordsRial, 1400);
  });

  group('karnameh over the real repositories', () {
    // A fresh database: a sale also writes an income entry, which would break
    // the money expectations of the shared setup above.
    late ReportController karnameh;

    setUp(() async {
      final fresh = newTestDatabase();
      addTearDown(fresh.close);
      await seedActiveFlock(fresh, initialBirds: 1000);
      await seedActiveFlock(
        fresh,
        id: 'flock-2',
        farmId: 'farm-2',
        name: 'گله دوم',
        initialBirds: 500,
      );
      await DriftSalesRepository(fresh, now: () => now).create(
        SaleDraft(
          flockId: flock1,
          date: day(5),
          birds: 100,
          totalAmount: const MoneyRial(1000),
        ),
      );
      await fresh
          .into(fresh.scheduleItems)
          .insert(
            db.ScheduleItemsCompanion.insert(
              id: 'schedule-1',
              flockId: flock1.value,
              kind: ScheduleKind.medication.name,
              title: 'واکسن',
              scheduledAt: day(12),
              status: ScheduleStatus.completed.name,
              completedAt: Value(day(12)),
              createdAt: day(1),
              updatedAt: day(12),
            ),
          );
      // 5 of 1000 birds: exactly the 0.5 % threshold.
      await DriftDailyLogRepository(fresh).upsert(
        DailyLogDraft(
          flockId: flock1,
          date: day(3),
          mortalityCount: 5,
          feedKg: 10,
          waterLiters: 20,
        ),
      );
      karnameh = ReportController(
        stockRepository: DriftStockRepository(fresh),
        flockRepository: DriftFlockRepository(fresh),
        dailyLogRepository: DriftDailyLogRepository(fresh),
        financeRepository: DriftFinanceRepository(fresh, now: () => now),
        farmRepository: DriftFarmRepository(fresh),
        allFarmsSource: DriftAllFarmsReportSource(fresh),
        clock: () => DateTime.utc(2026, 2, 10),
      );
    });

    Future<ReportState> januaryReport(ReportScope scope) => karnameh
        .watchReport(
          scope: scope,
          period: ReportPeriod.custom,
          customStart: DateTime.utc(2026, 1, 1),
          customEnd: DateTime.utc(2026, 1, 31),
        )
        .first;

    test('the all-farms report counts the sale and the done medication and '
        'marks the high-mortality day', () async {
      final k = (await januaryReport(const AllFarmsReportScope())).karnameh!;

      expect(k.summary.sales, 1);
      expect(k.summary.medications, 1);
      final high = k.events
          .where((e) => e.kind == ReportEventKind.highMortality)
          .toList();
      expect(high, hasLength(1));
      expect(high.single.flockId, flock1);
      expect(high.single.farmName, 'مرغداری آزمون');
    });

    test("the other farm's report holds no event of the first farm's "
        'flock', () async {
      final k = (await januaryReport(const FarmReportScope(FarmId('farm-2'))))
          .karnameh!;

      expect(k.events.where((e) => e.flockId == flock1), isEmpty);
      expect(k.summary.sales, 0);
      expect(k.summary.medications, 0);
    });
  });
}
