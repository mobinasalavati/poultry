import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/design/jalali_date_picker.dart';

void main() {
  testWidgets(
    'calendar keeps previous on the left and next on the right in RTL',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          builder: (_, child) =>
              Directionality(textDirection: TextDirection.rtl, child: child!),
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showJalaliDatePicker(
                  context: context,
                  firstDate: DateTime(2025, 11, 1),
                  lastDate: DateTime(2026, 3, 1),
                  initialDate: DateTime(2026, 1, 15),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      final previous = find.byTooltip('ماه قبل');
      final next = find.byTooltip('ماه بعد');
      expect(
        tester.getCenter(previous).dx,
        greaterThan(tester.getCenter(next).dx),
      );
      expect(find.text('دی ۱۴۰۴'), findsOneWidget);
      await tester.tap(previous);
      await tester.pumpAndSettle();
      expect(find.text('آذر ۱۴۰۴'), findsOneWidget);
      await tester.tap(next);
      await tester.pumpAndSettle();
      expect(find.text('دی ۱۴۰۴'), findsOneWidget);
    },
  );
}
