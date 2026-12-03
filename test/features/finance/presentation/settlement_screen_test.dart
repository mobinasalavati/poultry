import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app_strings.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/core/money/money_format.dart';
import 'package:poultryfarm/features/finance/application/settlement_controller.dart';
import 'package:poultryfarm/features/finance/domain/finance_models.dart';
import 'package:poultryfarm/features/finance/domain/settlement_models.dart';
import 'package:poultryfarm/features/finance/presentation/settlement_screen.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';

import '../../../support/fakes.dart';

const ali = Counterparty(id: 'a', name: 'علی خریدار');

OpenDeal deal(
  String id, {
  required int amount,
  int settled = 0,
  DateTime? due,
  DateTime? date,
}) => OpenDeal(
  entry: FinancialEntry(
    id: id,
    flockId: FlockId('f-$id'),
    category: 'فروش',
    amount: MoneyRial(amount),
    direction: FinanceDirection.income,
    entryDate: date ?? DateTime.utc(2026, 1, 5),
    paymentMethod: PaymentMethod.credit,
    dueDate: due,
    counterpartyId: 'a',
    settlementState: EntrySettlementState.tracked,
    settled: MoneyRial(settled),
  ),
  farmName: 'مزرعه الف',
  flockName: 'گله ۱',
  remaining: MoneyRial(amount - settled),
);

