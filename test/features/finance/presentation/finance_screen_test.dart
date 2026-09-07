import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app_strings.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/features/finance/application/finance_controller.dart';
import 'package:poultryfarm/features/finance/data/finance_repository.dart';
import 'package:poultryfarm/features/finance/domain/finance_models.dart';
import 'package:poultryfarm/features/finance/presentation/finance_screen.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';

void main() {
  testWidgets('saves a Persian finance entry', (tester) async {
    final repository = _FakeFinanceRepository();
    await tester.pumpWidget(_app(repository, CurrencyUnit.toman));

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'دان');
    await tester.enterText(fields.at(1), 'خوراک');
    await tester.enterText(fields.at(2), '۱۲۵۰');
    await tester.tap(find.text(AppStrings.save));
    await tester.pump();

    expect(repository.saved?.item, 'دان');
    expect(repository.saved?.category, 'خوراک');
    expect(repository.saved?.amount.value, 12500);
  });

  testWidgets('converts the amount to rial using CurrencyUnit.toman', (tester) async {
    final repository = _FakeFinanceRepository();
    await tester.pumpWidget(_app(repository, CurrencyUnit.toman));

    // The unit now renders as the NumberField's suffix, not inline in the
    // label — 'مبلغ (ریال)' as one combined string no longer exists.
    expect(find.text(AppStrings.financeAmountLabel), findsOneWidget);

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'دان');
    await tester.enterText(fields.at(1), 'خوراک');
    await tester.enterText(fields.at(2), '۵۰۰');
    await tester.tap(find.text(AppStrings.save));
    await tester.pump();

    expect(repository.saved?.amount.value, 5000);
  });

  testWidgets('converts the same input to a different rial value using CurrencyUnit.rial', (tester) async {
    final repository = _FakeFinanceRepository();
    await tester.pumpWidget(_app(repository, CurrencyUnit.rial));

    expect(find.text(AppStrings.financeAmountLabel), findsOneWidget);

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'دان');
    await tester.enterText(fields.at(1), 'خوراک');
    await tester.enterText(fields.at(2), '۵۰۰');
    await tester.tap(find.text(AppStrings.save));
    await tester.pump();

    expect(repository.saved?.amount.value, 500);
  });

  testWidgets('selecting درآمد saves a draft with FinanceDirection.income', (tester) async {
    final repository = _FakeFinanceRepository();
    await tester.pumpWidget(_app(repository, CurrencyUnit.toman));

    await tester.tap(find.text(AppStrings.financeIncomeLabel));
    await tester.pump();

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'فروش مرغ');
    await tester.enterText(fields.at(1), 'فروش');
    await tester.enterText(fields.at(2), '۸۵۰۰۰۰۰');
    await tester.tap(find.text(AppStrings.save));
    await tester.pump();

    expect(repository.saved?.direction, FinanceDirection.income);
  });

  testWidgets('a saved entry appears in the recent entries list', (tester) async {
    final repository = _FakeFinanceRepository();
    await tester.pumpWidget(_app(repository, CurrencyUnit.toman));

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'دان استارتر');
    await tester.enterText(fields.at(1), 'خوراک آغازین');
    await tester.enterText(fields.at(2), '۱۲۵۰');
    await tester.tap(find.text(AppStrings.save));
    await tester.pump();
    await tester.pump();

    expect(find.text('خوراک آغازین'), findsOneWidget);
  });

  testWidgets('dismissing the delete confirmation deletes nothing', (tester) async {
    final repository = _FakeFinanceRepository();
    await tester.pumpWidget(_app(repository, CurrencyUnit.toman));

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'دان استارتر');
    await tester.enterText(fields.at(1), 'خوراک آغازین');
    await tester.enterText(fields.at(2), '۱۲۵۰');
    await tester.tap(find.text(AppStrings.save));
    await tester.pump();
    await tester.pump();

    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pump();
    expect(find.text(AppStrings.financeDeleteConfirmTitle), findsOneWidget);

    await tester.tap(find.text(AppStrings.financeDeleteCancelAction));
    await tester.pump();

    expect(repository.deletedId, isNull);
    expect(find.text('خوراک آغازین'), findsOneWidget);
  });

  testWidgets('confirming the delete dialog removes the entry', (tester) async {
    final repository = _FakeFinanceRepository();
    await tester.pumpWidget(_app(repository, CurrencyUnit.toman));

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'دان استارتر');
    await tester.enterText(fields.at(1), 'خوراک آغازین');
    await tester.enterText(fields.at(2), '۱۲۵۰');
    await tester.tap(find.text(AppStrings.save));
    await tester.pump();
    await tester.pump();

    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pump();
    await tester.tap(find.text(AppStrings.financeDeleteConfirmAction));
    await tester.pump();
    await tester.pump();

    expect(repository.deletedId, isNotNull);
    expect(find.text('خوراک آغازین'), findsNothing);
  });

  testWidgets('double-tapping save produces exactly one entry', (tester) async {
    final completer = Completer<void>();
    final repository = _FakeFinanceRepository(saveFuture: () => completer.future);
    await tester.pumpWidget(_app(repository, CurrencyUnit.toman));

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'دان');
    await tester.enterText(fields.at(1), 'خوراک');
    await tester.enterText(fields.at(2), '۱۲۵۰');

    final saveButton = find.text(AppStrings.save);
    await tester.tap(saveButton);
    await tester.pump();

    // Busy: a second tap must not trigger a second save.
    expect(repository.saveCalls, 1);
    await tester.tap(saveButton, warnIfMissed: false);
    await tester.pump();
    expect(repository.saveCalls, 1);

    completer.complete();
    await tester.pumpAndSettle();

    expect(repository.saveCalls, 1);
    expect(repository.entries.length, 1);
  });
}

