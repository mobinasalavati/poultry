import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app_theme.dart';
import 'package:poultryfarm/app/design/money_value.dart';
import 'package:poultryfarm/core/money/money.dart';

void main() {
  testWidgets(
    'a long amount retains its currency on one line with large text',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.build(),
          home: Scaffold(
            body: MediaQuery(
              data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
              child: const Directionality(
                textDirection: TextDirection.rtl,
                child: SizedBox(
                  width: 160,
                  child: MoneyValue(
                    amount: MoneyRial(-1234567800),
                    unit: CurrencyUnit.toman,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      final amount = find.text('-۱۲۳,۴۵۶,۷۸۰ تومان');
      expect(amount, findsOneWidget);
      expect(tester.getSize(amount).height, lessThanOrEqualTo(44));
      expect(tester.takeException(), isNull);
    },
  );
}
