import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/features/finance/domain/finance_models.dart';
import 'package:poultryfarm/features/flocks/domain/flock_calculations.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';
import 'package:poultryfarm/features/reports/application/report_pdf_service.dart';
import 'package:poultryfarm/features/reports/domain/report_models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final flock = Flock(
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
