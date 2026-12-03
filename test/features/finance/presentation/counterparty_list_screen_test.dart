import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app_strings.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/features/finance/application/counterparty_controller.dart';
import 'package:poultryfarm/features/finance/domain/settlement_models.dart';
import 'package:poultryfarm/features/finance/presentation/counterparty_list_screen.dart';

import '../../../support/fakes.dart';

CounterpartyBalance _balance(
  Counterparty person, {
  int receivable = 0,
  int payable = 0,
}) => CounterpartyBalance(
  counterparty: person,
  receivable: MoneyRial(receivable),
  payable: MoneyRial(payable),
);

void main() {
  const ali = Counterparty(id: 'a', name: 'علی خریدار');
  const reza = Counterparty(id: 'r', name: 'رضا دان‌فروش');
  const oldFriend = Counterparty(id: 'o', name: 'قدیمی', archived: true);

  Future<List<Counterparty>> pumpList(
    WidgetTester tester,
    FakeCounterpartyRepository repository,
  ) async {
    final opened = <Counterparty>[];
    // A fresh tree, so a second call in one test builds a new screen state.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: CounterpartyListScreen(
            controller: CounterpartyController(repository),
            currencyUnit: CurrencyUnit.toman,
            onOpen: (person) async => opened.add(person),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return opened;
  }

  testWidgets('the list shows each name with a labelled receivable or '
      'payable', (tester) async {
    final repository = FakeCounterpartyRepository(
      people: [ali, reza],
      balances: [
        _balance(ali, receivable: 50000),
        _balance(reza, payable: 120000),
      ],
    );
    await pumpList(tester, repository);

    expect(find.text('علی خریدار'), findsOneWidget);
    expect(find.text('رضا دان‌فروش'), findsOneWidget);
    expect(find.text(AppStrings.counterpartyReceivableLabel), findsOneWidget);
    expect(find.text(AppStrings.counterpartyPayableLabel), findsOneWidget);
    expect(find.text('۵,۰۰۰ تومان'), findsOneWidget);
    expect(find.text('۱۲,۰۰۰ تومان'), findsOneWidget);
    expect(find.textContaining('-'), findsNothing);
  });

  testWidgets('a person with zero balance shows no balance line', (
    tester,
  ) async {
    final repository = FakeCounterpartyRepository(
      people: [ali],
      balances: [_balance(ali)],
    );
    await pumpList(tester, repository);

    expect(find.text('علی خریدار'), findsOneWidget);
    expect(find.text(AppStrings.counterpartyReceivableLabel), findsNothing);
    expect(find.text(AppStrings.counterpartyPayableLabel), findsNothing);
  });

  testWidgets('the unreviewed line appears only when the count is above '
      'zero', (tester) async {
    final none = FakeCounterpartyRepository(
      people: [ali],
      balances: [_balance(ali)],
    );
    await pumpList(tester, none);
    expect(
      find.textContaining(AppStrings.counterpartyUnreviewedNoteSuffix),
      findsNothing,
    );

    final some = FakeCounterpartyRepository(
      people: [ali],
      balances: [_balance(ali)],
      unreviewed: 3,
    );
    await pumpList(tester, some);
    expect(
      find.text('۳${AppStrings.counterpartyUnreviewedNoteSuffix}'),
      findsOneWidget,
    );
  });

  testWidgets('adding a counterparty through the sheet calls create and '
      'shows it', (tester) async {
    final repository = FakeCounterpartyRepository();
    await pumpList(tester, repository);
    expect(find.text(AppStrings.counterpartyEmpty), findsOneWidget);

    await tester.tap(find.byKey(const Key('counterparty-add')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('counterparty-name-field')),
      '  کامران  ',
    );
    await tester.enterText(
      find.byKey(const Key('counterparty-phone-field')),
      '0912',
    );
    await tester.tap(find.byKey(const Key('counterparty-save')));
    await tester.pumpAndSettle();

    expect(repository.created.single.name, 'کامران');
    expect(repository.created.single.phone, '0912');
    expect(find.byKey(const Key('counterparty-name-field')), findsNothing);
    expect(find.text('کامران'), findsOneWidget);
  });

  testWidgets('a blank name keeps the sheet open with the message', (
    tester,
  ) async {
    final repository = FakeCounterpartyRepository();
    await pumpList(tester, repository);

    await tester.tap(find.byKey(const Key('counterparty-add')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('counterparty-name-field')),
      '   ',
    );
    await tester.tap(find.byKey(const Key('counterparty-save')));
    await tester.pumpAndSettle();

    expect(repository.created, isEmpty);
    expect(find.byKey(const Key('counterparty-name-field')), findsOneWidget);
    expect(find.text(AppStrings.errorCounterpartyNameRequired), findsOneWidget);
  });

  testWidgets('archived people are hidden until the toggle', (tester) async {
    final repository = FakeCounterpartyRepository(
      people: [ali, oldFriend],
      balances: [_balance(ali)],
    );
    await pumpList(tester, repository);
    expect(find.text('قدیمی'), findsNothing);

    await tester.tap(find.byKey(const Key('counterparty-show-archived')));
    await tester.pumpAndSettle();
    expect(find.text('قدیمی'), findsOneWidget);
    expect(find.text('علی خریدار'), findsOneWidget);
  });

  testWidgets('an archived person who still has a balance is listed without '
      'the toggle', (tester) async {
    final repository = FakeCounterpartyRepository(
      people: [oldFriend],
      balances: [_balance(oldFriend, receivable: 10000)],
    );
    await pumpList(tester, repository);

    expect(find.text('قدیمی'), findsOneWidget);
    expect(find.text(AppStrings.counterpartyReceivableLabel), findsOneWidget);
  });

  testWidgets('tapping a row opens that person', (tester) async {
    final repository = FakeCounterpartyRepository(
      people: [ali],
      balances: [_balance(ali, receivable: 10000)],
    );
    final opened = await pumpList(tester, repository);

    await tester.tap(find.text('علی خریدار'));
    await tester.pumpAndSettle();

    expect(opened, [ali]);
  });
}
