import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app_strings.dart';
import 'package:poultryfarm/core/date/jalali_date_service.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/core/money/money_format.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';
import 'package:poultryfarm/features/reports/application/report_karnameh_text.dart';
import 'package:poultryfarm/features/reports/application/report_pdf_text.dart';
import 'package:poultryfarm/features/reports/domain/report_event_models.dart';
import 'package:poultryfarm/features/reports/domain/report_financial_models.dart';
import 'package:poultryfarm/features/reports/domain/report_models.dart';

const kasra = 'ِ';

DirectionBalance balance({int remaining = 0, int overdueCount = 0}) =>
    DirectionBalance(
      remaining: MoneyRial(remaining),
      overdueCount: overdueCount,
      overdueAmount: MoneyRial(overdueCount * 1000),
    );

ReportFinancials financials({
  int receipts = 0,
  int payments = 0,
  DirectionBalance? receivable,
  DirectionBalance? payable,
  int unreviewedIncomeCount = 0,
  int unreviewedExpenseCount = 0,
}) => ReportFinancials(
  asOf: DateTime.utc(2026, 3, 21),
  receipts: MoneyRial(receipts),
  payments: MoneyRial(payments),
  receivable: receivable ?? balance(),
  payable: payable ?? balance(),
  unreviewedIncomeCount: unreviewedIncomeCount,
  unreviewedIncome: MoneyRial(unreviewedIncomeCount * 5000),
  unreviewedExpenseCount: unreviewedExpenseCount,
  unreviewedExpense: MoneyRial(unreviewedExpenseCount * 7000),
  cumulative: const [],
  farmResults: const [],
);

KarnamehSummary summary({
  int recorded = 20,
  int active = 30,
  int sales = 2,
  int meds = 0,
  int expenses = 0,
}) => KarnamehSummary(
  recordedDays: recorded,
  activeDays: active,
  sales: sales,
  medications: meds,
  expenses: expenses,
);

final day = DateTime(2026, 3, 21);

List<ReportEvent> threeEvents({String? farm = 'مزرعه'}) => [
  ReportEvent(
    kind: ReportEventKind.arrival,
    day: day,
    bucket: 0,
    flockId: const FlockId('f1'),
    farmName: farm,
    count: 1000,
  ),
  ReportEvent(
    kind: ReportEventKind.sale,
    day: day,
    bucket: 0,
    flockId: const FlockId('f1'),
    farmName: farm,
    count: 300,
    amount: const MoneyRial(123456000),
  ),
  ReportEvent(
    kind: ReportEventKind.highMortality,
    day: day,
    bucket: 0,
    flockId: const FlockId('f1'),
    farmName: farm,
    count: 40,
  ),
];

ReportState state({
  ReportPeriod period = ReportPeriod.monthly,
  bool isAllFarms = false,
  ReportFinancials? fin,
  ReportKarnameh? karnameh,
  int records = 12,
}) => ReportState(
  period: period,
  isAllFarms: isAllFarms,
  dailyRecordCount: records,
  financials: fin,
  karnameh: karnameh,
);

void expectNoMinus(Iterable<String> lines) {
  for (final line in lines) {
    expect(line.contains('-'), isFalse, reason: line);
    expect(line.contains('−'), isFalse, reason: line);
  }
}