void main() {
  late FakeSettlementRepository repository;

  setUp(() {
    repository = FakeSettlementRepository();
  });

  Future<bool?> openScreen(
    WidgetTester tester, {
    Settlement? editing,
    CurrencyUnit unit = CurrencyUnit.toman,
  }) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    bool? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                key: const Key('open'),
                onPressed: () async {
                  result = await Navigator.of(context).push<bool>(
                    MaterialPageRoute(
                      builder: (_) => SettlementScreen(
                        controller: SettlementController(repository),
                        counterparty: ali,
                        direction: SettlementDirection.receipt,
                        currencyUnit: unit,
                        editing: editing,
                      ),
                    ),
                  );
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('open')));
    await tester.pumpAndSettle();
    return result;
  }

  String shareText(WidgetTester tester, String entryId) => tester
      .widget<TextField>(
        find.descendant(
          of: find.byKey(Key('settlement-share-$entryId')),
          matching: find.byType(TextField),
        ),
      )
      .controller!
      .text;

  Future<void> typeAmount(WidgetTester tester, String text) async {
    await tester.enterText(
      find.byKey(const Key('settlement-amount-field')),
      text,
    );
    await tester.pump();
  }

  Future<void> save(WidgetTester tester) async {
    await tester.tap(find.text(AppStrings.save));
    await tester.pumpAndSettle();
  }

  testWidgets('saving a receipt posts the suggested shares in due-date '
      'order', (tester) async {
    repository.openDeals = [
      deal('late', amount: 300, due: DateTime.utc(2026, 1, 20)),
      deal('early', amount: 400, due: DateTime.utc(2026, 1, 10)),
    ];
    await openScreen(tester);

    await typeAmount(tester, '۵۰');
    await save(tester);

    final draft = repository.created.single;
    expect(draft.amount.value, 500);
    expect(draft.counterpartyId, 'a');
    expect(draft.direction, SettlementDirection.receipt);
    expect(
      [for (final s in draft.allocations) (s.entryId, s.amount.value)],
      [('early', 400), ('late', 100)],
    );
  });

  testWidgets('typing toman digits in Persian converts to rial once', (
    tester,
  ) async {
    repository.openDeals = [deal('big', amount: 700000000)];
    await openScreen(tester);

    await typeAmount(tester, '۷۰,۰۰۰,۰۰۰');
    await save(tester);

    expect(repository.created.single.amount.value, 700000000);
    expect(
      repository.created.single.allocations.single.amount.value,
      700000000,
    );
  });

  testWidgets('a 15-rial remaining can be settled in toman mode with the '
      'exact share', (tester) async {
    repository.openDeals = [deal('tiny', amount: 15)];
    await openScreen(tester);

    await tester.tap(find.byKey(const Key('settlement-whole-remaining')));
    await tester.pump();
    await save(tester);

    final draft = repository.created.single;
    expect(draft.amount.value, 15);
    expect(draft.allocations.single.amount.value, 15);
  });

  testWidgets('the whole-remaining action sets the amount to the exact total '
      'remaining', (tester) async {
    repository.openDeals = [
      deal('a', amount: 100),
      deal('b', amount: 300, settled: 50),
    ];
    await openScreen(tester);

    await tester.tap(find.byKey(const Key('settlement-whole-remaining')));
    await tester.pump();
    await save(tester);

    final draft = repository.created.single;
    expect(draft.amount.value, 350);
    expect(draft.allocations.fold<int>(0, (s, a) => s + a.amount.value), 350);
  });

  testWidgets('an amount above the total remaining shows the allowed maximum '
      'and blocks saving', (tester) async {
    repository.openDeals = [deal('a', amount: 350)];
    await openScreen(tester);

    await typeAmount(tester, '۱۰۰');

    expect(
      find.text(
        '${AppStrings.settlementMaxAllowedPrefix}'
        '${formatMoney(const MoneyRial(350), CurrencyUnit.toman)}',
      ),
      findsOneWidget,
    );
    await save(tester);
    expect(repository.created, isEmpty);
    expect(find.text(AppStrings.errorSettlementSharesMismatch), findsOneWidget);
  });

  testWidgets('editing a share so the sum differs from the amount blocks '
      'saving with the difference', (tester) async {
    repository.openDeals = [
      deal('a', amount: 100, due: DateTime.utc(2026, 1, 10)),
      deal('b', amount: 250, due: DateTime.utc(2026, 1, 12)),
    ];
    await openScreen(tester);
    await tester.tap(find.byKey(const Key('settlement-whole-remaining')));
    await tester.pump();

    await tester.enterText(find.byKey(const Key('settlement-share-a')), '۵');
    await tester.pump();

    expect(
      find.text(
        '${AppStrings.settlementSharesDifferencePrefix}'
        '${formatMoney(const MoneyRial(50), CurrencyUnit.toman)}',
      ),
      findsOneWidget,
    );
    await save(tester);
    expect(repository.created, isEmpty);
    expect(find.text(AppStrings.errorSettlementSharesMismatch), findsOneWidget);
  });

  testWidgets('a date that was never changed is passed as a calendar day', (
    tester,
  ) async {
    repository.openDeals = [deal('a', amount: 100)];
    await openScreen(tester);

    await typeAmount(tester, '۱۰');
    await save(tester);

    final now = DateTime.now();
    expect(
      repository.created.single.date,
      DateTime.utc(now.year, now.month, now.day),
    );
  });

  testWidgets("editing opens with the document's own shares available and "
      'delete asks for confirmation', (tester) async {
    repository.openDeals = [
      deal('a', amount: 300, settled: 150),
      deal('b', amount: 250),
    ];
    final editing = Settlement(
      id: 'st-1',
      direction: SettlementDirection.receipt,
      counterpartyId: 'a',
      date: DateTime.utc(2026, 1, 11),
      amount: const MoneyRial(300),
      method: SettlementMethod.cash,
      allocations: const [
        SettlementAllocation(entryId: 'a', amount: MoneyRial(100)),
        SettlementAllocation(entryId: 'b', amount: MoneyRial(200)),
      ],
    );
    await openScreen(tester, editing: editing);

    expect(shareText(tester, 'a'), '۱۰');
    expect(shareText(tester, 'b'), '۲۰');

    await tester.tap(find.byKey(const Key('settlement-delete')));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.settlementDeleteConfirmTitle), findsOneWidget);
    expect(repository.deleted, isEmpty);

    await tester.tap(find.byKey(const Key('settlement-delete-confirm')));
    await tester.pumpAndSettle();
    expect(repository.deleted, ['st-1']);
  });

  testWidgets('saving an edit calls update with the document id', (
    tester,
  ) async {
    repository.openDeals = [deal('a', amount: 300, settled: 100)];
    final editing = Settlement(
      id: 'st-1',
      direction: SettlementDirection.receipt,
      counterpartyId: 'a',
      date: DateTime.utc(2026, 1, 11),
      amount: const MoneyRial(100),
      method: SettlementMethod.cash,
      allocations: const [
        SettlementAllocation(entryId: 'a', amount: MoneyRial(100)),
      ],
    );
    await openScreen(tester, editing: editing);

    await save(tester);

    expect(repository.updated.single.$1, 'st-1');
    expect(repository.updated.single.$2.amount.value, 100);
  });

  testWidgets('the check hint appears only while the check method is '
      'selected', (tester) async {
    repository.openDeals = [deal('a', amount: 100)];
    await openScreen(tester);
    expect(find.text(AppStrings.settlementMethodHintCheck), findsNothing);

    await tester.tap(find.text(AppStrings.settlementMethodCheck));
    await tester.pump();

    expect(find.text(AppStrings.settlementMethodHintCheck), findsOneWidget);
  });
}
