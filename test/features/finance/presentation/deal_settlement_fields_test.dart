import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app_strings.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/features/finance/application/counterparty_controller.dart';
import 'package:poultryfarm/features/finance/domain/finance_models.dart';
import 'package:poultryfarm/features/finance/domain/settlement_models.dart';
import 'package:poultryfarm/features/finance/presentation/deal_settlement_fields.dart';

import '../../../support/fakes.dart';

const ali = Counterparty(id: 'a', name: 'علی خریدار');

void main() {
  group('DealSettlementFieldsController', () {
    late DealSettlementFieldsController fields;
    const total = MoneyRial(1000);

    setUp(() {
      fields = DealSettlementFieldsController(currencyUnit: CurrencyUnit.toman);
      addTearDown(fields.dispose);
    });

    test('cash in full builds paid equal to the total and needs no '
        'counterparty', () {
      expect(fields.mode, DealSettlementMode.cashInFull);
      expect(fields.validate(total: total), isNull);
      final settlement = fields.build(total: total)!;
      expect(settlement.paid, total);
      expect(settlement.counterpartyId, isNull);
      expect(settlement.method, SettlementMethod.cash);
    });

    test('credit without a counterparty fails validation, and builds paid '
        'zero once one is chosen', () {
      fields.setMode(DealSettlementMode.credit);
      expect(
        fields.validate(total: total),
        AppStrings.errorCounterpartyRequiredForBalance,
      );
      fields.setCounterparty(ali);
      expect(fields.validate(total: total), isNull);
      final settlement = fields.build(total: total)!;
      expect(settlement.paid.value, 0);
      expect(settlement.counterpartyId, 'a');
    });

    test('partial must be above zero and below the total after toman '
        'conversion', () {
      fields.setMode(DealSettlementMode.partial);
      fields.setCounterparty(ali);

      fields.partialController.text = '۰';
      expect(fields.validate(total: total), AppStrings.errorPartialPaymentRange);
      // 100 toman is exactly the 1000-rial total: not "partial".
      fields.partialController.text = '۱۰۰';
      expect(fields.validate(total: total), AppStrings.errorPartialPaymentRange);
      fields.partialController.text = '۱۱۰';
      expect(
        fields.validate(total: total),
        AppStrings.errorInitialPaymentExceedsTotal,
      );
      fields.partialController.text = '۵۰';
      expect(fields.validate(total: total), isNull);
      final settlement = fields.build(total: total)!;
      expect(settlement.paid.value, 500);
      expect(settlement.counterpartyId, 'a');
    });

    test('a partial payment without a counterparty is refused', () {
      fields.setMode(DealSettlementMode.partial);
      fields.partialController.text = '۵۰';
      expect(
        fields.validate(total: total),
        AppStrings.errorCounterpartyRequiredForBalance,
      );
    });

    test('in editing mode validate checks nothing and build carries only the '
        'counterparty', () {
      final editing = DealSettlementFieldsController(
        currencyUnit: CurrencyUnit.toman,
        editing: true,
      );
      addTearDown(editing.dispose);
      editing.setCounterparty(ali);
      editing.setDueDate(DateTime(2026, 1, 20, 15));

      expect(editing.validate(total: total), isNull);
      final settlement = editing.build(total: total)!;
      expect(settlement.counterpartyId, 'a');
      expect(settlement.paid.value, 0);
      expect(editing.dueDate, DateTime.utc(2026, 1, 20));
    });

    test('the due date is a calendar day, and is ignored when no balance '
        'remains', () {
      fields.setDueDate(DateTime(2026, 1, 20));
      expect(fields.dueDate, isNull);
      fields.setMode(DealSettlementMode.credit);
      expect(fields.dueDate, DateTime.utc(2026, 1, 20));
    });
  });

  group('DealSettlementFields widget', () {
    late FakeCounterpartyRepository people;

    Future<DealSettlementFieldsController> pump(
      WidgetTester tester, {
      bool editing = false,
    }) async {
      tester.view.physicalSize = const Size(800, 3000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      people = FakeCounterpartyRepository(people: [ali]);
      final fields = DealSettlementFieldsController(
        currencyUnit: CurrencyUnit.toman,
        editing: editing,
      );
      addTearDown(fields.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: SingleChildScrollView(
                child: DealSettlementFields(
                  controller: fields,
                  counterparties: CounterpartyController(people),
                  currencyUnit: CurrencyUnit.toman,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return fields;
    }

    testWidgets('a due date row appears only while a balance remains', (
      tester,
    ) async {
      await pump(tester);
      expect(find.byKey(const Key('deal-due-row')), findsNothing);

      await tester.tap(find.text(AppStrings.dealModeCredit));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('deal-due-row')), findsOneWidget);

      await tester.tap(find.text(AppStrings.dealModePartial));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('deal-due-row')), findsOneWidget);
      expect(find.byKey(const Key('deal-paid-field')), findsOneWidget);

      await tester.tap(find.text(AppStrings.dealModeCashInFull));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('deal-due-row')), findsNothing);
      expect(find.byKey(const Key('deal-paid-field')), findsNothing);
    });

    testWidgets('the method selector offers no check and shows the cheque '
        'hint', (tester) async {
      await pump(tester);

      expect(find.text(AppStrings.settlementMethodCash), findsOneWidget);
      expect(find.text(AppStrings.settlementMethodTransfer), findsOneWidget);
      expect(find.text(AppStrings.settlementMethodOther), findsOneWidget);
      expect(find.text(AppStrings.settlementMethodCheck), findsNothing);
      expect(find.text(AppStrings.dealChequeHint), findsOneWidget);

      // Credit pays nothing now, so there is no method to choose.
      await tester.tap(find.text(AppStrings.dealModeCredit));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.settlementMethodCash), findsNothing);
    });

    testWidgets('choosing a counterparty stores it on the controller', (
      tester,
    ) async {
      final fields = await pump(tester);

      await tester.tap(find.byKey(const Key('deal-counterparty-row')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('علی خریدار'));
      await tester.pumpAndSettle();

      expect(fields.counterparty, ali);
      expect(find.text('علی خریدار'), findsOneWidget);
    });

    testWidgets('editing mode shows only the counterparty and the due date', (
      tester,
    ) async {
      await pump(tester, editing: true);

      expect(find.text(AppStrings.dealModeCredit), findsNothing);
      expect(find.byKey(const Key('deal-paid-field')), findsNothing);
      expect(find.text(AppStrings.settlementMethodCash), findsNothing);
      expect(find.byKey(const Key('deal-counterparty-row')), findsOneWidget);
      expect(find.byKey(const Key('deal-due-row')), findsOneWidget);
    });
  });
}
