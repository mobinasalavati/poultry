import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app_strings.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/core/money/money_format.dart';
import 'package:poultryfarm/features/finance/application/counterparty_controller.dart';
import 'package:poultryfarm/features/finance/application/finance_controller.dart';
import 'package:poultryfarm/features/finance/application/settlement_controller.dart';
import 'package:poultryfarm/features/finance/data/finance_repository.dart';
import 'package:poultryfarm/features/finance/domain/finance_models.dart';
import 'package:poultryfarm/features/finance/domain/settlement_models.dart';
import 'package:poultryfarm/features/finance/presentation/finance_screen.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';
import 'package:shamsi_date/shamsi_date.dart';

import '../../../support/fakes.dart';

const ali = Counterparty(id: 'a', name: 'علی خریدار');

FinancialEntry entry({
  String id = 'e1',
  EntrySettlementState state = EntrySettlementState.unreviewed,
  int amount = 500,
  int settled = 0,
  DateTime? entryDate,
  DateTime? dueDate,
  String? counterpartyId,
  String? saleId,
  FinanceDirection direction = FinanceDirection.income,
}) => FinancialEntry(
  id: id,
  flockId: const FlockId('flock-1'),
  category: 'فروش مرغ',
  item: 'بار اول',
  amount: MoneyRial(amount),
  direction: direction,
  entryDate: entryDate ?? DateTime.utc(2026, 1, 2),
  paymentMethod: PaymentMethod.credit,
  dueDate: dueDate,
  counterpartyId: counterpartyId,
  settlementState: state,
  settled: MoneyRial(settled),
  saleId: saleId,
);

