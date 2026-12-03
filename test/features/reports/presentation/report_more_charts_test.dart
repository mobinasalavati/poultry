import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app_strings.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/core/money/money_format.dart';
import 'package:poultryfarm/features/farms/domain/farm_models.dart';
import 'package:poultryfarm/features/reports/domain/report_chart_data.dart';
import 'package:poultryfarm/features/reports/domain/report_financial_models.dart';
import 'package:poultryfarm/features/reports/domain/report_models.dart';
import 'package:poultryfarm/features/reports/presentation/report_cumulative_chart.dart';
import 'package:poultryfarm/features/reports/presentation/report_farm_comparison.dart';
import 'package:poultryfarm/features/reports/presentation/report_financial_sections.dart';

import '../../../support/ui_preview.dart';

const _unit = CurrencyUnit.rial;

List<CumulativePoint> _points(List<int> records, List<int> money) => [
  for (var i = 0; i < records.length; i++)
    CumulativePoint(
      start: DateTime(2026, 1, 1 + i),
      recordsRial: records[i],
      moneyRial: money[i],
    ),
];

ReportFinancials _financials({
  List<CumulativePoint>? cumulative,
  List<FarmResult> farmResults = const [],
}) => ReportFinancials(
  asOf: DateTime.utc(2026, 1, 31),
  receipts: const MoneyRial(0),
  payments: const MoneyRial(0),
  receivable: const DirectionBalance(
    remaining: MoneyRial(0),
    overdueCount: 0,
    overdueAmount: MoneyRial(0),
  ),
  payable: const DirectionBalance(
    remaining: MoneyRial(0),
    overdueCount: 0,
    overdueAmount: MoneyRial(0),
  ),
  unreviewedIncomeCount: 0,
  unreviewedIncome: const MoneyRial(0),
  unreviewedExpenseCount: 0,
  unreviewedExpense: const MoneyRial(0),
  cumulative: cumulative ?? _points([0, 100, 300], [0, 50, 250]),
  farmResults: farmResults,
);

FarmResult _farm(String name, int result) =>
    FarmResult(farmId: FarmId('id-$name'), farmName: name, resultRial: result);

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

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  double width = 412,
  double scale = 1,
}) => pumpUiPreview(
  tester,
  Scaffold(body: SingleChildScrollView(child: child)),
  'more-charts',
  width: width,
  textScale: scale,
);

CumulativeResultChart _chart(
  List<CumulativePoint> points, {
  ChartBucketUnit unit = ChartBucketUnit.day,
}) => CumulativeResultChart(points: points, unit: unit, currencyUnit: _unit);

ReportMoreChartsSection _section({
  required bool isAllFarms,
  List<FarmResult> farmResults = const [],
}) => ReportMoreChartsSection(
  financials: _financials(farmResults: farmResults),
  period: ReportPeriod.weekly,
  isAllFarms: isAllFarms,
  currencyUnit: _unit,
);

String _money(int value) => formatMoney(MoneyRial(value), _unit);

