import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app_strings.dart';
import 'package:poultryfarm/app/design/metric_row.dart';
import 'package:poultryfarm/core/format/persian_numerals.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/features/reports/domain/report_financial_models.dart';
import 'package:poultryfarm/features/reports/presentation/report_financial_sections.dart';

import '../../../support/ui_preview.dart';

ReportFinancials _financials({
  int receipts = 0,
  int payments = 0,
  int receivable = 0,
  int receivableOverdueCount = 0,
  int receivableOverdue = 0,
  int payable = 0,
  int payableOverdueCount = 0,
  int payableOverdue = 0,
  int unreviewedIncomeCount = 0,
  int unreviewedIncome = 0,
  int unreviewedExpenseCount = 0,
  int unreviewedExpense = 0,
}) => ReportFinancials(
  asOf: DateTime.utc(2026, 1, 31),
  receipts: MoneyRial(receipts),
  payments: MoneyRial(payments),
  receivable: DirectionBalance(
    remaining: MoneyRial(receivable),
    overdueCount: receivableOverdueCount,
    overdueAmount: MoneyRial(receivableOverdue),
  ),
  payable: DirectionBalance(
    remaining: MoneyRial(payable),
    overdueCount: payableOverdueCount,
    overdueAmount: MoneyRial(payableOverdue),
  ),
  unreviewedIncomeCount: unreviewedIncomeCount,
  unreviewedIncome: MoneyRial(unreviewedIncome),
  unreviewedExpenseCount: unreviewedExpenseCount,
  unreviewedExpense: MoneyRial(unreviewedExpense),
  cumulative: const [],
  farmResults: const [],
);

Future<void> _pump(
  WidgetTester tester,
  List<Widget> sections, {
  double width = 412,
  double scale = 1,
}) async {
  await pumpUiPreview(
    tester,
    Scaffold(
      body: SingleChildScrollView(child: Column(children: sections)),
    ),
    'financial-sections',
    width: width,
    textScale: scale,
  );
}

ReportCashFlowSection _cashFlow(ReportFinancials f) =>
    ReportCashFlowSection(financials: f, currencyUnit: CurrencyUnit.rial);

ReportBalancesSection _balances(ReportFinancials f, {bool isAllFarms = true}) =>
    ReportBalancesSection(
      financials: f,
      currencyUnit: CurrencyUnit.rial,
      isAllFarms: isAllFarms,
    );

Iterable<String> _allTexts(WidgetTester tester) => [
  for (final widget in tester.widgetList<Text>(find.byType(Text)))
    widget.textSpan?.toPlainText() ?? widget.data ?? '',
];

/// `testWidgets` with semantics on for the whole body (disposed before the
/// framework's end-of-test check, which an `addTearDown` would miss).
void _semanticsTest(
  String description,
  Future<void> Function(WidgetTester tester) body,
) {
  testWidgets(description, (tester) async {
    final handle = tester.ensureSemantics();
    try {
      await body(tester);
    } finally {
      handle.dispose();
    }
  });
}

