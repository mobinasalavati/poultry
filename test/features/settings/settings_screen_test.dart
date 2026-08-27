import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/features/settings/presentation/settings_screen.dart';

void main() {
  testWidgets('updates currency and biometric preferences locally', (tester) async {
    CurrencyUnit? selectedCurrency;
    bool? selectedBiometric;
    await tester.pumpWidget(
      MaterialApp(
        home: SettingsScreen(
          farmName: 'مزرعه نمونه',
          currencyUnit: CurrencyUnit.rial,
          biometricEnabled: false,
          onCurrencyChanged: (value) async {
            selectedCurrency = value;
            return true;
          },
          onBiometricChanged: (value) async {
            selectedBiometric = value;
            return true;
          },
        ),
      ),
    );

    await tester.tap(find.text('ریال'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('تومان').last);
    await tester.pump();
    await tester.tap(find.byType(Switch));
    await tester.pump();

    expect(find.text('مزرعه نمونه'), findsOneWidget);
    expect(find.text('اطلاعات حساب مزرعه'), findsOneWidget);
    expect(selectedCurrency, CurrencyUnit.toman);
    expect(selectedBiometric, isTrue);
  });
}