Widget _app(FinanceRepository repository, CurrencyUnit unit) {
  return MaterialApp(
    home: Directionality(
      textDirection: TextDirection.rtl,
      child: FinanceScreen(
        controller: FinanceController(repository),
        flockId: const FlockId('flock-1'),
        date: DateTime.utc(2026, 1, 2),
        currencyUnit: unit,
      ),
    ),
  );
}

final class _FakeFinanceRepository implements FinanceRepository {
  _FakeFinanceRepository({this.saveFuture});

  /// Optional hook run (and awaited) inside [save], after recording the
  /// call but before the entry lands in [entries] — used to hold a save
  /// "in flight" for the busy-guard/double-tap test.
  final Future<void> Function()? saveFuture;

  final List<FinancialEntry> _entries = [];
  late final StreamController<List<FinancialEntry>> _entriesController =
      StreamController<List<FinancialEntry>>.broadcast(onListen: _emit);

  FinancialEntryDraft? saved;
  String? deletedId;
  int saveCalls = 0;
  int _nextId = 0;

  List<FinancialEntry> get entries => List.unmodifiable(_entries);

  @override
  Future<void> save(FinancialEntryDraft draft) async {
    saved = draft;
    saveCalls++;
    if (saveFuture != null) {
      await saveFuture!();
    }
    _entries.insert(
      0,
      FinancialEntry(
        id: 'entry-${_nextId++}',
        flockId: draft.flockId,
        category: draft.category,
        amount: draft.amount,
        direction: draft.direction,
        entryDate: draft.entryDate,
        paymentMethod: draft.paymentMethod,
        item: draft.item,
        note: draft.note,
      ),
    );
    _emit();
  }

  @override
  Stream<FinanceSummary> watchSummary(FlockId flockId, {DateTime? start, DateTime? end}) => Stream.value(
        const FinanceSummary(
          totalExpenses: MoneyRial(0),
          totalIncome: MoneyRial(0),
        ),
      );

  @override
  Stream<List<FinancialEntry>> watchEntries(FlockId flockId) => _entriesController.stream;

  @override
  Future<void> delete(String id) async {
    deletedId = id;
    _entries.removeWhere((entry) => entry.id == id);
    _emit();
  }

  void _emit() => _entriesController.add(List.unmodifiable(_entries));
}