void main() {
  _semanticsTest('cash flow shows received, paid and a net-received line', (
    tester,
  ) async {
    await _pump(tester, [_cashFlow(_financials(receipts: 900, payments: 400))]);

    expect(find.byKey(const ValueKey('report-cash-flow')), findsOneWidget);
    expect(find.text(AppStrings.reportsCashFlowSectionTitle), findsOneWidget);
    expect(find.text(AppStrings.reportsCashFlowSubtitle), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        '${AppStrings.reportsReceivedLabelPrefix}${toPersianDigits('900')} ریال',
      ),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(
        '${AppStrings.reportsPaidLabelPrefix}${toPersianDigits('400')} ریال',
      ),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(
        '${AppStrings.reportsNetReceivedLabelPrefix}${toPersianDigits('500')} ریال',
      ),
      findsOneWidget,
    );
  });

  _semanticsTest('net paid shows the net-paid label with the absolute amount', (
    tester,
  ) async {
    await _pump(tester, [_cashFlow(_financials(receipts: 100, payments: 350))]);

    expect(
      find.bySemanticsLabel(
        '${AppStrings.reportsNetPaidLabelPrefix}${toPersianDigits('250')} ریال',
      ),
      findsOneWidget,
    );
    for (final text in _allTexts(tester)) {
      expect(text, isNot(contains('-')));
    }
  });

  _semanticsTest('balances section shows receivable and payable with overdue '
      'lines only when overdue', (tester) async {
    await _pump(tester, [
      _balances(
        _financials(
          receivable: 600,
          receivableOverdueCount: 2,
          receivableOverdue: 450,
          payable: 300,
        ),
      ),
    ]);

    expect(
      find.bySemanticsLabel(
        '${AppStrings.reportsReceivableLabelPrefix}${toPersianDigits('600')} ریال',
      ),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(
        '${AppStrings.reportsPayableLabelPrefix}${toPersianDigits('300')} ریال',
      ),
      findsOneWidget,
    );
    // Overdue only on the receivable side.
    expect(
      find.bySemanticsLabel(
        '${AppStrings.reportsOverdueLabelPrefix(2)}${toPersianDigits('450')} ریال',
      ),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(RegExp('^${RegExp.escape('سررسیدگذشته')}')),
      findsOneWidget,
    );
  });

  _semanticsTest('balances section says there is nothing open when both are '
      'zero', (tester) async {
    await _pump(tester, [_balances(_financials())]);

    expect(find.text(AppStrings.reportsNoBalanceMessage), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        RegExp('^${AppStrings.reportsReceivableLabelPrefix}'),
      ),
      findsNothing,
    );
  });

  _semanticsTest('balances section shows Persian digits for counts and the '
      'Jalali balance date in its title', (tester) async {
    await _pump(tester, [
      _balances(
        _financials(
          receivable: 1000,
          receivableOverdueCount: 3,
          receivableOverdue: 500,
        ),
      ),
    ]);

    // 2026-01-31 is 1404/11/11.
    expect(
      find.text('${AppStrings.reportsBalancesTitlePrefix}۱۴۰۴/۱۱/۱۱'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(
        '${AppStrings.reportsOverdueLabelPrefix(3)}${toPersianDigits('500')} ریال',
      ),
      findsOneWidget,
    );
    expect(AppStrings.reportsOverdueLabelPrefix(3), contains('۳'));
  });

  _semanticsTest(
    'the subtitle differs for the all-farms report and for a cycle '
    'report',
    (tester) async {
      await _pump(tester, [_balances(_financials())]);
      expect(find.text(AppStrings.reportsBalancesSubtitle), findsOneWidget);
      expect(find.text(AppStrings.reportsBalancesCycleSubtitle), findsNothing);

      await _pump(tester, [_balances(_financials(), isAllFarms: false)]);
      expect(
        find.text(AppStrings.reportsBalancesCycleSubtitle),
        findsOneWidget,
      );
      expect(find.text(AppStrings.reportsBalancesSubtitle), findsNothing);
    },
  );

  _semanticsTest('unreviewed rows do not duplicate the summary labels', (
    tester,
  ) async {
    final summaryLabel =
        '${AppStrings.reportsExpensesLabelPrefix}${toPersianDigits('1,000')} ریال';
    await _pump(tester, [
      MetricRow(label: summaryLabel, value: ''),
      _balances(
        _financials(
          unreviewedExpenseCount: 1,
          unreviewedExpense: 1000,
          unreviewedIncomeCount: 2,
          unreviewedIncome: 1000,
        ),
      ),
    ]);

    expect(find.bySemanticsLabel(summaryLabel), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        '${AppStrings.reportsUnreviewedExpenseLabelPrefix(1)}${toPersianDigits('1,000')} ریال',
      ),
      findsOneWidget,
    );
  });

  _semanticsTest('unreviewed block lists counts and sums and is absent when '
      'there are none', (tester) async {
    await _pump(tester, [
      _balances(_financials(unreviewedIncomeCount: 2, unreviewedIncome: 800)),
    ]);
    expect(find.byKey(const ValueKey('report-unreviewed')), findsOneWidget);
    expect(find.text(AppStrings.reportsUnreviewedTitle), findsOneWidget);
    expect(find.text(AppStrings.reportsUnreviewedExplain), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        '${AppStrings.reportsUnreviewedIncomeLabelPrefix(2)}${toPersianDigits('800')} ریال',
      ),
      findsOneWidget,
    );
    // No expense row when that direction has none.
    expect(find.bySemanticsLabel(RegExp('^هزینه: ')), findsNothing);

    await _pump(tester, [_balances(_financials())]);
    expect(find.byKey(const ValueKey('report-unreviewed')), findsNothing);
  });

  _semanticsTest('financial sections fit 360 at scale 1.5 and show no minus '
      'sign', (tester) async {
    const huge = 9999999999999;
    final f = _financials(
      receipts: 100,
      payments: huge,
      receivable: huge,
      receivableOverdueCount: 12,
      receivableOverdue: huge,
      payable: huge,
      payableOverdueCount: 7,
      payableOverdue: huge,
      unreviewedIncomeCount: 120,
      unreviewedIncome: huge,
      unreviewedExpenseCount: 45,
      unreviewedExpense: huge,
    );
    await _pump(
      tester,
      [_cashFlow(f), _balances(f), _balances(f, isAllFarms: false)],
      width: 360,
      scale: 1.5,
    );

    expect(tester.takeException(), isNull);
    for (final text in _allTexts(tester)) {
      expect(text, isNot(contains('-')));
      expect(text, isNot(contains('−')));
    }
    for (final label in [
      AppStrings.reportsNetPaidLabelPrefix,
      AppStrings.reportsOverdueLabelPrefix(7),
    ]) {
      expect(find.bySemanticsLabel(RegExp('^$label')), findsWidgets);
    }
  });

  test('the PDF finance heading keeps its old text', () {
    expect(AppStrings.reportsFinanceSectionTitle, 'گزارش مالی');
    expect(
      AppStrings.reportsRecordsSectionTitle,
      isNot(AppStrings.reportsFinanceSectionTitle),
    );
  });
}
