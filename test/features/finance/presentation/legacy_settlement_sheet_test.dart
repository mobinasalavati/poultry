import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app_strings.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/features/finance/application/counterparty_controller.dart';
import 'package:poultryfarm/features/finance/application/settlement_controller.dart';
import 'package:poultryfarm/features/finance/domain/finance_models.dart';
import 'package:poultryfarm/features/finance/domain/settlement_models.dart';
import 'package:poultryfarm/features/finance/presentation/legacy_settlement_sheet.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';
import 'package:shamsi_date/shamsi_date.dart';

import '../../../support/fakes.dart';

const ali = Counterparty(id: 'a', name: 'علی خریدار');

FinancialEntry unreviewed() => FinancialEntry(
  id: 'old-1',
  flockId: const FlockId('f'),
  category: 'فروش',
  amount: const MoneyRial(1000),
  direction: FinanceDirection.income,
  // An instant: 20:30Z on the 11th is local midnight of the 12th on +3:30.
  entryDate: DateTime.utc(2026, 1, 11, 20, 30),
  paymentMethod: PaymentMethod.cash,
);

void main() {
  late FakeSettlementRepository settlements;
  late FakeCounterpartyRepository people;
  bool? result;

  Future<void> openSheet(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    settlements = FakeSettlementRepository();
    people = FakeCounterpartyRepository(people: [ali]);
    result = null;
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                key: const Key('open'),
                onPressed: () async => result = await showLegacySettlementSheet(
                  context,
                  entry: unreviewed(),
                  settlements: SettlementController(settlements),
                  counterparties: CounterpartyController(people),
                  currencyUnit: CurrencyUnit.toman,
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('open')));
    await tester.pumpAndSettle();
  }

  Future<void> chooseAli(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('deal-counterparty-row')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('علی خریدار'));
    await tester.pumpAndSettle();
  }

  testWidgets('says the decision is final', (tester) async {
    await openSheet(tester);
    expect(find.text(AppStrings.legacyFinalNote), findsOneWidget);
  });

  testWidgets('paid in full on a date calls settleLegacyEntry with that '
      'date', (tester) async {
    await openSheet(tester);

    await tester.tap(find.byKey(const Key('legacy-confirm')));
    await tester.pumpAndSettle();

    final call = settlements.legacySettled.single;
    expect(call.$1, 'old-1');
    expect(call.$2.paid.value, 1000);
    // The paid-on day defaults to the entry's own calendar day (11th UTC).
    expect(call.$3, DateTime.utc(2026, 1, 11));
    expect(result, isTrue);
  });

  testWidgets('unpaid requires a counterparty', (tester) async {
    await openSheet(tester);

    await tester.tap(find.text(AppStrings.dealModeCredit));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('legacy-confirm')));
    await tester.pumpAndSettle();

    expect(settlements.legacySettled, isEmpty);
    expect(
      find.text(AppStrings.errorCounterpartyRequiredForBalance),
      findsOneWidget,
    );

    await chooseAli(tester);
    await tester.tap(find.byKey(const Key('legacy-confirm')));
    await tester.pumpAndSettle();

    final call = settlements.legacySettled.single;
    expect(call.$2.paid.value, 0);
    expect(call.$2.counterpartyId, 'a');
    expect(result, isTrue);
  });

  testWidgets('the chosen due date is passed to settleLegacyEntry', (
    tester,
  ) async {
    await openSheet(tester);
    await tester.tap(find.text(AppStrings.dealModeCredit));
    await tester.pumpAndSettle();
    await chooseAli(tester);

    await tester.tap(find.byKey(const Key('deal-due-row')));
    await tester.pumpAndSettle();
    final now = Jalali.fromDateTime(DateTime.now());
    await tester.tap(find.text(_persian(now.monthLength)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('legacy-confirm')));
    await tester.pumpAndSettle();

    final picked = Jalali(now.year, now.month, now.monthLength).toDateTime();
    expect(
      settlements.legacySettled.single.$4,
      DateTime.utc(picked.year, picked.month, picked.day),
    );
  });
}

String _persian(int number) => number
    .toString()
    .split('')
    .map((digit) => '۰۱۲۳۴۵۶۷۸۹'[int.parse(digit)])
    .join();
