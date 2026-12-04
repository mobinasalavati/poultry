import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app_strings.dart';
import 'package:poultryfarm/app/design/tokens.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';
import 'package:poultryfarm/features/reports/application/report_karnameh_text.dart';
import 'package:poultryfarm/features/reports/domain/report_event_models.dart';
import 'package:poultryfarm/features/reports/presentation/report_event_markers.dart';

import '../../../support/ui_preview.dart';

ReportEvent _event(ReportEventKind kind, int bucket) => ReportEvent(
  kind: kind,
  day: DateTime(2026, 1, 1 + bucket),
  bucket: bucket,
  flockId: const FlockId('f1'),
);

void main() {
  test('bucketIndexAtX maps and clamps', () {
    expect(bucketIndexAtX(0, 300, 10), 0);
    expect(bucketIndexAtX(299.9, 300, 10), 9);
    expect(bucketIndexAtX(300, 300, 10), 9);
    expect(bucketIndexAtX(-5, 300, 10), 0);
    expect(bucketIndexAtX(100, 300, 1), 0);
    expect(bucketIndexAtX(1, 0, 5), 0);
    expect(bucketIndexAtX(1, 300, 0), 0);
  });

  Future<List<int>> pumpRow(
    WidgetTester tester,
    List<ReportEvent> events,
    int buckets, {
    double textScale = 1,
  }) async {
    final taps = <int>[];
    await pumpUiPreview(
      tester,
      Scaffold(
        body: Padding(
          padding: const EdgeInsets.only(top: AppSpacing.lg),
          child: ReportEventMarkerRow(
            events: events,
            bucketCount: buckets,
            onTap: taps.add,
          ),
        ),
      ),
      'report_event_markers',
      width: 360,
      textScale: textScale,
    );
    return taps;
  }

  Finder glyphs() => find.byType(ReportEventGlyph);
  final row = find.byType(ReportEventMarkerRow);

  testWidgets('bucket order is left to right', (tester) async {
    await pumpRow(tester, [
      _event(ReportEventKind.sale, 2),
      _event(ReportEventKind.arrival, 0),
    ], 3);
    final all = tester.widgetList<ReportEventGlyph>(glyphs()).toList();
    final arrival = find.byWidgetPredicate(
      (w) => w is ReportEventGlyph && w.kind == ReportEventKind.arrival,
    );
    final sale = find.byWidgetPredicate(
      (w) => w is ReportEventGlyph && w.kind == ReportEventKind.sale,
    );
    expect(all.length, 2);
    expect(tester.getCenter(arrival).dx, lessThan(tester.getCenter(sale).dx));
  });

  testWidgets('five kinds stack in kind order', (tester) async {
    await pumpRow(tester, [
      for (final k in ReportEventKind.values.reversed) _event(k, 0),
    ], 3);
    final letters = tester
        .widgetList<ReportEventGlyph>(glyphs())
        .map((g) => g.kind)
        .toList();
    expect(letters.length, 5);
    final sorted = [...ReportEventKind.values]
      ..sort(
        (a, b) => tester
            .getCenter(
              find.byWidgetPredicate(
                (w) => w is ReportEventGlyph && w.kind == a,
              ),
            )
            .dy
            .compareTo(
              tester
                  .getCenter(
                    find.byWidgetPredicate(
                      (w) => w is ReportEventGlyph && w.kind == b,
                    ),
                  )
                  .dy,
            ),
      );
    expect(sorted, ReportEventKind.values);
    for (final k in ReportEventKind.values) {
      expect(find.text(reportEventLetter(k)), findsOneWidget);
    }
  });

  testWidgets('taps map to slots, including empty ones', (tester) async {
    final taps = await pumpRow(tester, [_event(ReportEventKind.sale, 0)], 3);
    final topLeft = tester.getTopLeft(row);
    final topRight = tester.getTopRight(row);
    final h = tester.getSize(row).height;
    expect(h, greaterThanOrEqualTo(AppSpacing.targetMin));
    await tester.tapAt(topLeft + Offset(1, h / 2));
    await tester.tapAt(topRight + Offset(-1, h / 2));
    await tester.tapAt(
      Offset((topLeft.dx + topRight.dx) / 2, topLeft.dy + h / 2),
    );
    expect(taps, [0, 2, 1]);
  });

  testWidgets('semantics: one button, no glyph text', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpRow(tester, [
      for (final k in ReportEventKind.values) _event(k, 1),
    ], 3);
    expect(
      find.bySemanticsLabel('${AppStrings.reportsEventsRowLabelPrefix}۵'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(reportEventLetter(ReportEventKind.sale)),
      findsNothing,
    );
    final node = tester.getSemantics(
      find.bySemanticsLabel('${AppStrings.reportsEventsRowLabelPrefix}۵'),
    );
    expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
    handle.dispose();
  });

  testWidgets('40 buckets: no overflow, glyphs fit slots', (tester) async {
    await pumpRow(tester, [
      for (var b = 0; b < 40; b++) _event(ReportEventKind.sale, b),
    ], 40);
    expect(tester.takeException(), isNull);
    final slot = tester.getSize(row).width / 40;
    for (final e in glyphs().evaluate()) {
      expect(
        tester.getSize(find.byWidget(e.widget)).width,
        lessThanOrEqualTo(slot),
      );
    }
  });

  testWidgets('text scale 1.5 does not overflow', (tester) async {
    await pumpRow(
      tester,
      [for (final k in ReportEventKind.values) _event(k, 0)],
      3,
      textScale: 1.5,
    );
    expect(tester.takeException(), isNull);
  });
}
