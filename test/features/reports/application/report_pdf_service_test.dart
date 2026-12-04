import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app_strings.dart';
import 'package:poultryfarm/core/date/jalali_date_service.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/features/daily_logs/domain/daily_log_models.dart';
import 'package:poultryfarm/features/finance/domain/finance_models.dart';
import 'package:poultryfarm/features/flocks/domain/flock_calculations.dart';
import 'package:poultryfarm/features/farms/domain/farm_models.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';
import 'package:poultryfarm/features/reports/application/report_pdf_service.dart';
import 'package:poultryfarm/features/reports/application/report_pdf_text.dart';
import 'package:poultryfarm/features/reports/domain/report_event_models.dart';
import 'package:poultryfarm/features/reports/domain/report_financial_models.dart';
import 'package:poultryfarm/features/reports/domain/report_models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final flock = Flock(
    farmId: const FarmId('farm-1'),
    id: const FlockId('flock-1'),
    name: 'گله نمونه',
    initialBirds: 100,
    arrivalDate: DateTime.utc(2026, 1, 1),
    status: FlockStatus.active,
  );
  final range = ReportRange(
    start: DateTime.utc(2026, 1, 1),
    end: DateTime.utc(2026, 2, 1),
  );

  void expectValidPdf(Uint8List bytes) {
    expect(bytes, isNotEmpty);
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
  }

  group('reportPdfHeaderLines', () {
    final generatedAt = DateTime.utc(2026, 1, 20, 9, 5);

    test('a farm scope names the farm, flock, period, range and time', () {
      final lines = reportPdfHeaderLines(
        ReportState(
          period: ReportPeriod.monthly,
          range: range,
          flock: flock,
          farmName: 'شمال',
        ),
        generatedAt: generatedAt,
      );

      expect(lines, contains('شمال'));
      expect(lines, contains(flock.name));
      expect(lines, contains(AppStrings.reportsPeriodMonthly));
      expect(lines, contains(reportPeriodRangeText(range)));
      expect(lines.last, contains(formatJalali(generatedAt)));
      expect(lines, isNot(contains(AppStrings.reportsAllFarms)));
    });

    test('all farms says so and has no flock line', () {
      final lines = reportPdfHeaderLines(
        ReportState(
          period: ReportPeriod.weekly,
          range: range,
          isAllFarms: true,
        ),
        generatedAt: generatedAt,
      );

      expect(lines.first, AppStrings.reportsAllFarms);
      expect(lines, contains(AppStrings.reportsPeriodWeekly));
      expect(lines, contains(reportPeriodRangeText(range)));
      expect(lines, isNot(contains(flock.name)));
      expect(lines.last, contains(formatJalali(generatedAt)));
    });
  });

  test('builds a valid PDF for the all-farms report without a flock', () async {
    final report = ReportState(
      period: ReportPeriod.monthly,
      range: range,
      isAllFarms: true,
      totalMortality: 4,
      financeSummary: const FinanceSummary(
        totalExpenses: MoneyRial(300000),
        totalIncome: MoneyRial(700000),
      ),
    );

    final bytes = await buildReportPdf(
      report: report,
      currencyUnit: CurrencyUnit.toman,
    );

    expectValidPdf(bytes);
  });

  test('builds a valid PDF for a flock with full data', () async {
    final report = ReportState(
      period: ReportPeriod.monthly,
      range: range,
      flock: flock,
      metrics: calculateFlockMetrics(
        initialBirds: flock.initialBirds,
        mortalityCounts: const [2, 3],
        totalFeedKg: 120,
        liveWeightGainKg: 80,
      ),
      dailyRecordCount: 2,
      totalMortality: 5,
      totalFeedKg: 120,
      totalWaterLiters: 200,
      financeSummary: const FinanceSummary(
        totalExpenses: MoneyRial(500000),
        totalIncome: MoneyRial(900000),
      ),
      financeEntries: [
        FinancialEntry(
          id: 'e1',
          flockId: flock.id,
          category: 'خوراک دام',
          amount: const MoneyRial(500000),
          direction: FinanceDirection.expense,
          entryDate: DateTime.utc(2026, 1, 10),
          paymentMethod: PaymentMethod.cash,
        ),
        FinancialEntry(
          id: 'e2',
          flockId: flock.id,
          category: 'دارو و واکسن',
          amount: const MoneyRial(150000),
          direction: FinanceDirection.expense,
          entryDate: DateTime.utc(2026, 1, 12),
          paymentMethod: PaymentMethod.cash,
        ),
        FinancialEntry(
          id: 'e3',
          flockId: flock.id,
          category: 'فروش مرغ',
          amount: const MoneyRial(900000),
          direction: FinanceDirection.income,
          entryDate: DateTime.utc(2026, 1, 25),
          paymentMethod: PaymentMethod.cash,
        ),
      ],
      dailyLogs: [
        DailyLog(
          flockId: flock.id,
          date: DateTime.utc(2026, 1, 5),
          mortalityCount: 2,
          feedKg: 60,
          waterLiters: 100,
        ),
        DailyLog(
          flockId: flock.id,
          date: DateTime.utc(2026, 1, 20),
          mortalityCount: 3,
          feedKg: 60,
          waterLiters: 100,
        ),
      ],
    );

    final bytes = await buildReportPdf(
      report: report,
      currencyUnit: CurrencyUnit.toman,
      cycleCostInputs: CycleCostInputs(
        closeout: FlockCloseout(
          flockId: const FlockId('flock-1'),
          closedAt: DateTime.utc(2026, 2, 1),
          soldBirds: 90,
          soldKg: 180,
        ),
        totalExpensesRial: 500000,
      ),
    );

    expectValidPdf(bytes);
  });

  test('builds a valid PDF with no daily records, no finance entries, and insufficient-data cost/FCR', () async {
    final report = ReportState(
      period: ReportPeriod.daily,
      range: range,
      flock: flock,
      metrics: calculateFlockMetrics(
        initialBirds: flock.initialBirds,
        mortalityCounts: const [],
        totalFeedKg: 0,
        liveWeightGainKg: null,
      ),
      financeSummary: const FinanceSummary(
        totalExpenses: MoneyRial(0),
        totalIncome: MoneyRial(0),
      ),
    );

    final bytes = await buildReportPdf(
      report: report,
      currencyUnit: CurrencyUnit.rial,
      cycleCostInputs: const CycleCostInputs(closeout: null, totalExpensesRial: 0),
    );

    expectValidPdf(bytes);
  });

  test('builds a valid PDF when expenses span more categories than the pie palette', () async {
    final report = ReportState(
      period: ReportPeriod.monthly,
      range: range,
      flock: flock,
      metrics: calculateFlockMetrics(
        initialBirds: flock.initialBirds,
        mortalityCounts: const [],
        totalFeedKg: 0,
        liveWeightGainKg: null,
      ),
      financeSummary: const FinanceSummary(
        totalExpenses: MoneyRial(4500000),
        totalIncome: MoneyRial(0),
      ),
      financeEntries: [
        for (var i = 0; i < 9; i++)
          FinancialEntry(
            id: 'e$i',
            flockId: flock.id,
            category: 'دسته $i',
            amount: MoneyRial((9 - i) * 100000),
            direction: FinanceDirection.expense,
            entryDate: DateTime.utc(2026, 1, 10),
            paymentMethod: PaymentMethod.cash,
          ),
        // A category literally named like the synthetic "other" slice.
        FinancialEntry(
          id: 'other',
          flockId: flock.id,
          category: 'سایر',
          amount: const MoneyRial(50000),
          direction: FinanceDirection.expense,
          entryDate: DateTime.utc(2026, 1, 11),
          paymentMethod: PaymentMethod.cash,
        ),
      ],
    );

    final bytes = await buildReportPdf(
      report: report,
      currencyUnit: CurrencyUnit.toman,
      cycleCostInputs: const CycleCostInputs(closeout: null, totalExpensesRial: 0),
    );

    expectValidPdf(bytes);
  });

  test('builds a valid PDF for ~60 month buckets and a 150-character category name', () async {
    final longName = List.filled(30, 'خوراک').join(' ').substring(0, 150);
    expect(longName.length, 150);
    final stressRange = ReportRange(
      start: DateTime.utc(2021, 1, 1),
      end: DateTime.utc(2026, 1, 1),
    );
    final report = ReportState(
      period: ReportPeriod.custom,
      range: stressRange,
      flock: flock,
      metrics: calculateFlockMetrics(
        initialBirds: flock.initialBirds,
        mortalityCounts: const [],
        totalFeedKg: 0,
        liveWeightGainKg: null,
      ),
      financeSummary: const FinanceSummary(
        totalExpenses: MoneyRial(100000000000),
        totalIncome: MoneyRial(100000000000),
      ),
      financeEntries: [
        for (var i = 0; i < 60; i++)
          FinancialEntry(
            id: 'inc$i',
            flockId: flock.id,
            category: 'فروش',
            amount: MoneyRial(1000000000 * (i + 1)),
            direction: FinanceDirection.income,
            entryDate: DateTime.utc(2021 + i ~/ 12, 1 + i % 12, 5),
            paymentMethod: PaymentMethod.cash,
          ),
        for (var i = 0; i < 60; i++)
          FinancialEntry(
            id: 'exp$i',
            flockId: flock.id,
            category: i % 9 == 0 ? longName : 'دسته ${i % 9}',
            amount: MoneyRial(700000000 * (i + 1)),
            direction: FinanceDirection.expense,
            entryDate: DateTime.utc(2021 + i ~/ 12, 1 + i % 12, 9),
            paymentMethod: PaymentMethod.cash,
          ),
      ],
      dailyLogs: [
        for (var i = 0; i < 60; i++)
          DailyLog(
            flockId: flock.id,
            date: DateTime.utc(2021 + i ~/ 12, 1 + i % 12, 5),
            mortalityCount: (i % 13) + 1,
            feedKg: 10,
            waterLiters: 20,
          ),
      ],
    );

    final bytes = await buildReportPdf(
      report: report,
      currencyUnit: CurrencyUnit.toman,
      cycleCostInputs: const CycleCostInputs(closeout: null, totalExpensesRial: 0),
    );

    expectValidPdf(bytes);
  });

  test('builds a valid PDF for a single-day (one-bucket) report with data', () async {
    final report = ReportState(
      period: ReportPeriod.daily,
      range: ReportRange(
        start: DateTime.utc(2026, 1, 10),
        end: DateTime.utc(2026, 1, 11),
      ),
      flock: flock,
      metrics: calculateFlockMetrics(
        initialBirds: flock.initialBirds,
        mortalityCounts: const [4],
        totalFeedKg: 30,
        liveWeightGainKg: null,
      ),
      dailyRecordCount: 1,
      totalMortality: 4,
      totalFeedKg: 30,
      totalWaterLiters: 50,
      financeSummary: const FinanceSummary(
        totalExpenses: MoneyRial(300000),
        totalIncome: MoneyRial(100000),
      ),
      financeEntries: [
        FinancialEntry(
          id: 'e1',
          flockId: flock.id,
          category: 'خوراک دام',
          amount: const MoneyRial(300000),
          direction: FinanceDirection.expense,
          entryDate: DateTime.utc(2026, 1, 10, 8),
          paymentMethod: PaymentMethod.cash,
        ),
        FinancialEntry(
          id: 'e2',
          flockId: flock.id,
          category: 'فروش',
          amount: const MoneyRial(100000),
          direction: FinanceDirection.income,
          entryDate: DateTime.utc(2026, 1, 10, 9),
          paymentMethod: PaymentMethod.cash,
        ),
      ],
      dailyLogs: [
        DailyLog(
          flockId: flock.id,
          date: DateTime.utc(2026, 1, 10, 8),
          mortalityCount: 4,
          feedKg: 30,
          waterLiters: 50,
        ),
      ],
    );

    final bytes = await buildReportPdf(
      report: report,
      currencyUnit: CurrencyUnit.toman,
      cycleCostInputs: const CycleCostInputs(closeout: null, totalExpensesRial: 300000),
    );

    expectValidPdf(bytes);
  });

  test('a report with chart data produces a larger PDF than the same report with none', () async {
    ReportState build({required bool withData}) => ReportState(
      period: ReportPeriod.monthly,
      range: range,
      flock: flock,
      metrics: calculateFlockMetrics(
        initialBirds: flock.initialBirds,
        mortalityCounts: const [],
        totalFeedKg: 0,
        liveWeightGainKg: null,
      ),
      financeSummary: const FinanceSummary(
        totalExpenses: MoneyRial(0),
        totalIncome: MoneyRial(0),
      ),
      financeEntries: withData
          ? [
              FinancialEntry(
                id: 'e1',
                flockId: flock.id,
                category: 'فروش مرغ',
                amount: const MoneyRial(500000),
                // Income only: it feeds the trend chart but adds no
                // category-table row or text line, so any size difference
                // can only come from the chart content itself.
                direction: FinanceDirection.income,
                entryDate: DateTime.utc(2026, 1, 10),
                paymentMethod: PaymentMethod.cash,
              ),
            ]
          : const [],
      dailyLogs: withData
          ? [
              DailyLog(
                flockId: flock.id,
                date: DateTime.utc(2026, 1, 5),
                mortalityCount: 5,
                feedKg: 10,
                waterLiters: 10,
              ),
            ]
          : const [],
    );
    const inputs = CycleCostInputs(closeout: null, totalExpensesRial: 0);

    final empty = await buildReportPdf(
      report: build(withData: false),
      currencyUnit: CurrencyUnit.toman,
      cycleCostInputs: inputs,
    );
    final full = await buildReportPdf(
      report: build(withData: true),
      currencyUnit: CurrencyUnit.toman,
      cycleCostInputs: inputs,
    );

    // Smoke-level proof that the vector chart content (trend bars with their
    // legend and the mortality line) is actually emitted — not an assertion
    // on rendered pixels.
    expect(full.length, greaterThan(empty.length));
  });

  test(
    'daily-period header range renders the same start and end date (ReportRange.end is exclusive)',
    () {
      // ReportRange.forPeriod(daily) builds end as start + 1 day (exclusive
      // upper bound) — printing it as-is would read "2026/01/01 تا
      // 2026/01/02" for a report that only covers a single day. Same
      // conversion as jalali_date_service_test.dart's same-day case.
      final dailyRange = ReportRange(
        start: DateTime.utc(2026, 3, 21),
        end: DateTime.utc(2026, 3, 22),
      );

      expect(
        reportPeriodRangeText(dailyRange),
        '۱۴۰۵/۰۱/۰۱ تا ۱۴۰۵/۰۱/۰۱',
      );
    },
  );

  group('karnameh and financial sections', () {
    const summaryFinance = FinanceSummary(
      totalExpenses: MoneyRial(300000),
      totalIncome: MoneyRial(700000),
    );
    const inputs = CycleCostInputs(closeout: null, totalExpensesRial: 0);

    final financials = ReportFinancials(
      asOf: DateTime.utc(2026, 1, 20),
      receipts: const MoneyRial(500000),
      payments: const MoneyRial(800000),
      receivable: const DirectionBalance(
        remaining: MoneyRial(400000),
        overdueCount: 2,
        overdueAmount: MoneyRial(150000),
      ),
      payable: const DirectionBalance(
        remaining: MoneyRial(100000),
        overdueCount: 0,
        overdueAmount: MoneyRial(0),
      ),
      unreviewedIncomeCount: 3,
      unreviewedIncome: const MoneyRial(30000),
      unreviewedExpenseCount: 1,
      unreviewedExpense: const MoneyRial(7000),
      cumulative: const [],
      farmResults: const [],
    );

    ReportEvent event(
      int i, {
      ReportEventKind kind = ReportEventKind.sale,
      String? farmName = 'مزرعه',
      String? title,
    }) => ReportEvent(
      kind: kind,
      day: DateTime(2026, 1, 1 + i % 28),
      bucket: 0,
      flockId: const FlockId('flock-1'),
      farmName: farmName,
      count: 100 + i,
      amount: kind == ReportEventKind.sale ? MoneyRial(1000000 + i) : null,
      title: title,
    );

    ReportKarnameh karnameh(List<ReportEvent> events) => ReportKarnameh(
      summary: const KarnamehSummary(
        recordedDays: 5,
        activeDays: 20,
        sales: 2,
        medications: 1,
        expenses: 3,
      ),
      events: events,
    );

    ReportState flockReport({
      ReportFinancials? financials,
      ReportKarnameh? karnameh,
    }) => ReportState(
      period: ReportPeriod.monthly,
      range: range,
      flock: flock,
      farmName: 'شمال',
      dailyRecordCount: 2,
      financeSummary: summaryFinance,
      financials: financials,
      karnameh: karnameh,
    );

    ReportState allFarmsReport({
      ReportFinancials? financials,
      ReportKarnameh? karnameh,
    }) => ReportState(
      period: ReportPeriod.monthly,
      range: range,
      isAllFarms: true,
      dailyRecordCount: 2,
      financeSummary: summaryFinance,
      financials: financials,
      karnameh: karnameh,
    );

    Future<Uint8List> build(ReportState report) => buildReportPdf(
      report: report,
      currencyUnit: CurrencyUnit.toman,
      cycleCostInputs: report.isAllFarms ? null : inputs,
    );

    final fiveEvents = [
      event(0, kind: ReportEventKind.arrival),
      event(1),
      event(2, kind: ReportEventKind.medication, title: 'واکسن'),
      event(3, kind: ReportEventKind.highMortality),
      event(4, kind: ReportEventKind.closeout),
    ];

    test('the events table is wired: five events make a larger PDF', () async {
      final withEvents = await build(flockReport(karnameh: karnameh(fiveEvents)));
      final without = await build(flockReport(karnameh: karnameh(const [])));
      expectValidPdf(withEvents);
      expect(withEvents.length, greaterThan(without.length));
    });

    test('the financial sections are wired for a flock report', () async {
      final withFin = await build(flockReport(financials: financials));
      final without = await build(flockReport());
      expectValidPdf(withFin);
      expect(withFin.length, greaterThan(without.length));
    });

    test('the financial sections are wired for an all-farms report', () async {
      final withFin = await build(allFarmsReport(financials: financials));
      final without = await build(allFarmsReport());
      expectValidPdf(withFin);
      expect(withFin.length, greaterThan(without.length));
    });

    test('the karnameh line is wired: a longer summary makes a larger PDF', () async {
      ReportKarnameh withSummary(KarnamehSummary summary) =>
          ReportKarnameh(summary: summary, events: const []);
      // Same events (none), so only the printed karnameh line differs.
      final short = await build(
        flockReport(
          karnameh: withSummary(
            const KarnamehSummary(
              recordedDays: 5,
              activeDays: 20,
              sales: 0,
              medications: 0,
              expenses: 0,
            ),
          ),
        ),
      );
      final long = await build(
        flockReport(
          karnameh: withSummary(
            const KarnamehSummary(
              recordedDays: 5,
              activeDays: 20,
              sales: 2,
              medications: 1,
              expenses: 3,
            ),
          ),
        ),
      );
      expectValidPdf(long);
      expect(long.length, greaterThan(short.length));
    });

    test('recorded-days line text differs for all-farms and single-farm', () {
      // Not a wiring proof: the all-farms report also drops the flock line
      // and the performance block, so PDF size cannot isolate this label.
      ReportState report({required bool allFarms}) => ReportState(
        period: ReportPeriod.monthly,
        range: range,
        isAllFarms: allFarms,
        dailyRecordCount: 2,
      );
      final all = reportPdfRecordedDaysLine(report(allFarms: true));
      final single = reportPdfRecordedDaysLine(report(allFarms: false));
      expect(all, isNot(single));
      expect(all, startsWith('تعداد روز گلهٔ'));
      expect(single, startsWith('تعداد روزهای'));
    });

    test('1000 all-farms events build in bounded time (no intrinsic columns)', () async {
      final events = [for (var i = 0; i < 1000; i++) event(i)];
      final report = allFarmsReport(karnameh: karnameh(events));
      final watch = Stopwatch()..start();
      final bytes = await build(report);
      watch.stop();
      expectValidPdf(bytes);
      // Only a catastrophic-regression backstop (flex-only widths ~4-6 s here,
      // intrinsic columns ~9-10 s); the bound is loose so a slow or loaded
      // machine never flakes. The real fix is structural (no intrinsic widths).
      expect(watch.elapsed, lessThan(const Duration(seconds: 30)));
    });

    test('null financials and karnameh build, together and alone', () async {
      expectValidPdf(await build(flockReport()));
      expectValidPdf(await build(flockReport(financials: financials)));
      expectValidPdf(await build(flockReport(karnameh: karnameh(fiveEvents))));
      expectValidPdf(await build(allFarmsReport()));
    });

    test('300 events build', () async {
      final events = [for (var i = 0; i < 300; i++) event(i)];
      expectValidPdf(await build(allFarmsReport(karnameh: karnameh(events))));
    });

    test('1000 events build past the default page cap', () async {
      final events = [for (var i = 0; i < 1000; i++) event(i)];
      expectValidPdf(await build(allFarmsReport(karnameh: karnameh(events))));
    });

    test('150-character farm name and medication title build', () async {
      final long = List.filled(30, 'خوراک').join(' ').substring(0, 150);
      final events = [
        event(
          0,
          kind: ReportEventKind.medication,
          farmName: long,
          title: long,
        ),
      ];
      expectValidPdf(await build(allFarmsReport(karnameh: karnameh(events))));
    });
  });
}
