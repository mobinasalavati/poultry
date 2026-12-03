import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app_strings.dart';
import 'package:poultryfarm/features/finance/application/counterparty_controller.dart';
import 'package:poultryfarm/features/finance/domain/settlement_models.dart';
import 'package:poultryfarm/features/finance/presentation/counterparty_picker.dart';

import '../../../support/fakes.dart';

void main() {
  const ali = Counterparty(id: 'a', name: 'علی خریدار');
  const gone = Counterparty(id: 'g', name: 'بایگانی‌شده', archived: true);

  Future<void> pumpPicker(
    WidgetTester tester,
    FakeCounterpartyRepository repository,
    List<Counterparty?> results, {
    String? selectedId,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  key: const Key('open-picker'),
                  onPressed: () async => results.add(
                    await showCounterpartyPicker(
                      context,
                      controller: CounterpartyController(repository),
                      selectedId: selectedId,
                    ),
                  ),
                  child: const Text('باز کن'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('open-picker')));
    await tester.pumpAndSettle();
  }

  testWidgets('the picker lists only active people and picking one returns '
      'it', (tester) async {
    final repository = FakeCounterpartyRepository(people: [ali, gone]);
    final results = <Counterparty?>[];
    await pumpPicker(tester, repository, results, selectedId: 'a');

    expect(find.text('علی خریدار'), findsOneWidget);
    expect(find.text('بایگانی‌شده'), findsNothing);
    expect(find.byIcon(Icons.check), findsOneWidget);

    await tester.tap(find.text('علی خریدار'));
    await tester.pumpAndSettle();

    expect(results, [ali]);
  });

  testWidgets('creating one from the picker returns the new person', (
    tester,
  ) async {
    final repository = FakeCounterpartyRepository(people: [ali]);
    final results = <Counterparty?>[];
    await pumpPicker(tester, repository, results);

    await tester.tap(find.byKey(const Key('picker-new')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('counterparty-name-field')),
      'کامران',
    );
    await tester.tap(find.byKey(const Key('counterparty-save')));
    await tester.pumpAndSettle();

    expect(repository.created.single.name, 'کامران');
    expect(results.single?.name, 'کامران');
    expect(find.text(AppStrings.counterpartyAddAction), findsNothing);
  });

  testWidgets('dismissing the picker returns null', (tester) async {
    final repository = FakeCounterpartyRepository(people: [ali]);
    final results = <Counterparty?>[];
    await pumpPicker(tester, repository, results);

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    expect(results, [null]);
  });
}