void main() {
  _semanticsTest('more charts are collapsed by default and open on tap', (
    tester,
  ) async {
    await _pump(tester, _section(isAllFarms: false));

    expect(find.byType(LineChart), findsNothing);
    expect(
      tester.getSemantics(find.text(AppStrings.reportsMoreChartsTitle)),
      isSemantics(isButton: true, hasExpandedState: true, isExpanded: false),
    );

    await tester.tap(find.text(AppStrings.reportsMoreChartsTitle));
    await tester.pumpAndSettle();

    expect(find.byType(LineChart), findsOneWidget);
    expect(
      tester.getSemantics(find.text(AppStrings.reportsMoreChartsTitle)),
      isSemantics(isButton: true, hasExpandedState: true, isExpanded: true),
    );
  });

  _semanticsTest('cumulative chart exposes its semantics label', (
    tester,
  ) async {
    await _pump(tester, _chart(_points([0, 100], [0, 50])));

    expect(
      find.bySemanticsLabel(AppStrings.reportsCumulativeChartSemanticsLabel),
      findsOneWidget,
    );
  });

  _semanticsTest('cumulative chart legend rows wrap at 360 / scale 1.5', (
    tester,
  ) async {
    await _pump(
      tester,
      _chart(_points([0, 9999999999999], [0, 9999999999999])),
      width: 360,
      scale: 1.5,
    );

    expect(tester.takeException(), isNull);
  });

  _semanticsTest('cumulative chart without points says there is not enough '
      'data', (tester) async {
    await _pump(tester, _chart(const []));

    expect(find.byType(LineChart), findsNothing);
    expect(find.text(AppStrings.insufficientData), findsOneWidget);
  });

  _semanticsTest('cumulative chart labels both lines with their final values '
      'and a loss reads as loss', (tester) async {
    await _pump(tester, _chart(_points([0, 200, -400], [0, 100, 250])));

    expect(
      find.text(AppStrings.reportsCumulativeRecordsLegend),
      findsOneWidget,
    );
    expect(find.text(AppStrings.reportsCumulativeMoneyLegend), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        '${AppStrings.profitOrLossLabelPrefix(true)}${_money(400)}',
      ),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(
        '${AppStrings.reportsNetReceivedLabelPrefix}${_money(250)}',
      ),
      findsOneWidget,
    );
    for (final widget in tester.widgetList<Text>(find.byType(Text))) {
      expect(
        widget.textSpan?.toPlainText() ?? widget.data ?? '',
        isNot(contains('-')),
      );
    }
  });

  _semanticsTest('cumulative chart draws the money line dashed', (
    tester,
  ) async {
    await _pump(tester, _chart(_points([0, 100, 300], [0, 50, 250])));

    final bars = tester
        .widget<LineChart>(find.byType(LineChart))
        .data
        .lineBarsData;
    expect(bars, hasLength(2));
    expect(bars[0].dashArray, isNull);
    expect(bars[1].dashArray, isNotNull);
  });

  _semanticsTest('cumulative chart with a single point does not throw', (
    tester,
  ) async {
    await _pump(tester, _chart(_points([500], [200])));

    expect(tester.takeException(), isNull);
    expect(find.byType(LineChart), findsOneWidget);
  });

  _semanticsTest('farm comparison is shown only for the all-farms report '
      'with two or more farms', (tester) async {
    Future<void> open(Widget section) async {
      await _pump(tester, section);
      await tester.tap(find.text(AppStrings.reportsMoreChartsTitle));
      await tester.pumpAndSettle();
    }

    await open(
      _section(
        isAllFarms: false,
        farmResults: [_farm('الف', 1), _farm('ب', 2)],
      ),
    );
    expect(find.byType(FarmComparisonBars), findsNothing);

    await open(_section(isAllFarms: true, farmResults: [_farm('الف', 1)]));
    expect(find.byType(FarmComparisonBars), findsNothing);

    await open(
      _section(isAllFarms: true, farmResults: [_farm('الف', 1), _farm('ب', 2)]),
    );
    expect(find.byType(FarmComparisonBars), findsOneWidget);
  });

  _semanticsTest('farm comparison bars scale to the largest magnitude and '
      'mark losses', (tester) async {
    await _pump(
      tester,
      FarmComparisonBars(
        results: [_farm('الف', 1000), _farm('ب', -500)],
        currencyUnit: _unit,
      ),
    );

    final track = tester
        .getSize(find.byKey(const ValueKey('farm-track-0')))
        .width;
    final first = tester
        .getSize(find.byKey(const ValueKey('farm-bar-0')))
        .width;
    final second = tester
        .getSize(find.byKey(const ValueKey('farm-bar-1')))
        .width;
    expect(first, closeTo(track, 0.5));
    expect(second, closeTo(first / 2, 0.5));
    expect(
      find.bySemanticsLabel(
        '${AppStrings.profitOrLossLabelPrefix(true)}${_money(500)}',
      ),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(
        '${AppStrings.profitOrLossLabelPrefix(false)}${_money(1000)}',
      ),
      findsOneWidget,
    );
  });

  _semanticsTest('more charts fit 360 at scale 1.5', (tester) async {
    await _pump(
      tester,
      ReportMoreChartsSection(
        financials: _financials(
          cumulative: _points(
            [0, 9999999999999, -9999999999999],
            [0, 1, 9999999999999],
          ),
          farmResults: [
            _farm(
              'مرغداری با یک نام بسیار بسیار طولانی برای آزمون چیدمان',
              9999999999999,
            ),
            _farm('ب', -9999999999999),
          ],
        ),
        period: ReportPeriod.weekly,
        isAllFarms: true,
        currencyUnit: _unit,
      ),
      width: 360,
      scale: 1.5,
    );
    await tester.tap(find.text(AppStrings.reportsMoreChartsTitle));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(FarmComparisonBars), findsOneWidget);
  });
}
