import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/design/metric_row.dart';
import 'package:poultryfarm/app/design/tokens.dart';

Widget _wrap(Widget child) {
  return Directionality(
    textDirection: TextDirection.rtl,
    child: Material(child: child),
  );
}

Color _valueColor(WidgetTester tester, String value) {
  return tester.widget<Text>(find.text(value)).style!.color!;
}

void main() {
  group('MetricRow', () {
    testWidgets('renders label and value', (tester) async {
      await tester.pumpWidget(
        _wrap(const MetricRow(label: 'موجودی', value: '۱۲۳')),
      );

      expect(find.text('موجودی'), findsOneWidget);
      expect(find.text('۱۲۳'), findsOneWidget);
    });

    testWidgets('neutral tone renders the value in ink', (tester) async {
      await tester.pumpWidget(
        _wrap(const MetricRow(label: 'برچسب', value: '۱۰')),
      );

      expect(_valueColor(tester, '۱۰'), AppColors.ink);
    });

    testWidgets('positive tone renders the value in pine', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const MetricRow(
            label: 'برچسب',
            value: '۱۰',
            tone: MetricTone.positive,
          ),
        ),
      );

      expect(_valueColor(tester, '۱۰'), AppColors.pine);
    });

    testWidgets('negative tone renders the value in rust', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const MetricRow(
            label: 'برچسب',
            value: '۱۰',
            tone: MetricTone.negative,
          ),
        ),
      );

      expect(_valueColor(tester, '۱۰'), AppColors.rust);
    });
  });
}