void main() {
  late _Repository repository;
  late FakeCounterpartyRepository people;
  late FakeSettlementRepository settlements;

  setUp(() {
    repository = _Repository();
    people = FakeCounterpartyRepository(people: [ali]);
    settlements = FakeSettlementRepository();
  });

  Future<void> pump(WidgetTester tester, {double scale = 1}) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: child!,
          ),
        ),
        home: FinanceScreen(
          controller: FinanceController(repository),
          counterparties: CounterpartyController(people),
          settlements: SettlementController(settlements),
          flockId: const FlockId('flock-1'),
          date: DateTime.utc(2026, 1, 2),
          currencyUnit: CurrencyUnit.toman,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> fillBasics(WidgetTester tester) async {
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'خوراک');
    await tester.enterText(fields.at(1), 'دان');
    await tester.enterText(fields.at(2), '۱۲۵۰');
  }

  Future<void> startEdit(WidgetTester tester) async {
    await tester.ensureVisible(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();
  }

  testWidgets('saving a credit expense passes the counterparty, due date and '
      'paid zero', (tester) async {
    await pump(tester);
    await fillBasics(tester);
    await tester.tap(find.text(AppStrings.dealModeCredit));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('deal-counterparty-row')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('علی خریدار'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('deal-due-row')));
    await tester.pumpAndSettle();
    final now = Jalali.fromDateTime(DateTime.now());
    await tester.tap(find.text(_persian(now.monthLength)));
    await tester.pumpAndSettle();

    await tester.tap(find.text(AppStrings.save));
    await tester.pumpAndSettle();

    final draft = repository.saved!;
    expect(draft.settlement!.counterpartyId, 'a');
    expect(draft.settlement!.paid.value, 0);
    final due = Jalali(now.year, now.month, now.monthLength).toDateTime();
    expect(draft.dueDate, DateTime.utc(due.year, due.month, due.day));
    expect(draft.amount.value, 12500);
  });

  testWidgets('a cash expense is saved paid in full with no counterparty', (
    tester,
  ) async {
    await pump(tester);
    await fillBasics(tester);

    await tester.tap(find.text(AppStrings.save));
    await tester.pumpAndSettle();

    final draft = repository.saved!;
    expect(draft.settlement!.paid.value, 12500);
    expect(draft.settlement!.counterpartyId, isNull);
    expect(draft.dueDate, isNull);
  });

  testWidgets('credit without a counterparty is refused with its message', (
    tester,
  ) async {
    await pump(tester);
    await fillBasics(tester);
    await tester.tap(find.text(AppStrings.dealModeCredit));
    await tester.pumpAndSettle();

    await tester.tap(find.text(AppStrings.save));
    await tester.pumpAndSettle();

    expect(repository.saved, isNull);
    expect(
      find.text(AppStrings.errorCounterpartyRequiredForBalance),
      findsOneWidget,
    );
  });

  testWidgets('an unreviewed row shows the unreviewed label and the status '
      'action', (tester) async {
    repository.seed(entry());
    await pump(tester);

    expect(find.text(AppStrings.financeUnreviewedLabel), findsOneWidget);
    expect(find.text(AppStrings.financeDecideStatusAction), findsOneWidget);
  });

  testWidgets('a tracked row shows its remaining as text, and a settled one '
      'says settled', (tester) async {
    repository
      ..seed(
        entry(
          id: 'open',
          state: EntrySettlementState.tracked,
          amount: 500000,
          settled: 200000,
          counterpartyId: 'a',
        ),
      )
      ..seed(
        entry(
          id: 'done',
          state: EntrySettlementState.tracked,
          amount: 300,
          settled: 300,
        ),
      );
    await pump(tester);

    expect(
      find.text(
        '${AppStrings.dealRemainingLabel}'
        '${formatMoney(const MoneyRial(300000), CurrencyUnit.toman)}',
      ),
      findsOneWidget,
    );
    expect(find.text(AppStrings.financeSettledLabel), findsOneWidget);
    expect(find.text(AppStrings.financeDecideStatusAction), findsNothing);
  });

  testWidgets('a sale-owned row has the status action but no edit or delete', (
    tester,
  ) async {
    repository.seed(entry(saleId: 'sale-1'));
    await pump(tester);

    expect(find.text(AppStrings.financeDecideStatusAction), findsOneWidget);
    expect(find.byIcon(Icons.edit_outlined), findsNothing);
    expect(find.byIcon(Icons.delete_outline), findsNothing);
  });

  testWidgets('editing a tracked entry prefills its due date and counterparty '
      'and offers no paid amount', (tester) async {
    repository.seed(
      entry(
        state: EntrySettlementState.tracked,
        counterpartyId: 'a',
        dueDate: DateTime.utc(2026, 1, 20),
      ),
    );
    await pump(tester);

    await startEdit(tester);

    expect(find.byKey(const Key('deal-counterparty-row')), findsOneWidget);
    expect(find.descendant(
      of: find.byKey(const Key('deal-counterparty-row')),
      matching: find.text('علی خریدار'),
    ), findsOneWidget);
    expect(find.byKey(const Key('deal-due-row')), findsOneWidget);
    expect(find.text(AppStrings.dealModeCredit), findsNothing);
    expect(find.byKey(const Key('deal-paid-field')), findsNothing);
  });

  testWidgets('editing a tracked entry shows the direction selector disabled '
      'with its hint', (tester) async {
    repository.seed(
      entry(state: EntrySettlementState.tracked, counterpartyId: 'a'),
    );
    await pump(tester);
    expect(find.text(AppStrings.financeDirectionLockedHint), findsNothing);

    await startEdit(tester);

    expect(find.text(AppStrings.financeDirectionLockedHint), findsOneWidget);
    final selector = tester.widget<SegmentedButton<FinanceDirection>>(
      find.byType(SegmentedButton<FinanceDirection>),
    );
    expect(selector.onSelectionChanged, isNull);
  });

  testWidgets('editing an unreviewed entry keeps its direction selector and '
      'offers no deal fields', (tester) async {
    repository.seed(entry());
    await pump(tester);

    await startEdit(tester);

    final selector = tester.widget<SegmentedButton<FinanceDirection>>(
      find.byType(SegmentedButton<FinanceDirection>),
    );
    expect(selector.onSelectionChanged, isNotNull);
    expect(find.byKey(const Key('deal-counterparty-row')), findsNothing);
    expect(find.text(AppStrings.dealModeCredit), findsNothing);
  });

  testWidgets('saving an unchanged edit of an entry stored as local midnight '
      'of the 12th keeps the 12th', (tester) async {
    repository.seed(
      entry(
        state: EntrySettlementState.tracked,
        counterpartyId: 'a',
        // Saved before calendar days existed: the 12th picked at local midnight.
        entryDate: DateTime(2026, 1, 12).toUtc(),
      ),
    );
    await pump(tester);
    await startEdit(tester);

    await tester.tap(find.text(AppStrings.financeUpdateAction));
    await tester.pumpAndSettle();

    expect(repository.updated!.entryDate, DateTime.utc(2026, 1, 12));
    expect(repository.updated!.settlement!.counterpartyId, 'a');
  });

  testWidgets('a tracked row with its status line fits at width 360, scale '
      '1.5', (tester) async {
    repository.seed(
      entry(
        state: EntrySettlementState.tracked,
        amount: 123456789,
        settled: 1000,
        counterpartyId: 'a',
      ),
    );
    repository.seed(entry(id: 'old'));
    await pump(tester, scale: 1.5);
    tester.view.physicalSize = const Size(360, 3000);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}

String _persian(int number) => number
    .toString()
    .split('')
    .map((digit) => '۰۱۲۳۴۵۶۷۸۹'[int.parse(digit)])
    .join();

final class _Repository implements FinanceRepository {
  final _entries = <FinancialEntry>[];
  final _changes = StreamController<void>.broadcast();
  FinancialEntryDraft? saved;
  FinancialEntryDraft? updated;

  void seed(FinancialEntry entry) => _entries.add(entry);

  @override
  Future<void> save(FinancialEntryDraft draft) async => saved = draft;

  @override
  Future<void> update(String id, FinancialEntryDraft draft) async =>
      updated = draft;

  @override
  Future<void> saveAll(List<FinancialEntryDraft> drafts) async {}

  @override
  Stream<FinanceSummary> watchSummary(
    FlockId flockId, {
    DateTime? start,
    DateTime? end,
  }) => const Stream.empty();

  @override
  Stream<List<FinancialEntry>> watchEntries(FlockId flockId) async* {
    yield List.of(_entries);
    await for (final _ in _changes.stream) {
      yield List.of(_entries);
    }
  }

  @override
  Future<void> delete(String id) async {}
}
