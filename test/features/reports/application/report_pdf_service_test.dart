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
}
