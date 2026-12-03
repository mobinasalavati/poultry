import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app_strings.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/features/finance/application/counterparty_controller.dart';
import 'package:poultryfarm/features/finance/application/settlement_controller.dart';
import 'package:poultryfarm/features/finance/domain/finance_models.dart';
import 'package:poultryfarm/features/finance/domain/settlement_models.dart';
import 'package:poultryfarm/features/finance/presentation/counterparty_detail_screen.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';

import '../../../support/fakes.dart';

const ali = Counterparty(id: 'a', name: 'علی خریدار', phone: '0912');

OpenDeal deal(String id, {required int amount, DateTime? due}) => OpenDeal(
  entry: FinancialEntry(
    id: id,
    flockId: FlockId('f-$id'),
    category: 'فروش $id',
    amount: MoneyRial(amount),
    direction: FinanceDirection.income,
    entryDate: DateTime.utc(2026, 1, 5),
    paymentMethod: PaymentMethod.credit,
    dueDate: due,
    counterpartyId: 'a',
    settlementState: EntrySettlementState.tracked,
  ),
  farmName: 'مزرعه الف',
  flockName: 'گله ۱',
  remaining: MoneyRial(amount),
);

CounterpartyBalance balance({int receivable = 0, int payable = 0}) =>
    CounterpartyBalance(
      counterparty: ali,
      receivable: MoneyRial(receivable),
      payable: MoneyRial(payable),
    );

void main() {
  late FakeCounterpartyRepository people;
  late FakeSettlementRepository settlements;

  Future<void> pumpDetail(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: CounterpartyDetailScreen(
            counterparty: ali,
            counterparties: CounterpartyController(people),
            settlements: SettlementController(settlements),
            currencyUnit: CurrencyUnit.toman,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  setUp(() {
    people = FakeCounterpartyRepository(
      people: [ali],
      balances: [balance(receivable: 500000)],
    );
    settlements = FakeSettlementRepository();
  });

  testWidgets('shows receivable and payable with labels and hides the '
      'action that has no balance', (tester) async {
    settlements.openDeals = [deal('1', amount: 500000)];
    await pumpDetail(tester);

    expect(find.text(AppStrings.counterpartyReceivableLabel), findsOneWidget);
    expect(find.text(AppStrings.counterpartyPayableLabel), findsOneWidget);
    expect(find.text('علی خریدار'), findsWidgets);
    expect(find.text(AppStrings.settlementReceiptTitle), findsOneWidget);
    expect(find.text(AppStrings.settlementPaymentTitle), findsNothing);
  });

  testWidgets('an overdue deal carries the text badge and a deal due today '
      'does not', (tester) async {
    final now = DateTime.now();
    final today = DateTime.utc(now.year, now.month, now.day);
    settlements.openDeals = [
      deal('late', amount: 100, due: today.subtract(const Duration(days: 1))),
      deal('today', amount: 100, due: today),
    ];
    await pumpDetail(tester);

    expect(find.text(AppStrings.dealOverdueBadge), findsOneWidget);
    expect(find.textContaining('فروش late'), findsOneWidget);
    expect(find.textContaining('فروش today'), findsOneWidget);
  });

  testWidgets('settlement documents are listed with direction and method', (
    tester,
  ) async {
    settlements.settlements.add(
      Settlement(
        id: 's1',
        direction: SettlementDirection.receipt,
        counterpartyId: 'a',
        date: DateTime.utc(2026, 1, 11),
        amount: const MoneyRial(200000),
        method: SettlementMethod.transfer,
        allocations: const [],
      ),
    );
    await pumpDetail(tester);

    expect(
      find.text(
        '${AppStrings.settlementDirectionReceipt} · '
        '${AppStrings.settlementMethodTransfer}',
      ),
      findsOneWidget,
    );
    expect(find.text('۲۰,۰۰۰ تومان'), findsOneWidget);
  });

  testWidgets('the open deals refresh after a saved receipt', (tester) async {
    settlements.openDeals = [deal('1', amount: 100)];
    settlements.onCreate = (_) => settlements.openDeals = [];
    await pumpDetail(tester);
    expect(find.textContaining('فروش 1'), findsOneWidget);

    await tester.tap(find.text(AppStrings.settlementReceiptTitle));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settlement-whole-remaining')));
    await tester.pump();
    await tester.tap(find.text(AppStrings.save));
    await tester.pumpAndSettle();

    expect(settlements.created, hasLength(1));
    expect(find.textContaining('فروش 1'), findsNothing);
    expect(find.text(AppStrings.counterpartyNoOpenDeals), findsOneWidget);
  });
}
