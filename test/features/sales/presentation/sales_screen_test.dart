import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app_strings.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/core/money/money_format.dart';
import 'package:poultryfarm/features/finance/application/counterparty_controller.dart';
import 'package:poultryfarm/features/finance/application/settlement_controller.dart';
import 'package:poultryfarm/features/finance/domain/finance_models.dart';
import 'package:poultryfarm/features/finance/domain/settlement_models.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';
import 'package:poultryfarm/features/sales/application/sales_controller.dart';
import 'package:poultryfarm/features/sales/domain/sale_models.dart';
import 'package:poultryfarm/features/sales/presentation/sales_screen.dart';

import '../../../support/fakes.dart';

const flockId = FlockId('flock-1');

Sale sale(
  String id, {
  int birds = 30,
  int amount = 4000000,
  double? weight,
  String? note,
  String? counterpartyId,
  EntrySettlementState state = EntrySettlementState.unreviewed,
  int settled = 0,
}) => Sale(
  id: id,
  flockId: flockId,
  date: DateTime.utc(2026, 12, 1),
  birds: birds,
  totalAmount: MoneyRial(amount),
  financialEntryId: 'entry-$id',
  totalWeightKg: weight,
  note: note,
  counterpartyId: counterpartyId,
  settlementState: state,
  settled: MoneyRial(settled),
);

const ali = Counterparty(id: 'a', name: 'علی خریدار');
const gone = Counterparty(id: 'g', name: 'خریدار قدیمی', archived: true);

