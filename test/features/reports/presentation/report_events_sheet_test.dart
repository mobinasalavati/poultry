import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app_strings.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';
import 'package:poultryfarm/features/reports/application/report_chart_labels.dart';
import 'package:poultryfarm/features/reports/domain/report_chart_data.dart';
import 'package:poultryfarm/features/reports/domain/report_event_models.dart';
import 'package:poultryfarm/features/reports/presentation/report_event_markers.dart';
import 'package:poultryfarm/features/reports/presentation/report_events_sheet.dart';

import '../../../support/ui_preview.dart';

final _starts = [for (var i = 0; i < 12; i++) DateTime(2026, 1, 1 + 7 * i)];

ReportEvent _event(
  ReportEventKind kind,
  int bucket, {
  String? farm,
  int? count,
  MoneyRial? amount,
  String? title,
  DateTime? scheduled,
}) => ReportEvent(
  kind: kind,
  day: DateTime(2026, 1, 1 + 7 * bucket),
  bucket: bucket,
  flockId: const FlockId('f1'),
  farmName: farm,
  count: count,
  amount: amount,
  title: title,
  scheduledDay: scheduled,
);

List<ReportEvent> _many({
  List<int> buckets = const [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11],
}) => [
  for (final b in buckets)
    for (var k = 0; k < 4; k++)
      _event(
        ReportEventKind.sale,
        b,
        farm: 'مزرعه',
        count: 100 + k,
        amount: const MoneyRial(1000000),
      ),
];

Future<void> _pump(
  WidgetTester tester,
  List<ReportEvent> events, {
  int initialBucket = 0,
  bool isAllFarms = false,
  double width = 412,
  double textScale = 1,
}) => pumpUiPreview(
  tester,
  Scaffold(
    body: ReportEventsSheet(
      events: events,
      unit: ChartBucketUnit.week,
      bucketStarts: _starts,
      initialBucket: initialBucket,
      isAllFarms: isAllFarms,
      currencyUnit: CurrencyUnit.toman,
    ),
  ),
  'report_events_sheet',
  width: width,
  textScale: textScale,
);

String _header(int b) => chartBucketLabel(ChartBucketUnit.week, _starts[b], b);

void main() {
  testWidgets('opening at bucket 8 scrolls its group into view', (
    tester,
  ) async {
    await _pump(tester, _many(), initialBucket: 8);
    await tester.pumpAndSettle();
    final top = tester.getTopLeft(find.text(_header(8))).dy;
    expect(top, greaterThanOrEqualTo(0));
    expect(top, lessThan(860));
    expect(find.text(_header(0)).hitTestable(), findsNothing);
  });

  testWidgets('falls back to the nearest later bucket with events', (
    tester,
  ) async {
    await _pump(tester, _many(buckets: [0, 10]), initialBucket: 5);
    await tester.pumpAndSettle();
    final top = tester.getTopLeft(find.text(_header(10))).dy;
    expect(top, greaterThanOrEqualTo(0));
    expect(top, lessThan(860));
  });

  testWidgets('falls back to the nearest earlier bucket when none follow', (
    tester,
  ) async {
    await _pump(tester, _many(buckets: [0, 8]), initialBucket: 11);
    await tester.pumpAndSettle();
    final top = tester.getTopLeft(find.text(_header(8))).dy;
    expect(top, greaterThanOrEqualTo(0));
    expect(top, lessThan(860));
  });

  testWidgets('one row per event and one header per bucket', (tester) async {
    await _pump(tester, _many(buckets: [0, 1]));
    expect(find.byType(ReportEventGlyph), findsNWidgets(8));
    expect(find.text(_header(0)), findsOneWidget);
    expect(find.text(_header(1)), findsOneWidget);
  });

  testWidgets('bucket headers are semantic headers', (tester) async {
    final handle = tester.ensureSemantics();
    await _pump(tester, _many(buckets: [0, 1]));
    final node = tester.getSemantics(find.text(_header(0)));
    expect(node.flagsCollection.isHeader, isTrue);
    handle.dispose();
  });

  testWidgets('farm name only when all farms', (tester) async {
    final events = [
      _event(ReportEventKind.arrival, 0, farm: 'مزرعه‌الف', count: 10),
    ];
    await _pump(tester, events, isAllFarms: false);
    expect(find.text('مزرعه‌الف'), findsNothing);
    await _pump(tester, events, isAllFarms: true);
    expect(find.text('مزرعه‌الف'), findsOneWidget);
  });

  testWidgets('sale row semantics and unsigned money', (tester) async {
    final handle = tester.ensureSemantics();
    await _pump(tester, [
      _event(
        ReportEventKind.sale,
        0,
        count: 250,
        amount: const MoneyRial(5000000),
      ),
    ]);
    final label = tester
        .getSemantics(
          find.bySemanticsLabel(RegExp(AppStrings.reportEventNameSale)).first,
        )
        .label;
    expect(label, contains(AppStrings.reportEventNameSale));
    expect(label, contains('۲۵۰'));
    expect(label, contains('۵۰۰,۰۰۰'));
    expect(label, isNot(contains('-')));
    expect(label, isNot(contains('−')));
    for (final text in tester.widgetList<Text>(find.byType(Text))) {
      final data = text.data ?? '';
      expect(data, isNot(contains('-')));
      expect(data, isNot(contains('−')));
    }
    handle.dispose();
  });

  testWidgets('medication row shows the scheduled prefix', (tester) async {
    await _pump(tester, [
      _event(
        ReportEventKind.medication,
        0,
        title: 'واکسن',
        scheduled: DateTime(2026, 1, 1),
      ),
      _event(ReportEventKind.medication, 1, title: 'دارو'),
    ]);
    expect(
      find.textContaining(AppStrings.reportsEventScheduledOnPrefix),
      findsOneWidget,
    );
  });

  testWidgets('no overflow at 360 wide, scale 1.5', (tester) async {
    await _pump(
      tester,
      _many(buckets: [0, 1]),
      isAllFarms: true,
      width: 360,
      textScale: 1.5,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty list shows the none message', (tester) async {
    await _pump(tester, const []);
    expect(find.text(AppStrings.reportsEventsNoneMessage), findsOneWidget);
  });
}