void main() {
  group('reportPdfKarnamehLine', () {
    test('is null without a karnameh', () {
      expect(reportPdfKarnamehLine(state()), isNull);
    });

    test('joins the prefix and segments with the separator', () {
      final s = summary();
      final report = state(
        karnameh: ReportKarnameh(summary: s, events: const []),
      );
      final line = reportPdfKarnamehLine(report)!;
      final expected =
          karnamehSummaryPrefix(isDaily: false) +
          karnamehSummarySegments(
            s,
            isAllFarms: false,
          ).map((e) => e.text).join(AppStrings.reportsKarnamehSeparator);
      expect(line, expected);
      expect(line, 'این بازه: ۲۰ از ۳۰ روز ثبت‌شده · ۱۰ روز بدون ثبت · ۲ فروش');
      expect(line.contains('۲۰'), isTrue);
      expect(line.endsWith(AppStrings.reportsKarnamehSeparator), isFalse);
    });

    test('uses the day prefix for a daily report', () {
      final report = state(
        period: ReportPeriod.daily,
        karnameh: ReportKarnameh(summary: summary(), events: const []),
      );
      expect(
        reportPdfKarnamehLine(report)!
            .startsWith(karnamehSummaryPrefix(isDaily: true)),
        isTrue,
      );
    });

    test('all-farms wording has no kasra', () {
      final report = state(
        isAllFarms: true,
        karnameh: ReportKarnameh(summary: summary(), events: const []),
      );
      final line = reportPdfKarnamehLine(report)!;
      expect(line.contains(kasra), isFalse);
      expect(
        line.contains(
          AppStrings.reportsKarnamehFlockDaysRecordedSuffix.replaceAll(
            kasra,
            '',
          ),
        ),
        isTrue,
      );
    });
  });

  group('reportPdfRecordedDaysLine', () {
    test('differs between all-farms and single farm', () {
      final all = reportPdfRecordedDaysLine(state(isAllFarms: true));
      final one = reportPdfRecordedDaysLine(state());
      expect(
        all.startsWith(
          AppStrings.reportsRecordedFlockDaysLabelPrefix.replaceAll(kasra, ''),
        ),
        isTrue,
      );
      expect(one.startsWith(AppStrings.reportsRecordedDaysLabelPrefix), isTrue);
      expect(all.endsWith('۱۲'), isTrue);
      expect(one.endsWith('۱۲'), isTrue);
      expect(all.contains(kasra), isFalse);
      expect(one.contains(kasra), isFalse);
    });
  });

  group('reportPdfCashFlowSection', () {
    test('is null without financials', () {
      expect(reportPdfCashFlowSection(state(), CurrencyUnit.toman), isNull);
    });

    test('payments above receipts print the paid net without a sign', () {
      final section = reportPdfCashFlowSection(
        state(fin: financials(receipts: 5000000, payments: 8000000)),
        CurrencyUnit.toman,
      )!;
      expect(section.title, AppStrings.reportsCashFlowSectionTitle);
      expect(section.lines, hasLength(4));
      expect(section.lines.first, AppStrings.reportsCashFlowSubtitle);
      expect(
        section.lines.last,
        '${AppStrings.reportsNetPaidLabelPrefix}'
        '${formatMoney(const MoneyRial(3000000), CurrencyUnit.toman)}',
      );
      expectNoMinus(section.lines);
    });

    test('equal flows print the zero label', () {
      final section = reportPdfCashFlowSection(
        state(fin: financials(receipts: 100, payments: 100)),
        CurrencyUnit.toman,
      )!;
      expect(
        section.lines.last.startsWith(AppStrings.reportsNetZeroLabelPrefix),
        isTrue,
      );
    });

    test('receipts above payments print the received net', () {
      final section = reportPdfCashFlowSection(
        state(fin: financials(receipts: 900, payments: 100)),
        CurrencyUnit.rial,
      )!;
      expect(
        section.lines.last,
        '${AppStrings.reportsNetReceivedLabelPrefix}'
        '${formatMoney(const MoneyRial(800), CurrencyUnit.rial)}',
      );
      expect(
        section.lines[1],
        '${AppStrings.reportsReceivedLabelPrefix}'
        '${formatMoney(const MoneyRial(900), CurrencyUnit.rial)}',
      );
      expect(
        section.lines[2],
        '${AppStrings.reportsPaidLabelPrefix}'
        '${formatMoney(const MoneyRial(100), CurrencyUnit.rial)}',
      );
    });
  });

  group('reportPdfBalancesSection', () {
    test('is null without financials', () {
      expect(reportPdfBalancesSection(state(), CurrencyUnit.toman), isNull);
    });

    test('nothing open prints subtitle and the no-balance message only', () {
      final section = reportPdfBalancesSection(
        state(isAllFarms: true, fin: financials()),
        CurrencyUnit.toman,
      )!;
      expect(
        section.title.startsWith(AppStrings.reportsBalancesTitlePrefix),
        isTrue,
      );
      expect(
        section.title.contains(formatJalali(DateTime(2026, 3, 21))),
        isTrue,
      );
      expect(section.lines, [
        AppStrings.reportsBalancesSubtitle,
        AppStrings.reportsNoBalanceMessage,
      ]);
    });

    test('a receivable with overdue deals gets its overdue line', () {
      final section = reportPdfBalancesSection(
        state(
          fin: financials(
            receivable: balance(remaining: 9000, overdueCount: 2),
          ),
        ),
        CurrencyUnit.toman,
      )!;
      expect(section.lines, hasLength(3));
      expect(section.lines.first, AppStrings.reportsBalancesCycleSubtitle);
      expect(
        section.lines[1].startsWith(AppStrings.reportsReceivableLabelPrefix),
        isTrue,
      );
      expect(
        section.lines[2].startsWith(AppStrings.reportsOverdueLabelPrefix(2)),
        isTrue,
      );
      expect(
        section.lines.any(
          (l) => l.startsWith(AppStrings.reportsPayableLabelPrefix),
        ),
        isFalse,
      );
      expectNoMinus(section.lines);
    });

    test('a payable prints its own line', () {
      final section = reportPdfBalancesSection(
        state(fin: financials(payable: balance(remaining: 500))),
        CurrencyUnit.toman,
      )!;
      expect(section.lines, hasLength(2));
      expect(
        section.lines[1].startsWith(AppStrings.reportsPayableLabelPrefix),
        isTrue,
      );
    });

    test('unreviewed block shows only the non-empty direction', () {
      final section = reportPdfBalancesSection(
        state(fin: financials(unreviewedIncomeCount: 1)),
        CurrencyUnit.toman,
      )!;
      expect(section.lines, contains(AppStrings.reportsUnreviewedTitle));
      expect(section.lines, contains(AppStrings.reportsUnreviewedExplain));
      expect(
        section.lines.any(
          (l) => l.startsWith(AppStrings.reportsUnreviewedIncomeLabelPrefix(1)),
        ),
        isTrue,
      );
      expect(
        section.lines.any(
          (l) =>
              l.startsWith(AppStrings.reportsUnreviewedExpenseLabelPrefix(0)),
        ),
        isFalse,
      );
      expectNoMinus(section.lines);
    });

    test('all-farms and single use different subtitles', () {
      final all = reportPdfBalancesSection(
        state(isAllFarms: true, fin: financials()),
        CurrencyUnit.toman,
      )!;
      final one = reportPdfBalancesSection(
        state(fin: financials()),
        CurrencyUnit.toman,
      )!;
      expect(all.lines.first, AppStrings.reportsBalancesSubtitle);
      expect(one.lines.first, AppStrings.reportsBalancesCycleSubtitle);
    });
  });

  group('events', () {
    test('rows and headers are empty without a karnameh', () {
      expect(reportPdfEventRows(state(), CurrencyUnit.toman), isEmpty);
    });

    test('single-farm rows have three cells in visual order', () {
      final events = threeEvents();
      final report = state(
        karnameh: ReportKarnameh(summary: summary(), events: events),
      );
      final rows = reportPdfEventRows(report, CurrencyUnit.toman);
      final headers = reportPdfEventHeaders(report);
      expect(rows, hasLength(3));
      expect(headers, [
        AppStrings.reportsPdfEventsDetailHeader,
        AppStrings.reportsPdfEventsKindHeader,
        AppStrings.reportsPdfEventsDateHeader,
      ]);
      for (final row in rows) {
        expect(row, hasLength(3));
        expectNoMinus(row);
      }
      expect(
        rows[0][1],
        '${reportEventLetter(ReportEventKind.arrival)} '
        '${reportEventName(ReportEventKind.arrival)}',
      );
      expect(rows[1][0], reportEventDetail(events[1], CurrencyUnit.toman));
      expect(
        rows[1][0].contains(
          formatMoney(const MoneyRial(123456000), CurrencyUnit.toman),
        ),
        isTrue,
      );
      expect(rows.first.last, formatJalali(day));
    });

    test('all-farms rows put the farm first and the date last', () {
      final report = state(
        isAllFarms: true,
        karnameh: ReportKarnameh(
          summary: summary(),
          events: threeEvents(farm: 'مزرعه ۱'),
        ),
      );
      final rows = reportPdfEventRows(report, CurrencyUnit.toman);
      final headers = reportPdfEventHeaders(report);
      expect(headers, [
        AppStrings.reportsPdfEventsFarmHeader,
        AppStrings.reportsPdfEventsDetailHeader,
        AppStrings.reportsPdfEventsKindHeader,
        AppStrings.reportsPdfEventsDateHeader,
      ]);
      expect(rows, hasLength(3));
      for (final row in rows) {
        expect(row, hasLength(4));
        expect(row.first, 'مزرعه ۱');
      }
      expect(rows.first.last, formatJalali(day));
      expect(
        rows.map((r) => r[2]).toList(),
        [
          ReportEventKind.arrival,
          ReportEventKind.sale,
          ReportEventKind.highMortality,
        ].map((k) => '${reportEventLetter(k)} ${reportEventName(k)}').toList(),
      );
    });

    test('long farm names and medication titles pass through', () {
      final farm = 'م' * 150;
      final title = 'د' * 150;
      final report = state(
        isAllFarms: true,
        karnameh: ReportKarnameh(
          summary: summary(),
          events: [
            ReportEvent(
              kind: ReportEventKind.medication,
              day: day,
              bucket: 0,
              flockId: const FlockId('f1'),
              farmName: farm,
              title: title,
            ),
          ],
        ),
      );
      final row = reportPdfEventRows(report, CurrencyUnit.toman).single;
      expect(row.first, farm);
      expect(row[1], title);
    });

    test('none message only for an empty karnameh', () {
      expect(reportPdfEventsNoneMessage(state()), isNull);
      expect(
        reportPdfEventsNoneMessage(
          state(
            karnameh: ReportKarnameh(summary: summary(), events: threeEvents()),
          ),
        ),
        isNull,
      );
      expect(
        reportPdfEventsNoneMessage(
          state(
            karnameh: ReportKarnameh(summary: summary(), events: const []),
          ),
        ),
        AppStrings.reportsEventsNoneMessage,
      );
    });
  });

  test('records title mirrors the screen string', () {
    expect(reportPdfRecordsTitle(), AppStrings.reportsRecordsSectionTitle);
  });

  test('events farm header uses the app term', () {
    expect(AppStrings.reportsPdfEventsFarmHeader, 'مرغداری');
  });

  test('kasra is stripped from rows, headers and titles; hamza stays', () {
    const hamza = 'ٔ';
    final farm = 'مزرعه$hamzaشمال$kasra';
    final report = state(
      isAllFarms: true,
      karnameh: ReportKarnameh(
        summary: summary(),
        events: [
          ReportEvent(
            kind: ReportEventKind.medication,
            day: day,
            bucket: 0,
            flockId: const FlockId('f1'),
            farmName: farm,
            title: 'واکسن$kasra',
          ),
        ],
      ),
    );
    final row = reportPdfEventRows(report, CurrencyUnit.toman).single;
    expect(row.first, 'مزرعه$hamzaشمال');
    expect(row[1], 'واکسن');
    for (final cell in row) {
      expect(cell.contains(kasra), isFalse, reason: cell);
    }
    expect(row.first.contains(hamza), isTrue);
    for (final header in reportPdfEventHeaders(report)) {
      expect(header.contains(kasra), isFalse);
    }
    expect(reportPdfRecordsTitle().contains(kasra), isFalse);
  });

  test('records subtitle mirrors the screen string', () {
    expect(reportPdfRecordsSubtitle(), AppStrings.reportsRecordsSubtitle);
  });
}