void main() {
  late FakeSalesRepository sales;
  late FakeStockRepository stock;
  late FakeCounterpartyRepository people;
  late FakeSettlementRepository settlements;

  setUp(() {
    sales = FakeSalesRepository();
    stock = FakeStockRepository(live: 70);
    people = FakeCounterpartyRepository(people: [ali, gone]);
    settlements = FakeSettlementRepository();
  });

  Future<void> pumpScreen(
    WidgetTester tester, {
    CurrencyUnit unit = CurrencyUnit.rial,
  }) async {
    tester.view.physicalSize = const Size(900, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: SalesScreen(
          controller: SalesController(sales, stock),
          counterparties: CounterpartyController(people),
          settlements: SettlementController(settlements),
          flockId: flockId,
          contextLabel: 'مرغداری آزمون · گله اول',
          currencyUnit: unit,
          initialBirds: 100,
          date: DateTime(2026, 12, 3),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder field(String label) => find.widgetWithText(TextField, label);

  Future<void> fill(
    WidgetTester tester, {
    String birds = '',
    String weight = '',
    String amount = '',
  }) async {
    if (birds.isNotEmpty) {
      await tester.enterText(field(AppStrings.saleBirdsLabel), birds);
    }
    if (weight.isNotEmpty) {
      await tester.enterText(field(AppStrings.saleWeightLabel), weight);
    }
    if (amount.isNotEmpty) {
      await tester.enterText(field(AppStrings.saleAmountLabel), amount);
    }
  }

  Future<void> save(WidgetTester tester) async {
    await tester.tap(find.text(AppStrings.save));
    await tester.pumpAndSettle();
  }

  String textOf(WidgetTester tester, String label) =>
      tester.widget<TextField>(field(label)).controller!.text;

  testWidgets('shows the remaining live birds and the context label', (
    tester,
  ) async {
    await pumpScreen(tester);

    expect(find.text('مرغداری آزمون · گله اول'), findsOneWidget);
    expect(find.textContaining('۷۰'), findsWidgets);
    expect(find.textContaining('۱۰۰'), findsWidgets);
  });

  testWidgets('saving a valid sale calls the controller and clears the form', (
    tester,
  ) async {
    await pumpScreen(tester);

    await fill(tester, birds: '30', amount: '12000000');
    await save(tester);

    final draft = sales.created.single;
    expect(draft.birds, 30);
    expect(draft.totalAmount.value, 12000000);
    expect(draft.totalWeightKg, isNull);
    expect(draft.flockId, flockId);
    expect(draft.date, DateTime.utc(2026, 12, 3));
    expect(textOf(tester, AppStrings.saleBirdsLabel), isEmpty);
    expect(textOf(tester, AppStrings.saleAmountLabel), isEmpty);
  });

  testWidgets('Persian digits in birds, weight and amount are accepted', (
    tester,
  ) async {
    await pumpScreen(tester);

    await fill(tester, birds: '۳۰', weight: '۱۸۵۰٫۵', amount: '۱۲۰۰۰۰۰۰');
    await save(tester);

    final draft = sales.created.single;
    expect(draft.birds, 30);
    expect(draft.totalWeightKg, 1850.5);
    expect(draft.totalAmount.value, 12000000);
  });

  testWidgets('missing birds or amount shows the validation message', (
    tester,
  ) async {
    await pumpScreen(tester);

    await fill(tester, birds: '30');
    await save(tester);

    expect(find.text(AppStrings.saleValidationError), findsOneWidget);
    expect(sales.created, isEmpty);
  });

  testWidgets('a sale above the remaining birds shows the stock error and '
      'keeps the form', (tester) async {
    sales.error = StateError(AppStrings.errorStockNegative);
    await pumpScreen(tester);

    await fill(tester, birds: '150', amount: '1000');
    await save(tester);

    expect(find.text(AppStrings.errorStockNegative), findsOneWidget);
    expect(textOf(tester, AppStrings.saleBirdsLabel), '150');
    expect(textOf(tester, AppStrings.saleAmountLabel), isNotEmpty);
  });

  testWidgets('a date or value rejected as an ArgumentError shows its text', (
    tester,
  ) async {
    sales.error = ArgumentError(AppStrings.errorSaleInFuture);
    await pumpScreen(tester);

    await fill(tester, birds: '5', amount: '1000');
    await save(tester);

    expect(find.text(AppStrings.errorSaleInFuture), findsOneWidget);
  });

  testWidgets('the per-kg price appears only when a weight is recorded', (
    tester,
  ) async {
    sales.sales.addAll([
      sale('with', weight: 1000), // 4,000,000 / 1000 = 4,000 per kg
      sale('without'),
    ]);
    await pumpScreen(tester);

    expect(find.textContaining(AppStrings.salePerKgSuffix), findsOneWidget);
    expect(find.textContaining('۴,۰۰۰'), findsWidgets);
  });

  testWidgets('tapping edit on a row prefills the form and updates it', (
    tester,
  ) async {
    sales.sales.add(sale('s1', birds: 30, amount: 4000000, weight: 55.5));
    await pumpScreen(tester);

    await tester.tap(find.byTooltip(AppStrings.saleEditTooltip));
    await tester.pumpAndSettle();

    expect(textOf(tester, AppStrings.saleBirdsLabel), '۳۰');
    expect(find.text(AppStrings.saleUpdateAction), findsOneWidget);

    await tester.enterText(field(AppStrings.saleBirdsLabel), '۳۵');
    await tester.tap(find.text(AppStrings.saleUpdateAction));
    await tester.pumpAndSettle();

    expect(sales.updated.single.$1, 's1');
    expect(sales.updated.single.$2.birds, 35);
    expect(sales.created, isEmpty);
  });

  testWidgets('delete asks for confirmation first', (tester) async {
    sales.sales.add(sale('s1'));
    await pumpScreen(tester);

    await tester.tap(find.byTooltip(AppStrings.saleDeleteTooltip));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.saleDeleteConfirmTitle), findsOneWidget);
    await tester.tap(find.text(AppStrings.saleDeleteCancelAction));
    await tester.pumpAndSettle();
    expect(sales.deleted, isEmpty);

    await tester.tap(find.byTooltip(AppStrings.saleDeleteTooltip));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.saleDeleteConfirmAction));
    await tester.pumpAndSettle();
    expect(sales.deleted, ['s1']);
  });

  testWidgets('choosing an adoptable income entry fixes the amount and sends '
      'adoptEntryId', (tester) async {
    sales.adoptable.add(
      FinancialEntry(
        id: 'inc-1',
        flockId: flockId,
        category: 'فروش مرغ',
        amount: const MoneyRial(5000000),
        direction: FinanceDirection.income,
        entryDate: DateTime.utc(2026, 11, 28),
        paymentMethod: PaymentMethod.cash,
      ),
    );
    await pumpScreen(tester);

    await tester.tap(find.text(AppStrings.saleAdoptAction));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.saleAdoptSheetTitle), findsOneWidget);
    await tester.tap(find.textContaining('۵,۰۰۰,۰۰۰'));
    await tester.pumpAndSettle();

    expect(textOf(tester, AppStrings.saleAmountLabel), '۵,۰۰۰,۰۰۰');
    // The amount is locked to the entry: typing is ignored.
    await tester.enterText(field(AppStrings.saleAmountLabel), '1');
    await tester.pump();
    await fill(tester, birds: '40');
    await save(tester);

    final draft = sales.created.single;
    expect(draft.adoptEntryId, 'inc-1');
    expect(draft.birds, 40);
    expect(draft.totalAmount.value, 5000000);
  });

  testWidgets('a flock with no unlinked income says so', (tester) async {
    await pumpScreen(tester);

    await tester.tap(find.text(AppStrings.saleAdoptAction));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.saleAdoptEmptyMessage), findsOneWidget);
  });
  Future<void> chooseBuyer(WidgetTester tester, String name) async {
    await tester.tap(find.byKey(const Key('deal-counterparty-row')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(name).last);
    await tester.pumpAndSettle();
  }

  testWidgets('a new sale defaults to cash in full and saves paid equal to '
      'the total', (tester) async {
    await pumpScreen(tester);

    await fill(tester, birds: '30', amount: '12000000');
    await save(tester);

    final settlement = sales.created.single.settlement!;
    expect(settlement.paid.value, 12000000);
    expect(settlement.counterpartyId, isNull);
    expect(sales.created.single.dueDate, isNull);
  });

  testWidgets('credit without a buyer shows the message and does not save', (
    tester,
  ) async {
    await pumpScreen(tester);
    await fill(tester, birds: '30', amount: '12000000');

    await tester.tap(find.text(AppStrings.dealModeCredit));
    await tester.pumpAndSettle();
    await save(tester);

    expect(
      find.text(AppStrings.errorCounterpartyRequiredForBalance),
      findsOneWidget,
    );
    expect(sales.created, isEmpty);
  });

  testWidgets('partial with the amount typed in Persian toman converts to '
      'rial', (tester) async {
    await pumpScreen(tester, unit: CurrencyUnit.toman);
    await fill(tester, birds: '30', amount: '۱۰۰۰');

    await tester.tap(find.text(AppStrings.dealModePartial));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byKey(const Key('deal-paid-field')),
        matching: find.byType(TextField),
      ),
      '۳۰۰',
    );
    await chooseBuyer(tester, 'علی خریدار');
    await save(tester);

    final draft = sales.created.single;
    expect(draft.totalAmount.value, 10000);
    expect(draft.settlement!.paid.value, 3000);
    expect(draft.settlement!.counterpartyId, 'a');
  });

  testWidgets('adopting an income entry hides the settlement fields', (
    tester,
  ) async {
    sales.adoptable.add(
      FinancialEntry(
        id: 'inc-1',
        flockId: flockId,
        category: 'فروش مرغ',
        amount: const MoneyRial(5000000),
        direction: FinanceDirection.income,
        entryDate: DateTime.utc(2026, 11, 28),
        paymentMethod: PaymentMethod.cash,
      ),
    );
    await pumpScreen(tester);
    expect(find.byKey(const Key('deal-counterparty-row')), findsOneWidget);

    await tester.tap(find.text(AppStrings.saleAdoptAction));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('۵,۰۰۰,۰۰۰'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('deal-counterparty-row')), findsNothing);
    expect(find.text(AppStrings.saleAdoptedSettlementNote), findsOneWidget);
    await fill(tester, birds: '40');
    await save(tester);
    expect(sales.created.single.settlement, isNull);
  });

  testWidgets('the row shows the buyer (archived too) and the remaining as '
      'text', (tester) async {
    sales.sales.addAll([
      sale(
        's1',
        amount: 500000,
        counterpartyId: 'a',
        state: EntrySettlementState.tracked,
        settled: 200000,
      ),
      sale(
        's2',
        counterpartyId: 'g',
        state: EntrySettlementState.tracked,
        settled: 4000000,
      ),
    ]);
    await pumpScreen(tester);

    expect(find.text('علی خریدار'), findsOneWidget);
    expect(find.text('خریدار قدیمی'), findsOneWidget);
    expect(
      find.text(
        '${AppStrings.dealRemainingLabel}'
        '${formatMoney(const MoneyRial(300000), CurrencyUnit.rial)}',
      ),
      findsOneWidget,
    );
    expect(find.text(AppStrings.financeSettledLabel), findsOneWidget);
  });

  testWidgets('an unreviewed sale row says so and offers the status action', (
    tester,
  ) async {
    sales.sales.add(sale('s1'));
    await pumpScreen(tester);

    expect(find.text(AppStrings.financeUnreviewedLabel), findsOneWidget);
    expect(find.text(AppStrings.financeDecideStatusAction), findsOneWidget);

    await tester.tap(find.text(AppStrings.financeDecideStatusAction));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.legacySheetTitle), findsOneWidget);
  });

  testWidgets('editing a sale offers no payment fields', (tester) async {
    sales.sales.add(
      sale(
        's1',
        counterpartyId: 'a',
        state: EntrySettlementState.tracked,
      ),
    );
    await pumpScreen(tester);

    await tester.tap(find.byTooltip(AppStrings.saleEditTooltip));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('deal-counterparty-row')), findsOneWidget);
    expect(find.byKey(const Key('deal-due-row')), findsOneWidget);
    expect(find.byKey(const Key('deal-paid-field')), findsNothing);
    expect(find.text(AppStrings.dealModeCredit), findsNothing);

    await tester.tap(find.text(AppStrings.saleUpdateAction));
    await tester.pumpAndSettle();
    final update = sales.updated.single.$2;
    expect(update.settlement!.counterpartyId, 'a');
    expect(update.settlement!.paid.value, 0);
  });

  testWidgets('editing a sale whose entry is unreviewed hides buyer and due '
      'date and offers the status action', (tester) async {
    sales.sales.add(sale('s1'));
    await pumpScreen(tester);

    await tester.tap(find.byTooltip(AppStrings.saleEditTooltip));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('deal-counterparty-row')), findsNothing);
    expect(find.byKey(const Key('deal-due-row')), findsNothing);
    expect(find.byKey(const Key('sale-form-decide-status')), findsOneWidget);

    await tester.tap(find.text(AppStrings.saleUpdateAction));
    await tester.pumpAndSettle();
    expect(sales.updated.single.$2.settlement, isNull);
    expect(sales.updated.single.$2.dueDate, isNull);
  });

  testWidgets('deleting a sale another receipt settles shows the settlement '
      'message', (tester) async {
    sales.sales.add(sale('s1'));
    sales.error = StateError(AppStrings.errorEntryHasSettlements);
    await pumpScreen(tester);

    await tester.tap(find.byTooltip(AppStrings.saleDeleteTooltip));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.saleDeleteConfirmAction));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.errorEntryHasSettlements), findsOneWidget);
  });

  testWidgets('a tracked sale row fits at width 360 with scale 1.5', (
    tester,
  ) async {
    sales.sales.add(
      sale(
        's1',
        amount: 123456789,
        counterpartyId: 'a',
        state: EntrySettlementState.tracked,
        settled: 1000,
      ),
    );
    await pumpScreen(tester);
    tester.view.physicalSize = const Size(360, 3000);
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
