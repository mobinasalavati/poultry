import 'dart:async';

import '../../../support/fakes.dart';
import '../../../support/ui_preview.dart';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:poultryfarm/app/design/tokens.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app_strings.dart';
import 'package:poultryfarm/core/messages.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/features/finance/application/counterparty_controller.dart';
import 'package:poultryfarm/features/finance/application/finance_controller.dart';
import 'package:poultryfarm/features/finance/application/settlement_controller.dart';
import 'package:poultryfarm/features/finance/data/finance_repository.dart';
import 'package:poultryfarm/features/finance/domain/finance_models.dart';
import 'package:poultryfarm/features/finance/presentation/finance_screen.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';

void main() {
  testWidgets('shows its context label and hands it to the import screen', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: FinanceScreen(
          controller: FinanceController(_FakeFinanceRepository()),
          counterparties: CounterpartyController(FakeCounterpartyRepository()),
          settlements: SettlementController(FakeSettlementRepository()),
          flockId: const FlockId('flock-1'),
          date: DateTime.utc(2026, 1, 2),
          currencyUnit: CurrencyUnit.toman,
          contextLabel: 'مرغداری شمال · دوره ۱',
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('مرغداری شمال · دوره ۱'), findsOneWidget);

    await tester.tap(find.byTooltip(AppStrings.financeImportAction));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.financeImportScreenTitle), findsOneWidget);
    expect(find.text('مرغداری شمال · دوره ۱'), findsOneWidget);
  });

  for (final direction in FinanceDirection.values) {
    testWidgets(
      'transaction amount has no sign and announces direction ${direction.name}',
      (tester) async {
        final semantics = tester.ensureSemantics();
        try {
          final repository = _FakeFinanceRepository()
            ..seed(
              FinancialEntry(
                id: 'plain',
                flockId: const FlockId('preview'),
                category: 'دسته',
                amount: const MoneyRial(10000),
                direction: direction,
                entryDate: DateTime(2026, 12, 2),
                paymentMethod: PaymentMethod.cash,
              ),
            );
          await tester.pumpWidget(_app(repository, CurrencyUnit.toman));
          await tester.pumpAndSettle();
          final text = tester.widget<Text>(find.text('۱,۰۰۰ تومان'));
          expect(
            text.style!.color,
            direction == FinanceDirection.income
                ? AppColors.pine
                : AppColors.rust,
          );
          expect(find.text('-۱,۰۰۰ تومان'), findsNothing);
          expect(find.text('+۱,۰۰۰ تومان'), findsNothing);
          await tester.ensureVisible(find.text('۱,۰۰۰ تومان'));
          await tester.pumpAndSettle();
          final label = direction == FinanceDirection.income
              ? 'درآمد: ۱,۰۰۰ تومان'
              : 'هزینه: ۱,۰۰۰ تومان';
          expect(find.bySemanticsLabel(label), findsOneWidget);
        } finally {
          semantics.dispose();
        }
      },
    );
  }

  testWidgets(
    'recent entry keeps the whole amount and currency together on a narrow phone',
    (tester) async {
      final repository = _FakeFinanceRepository()
        ..seed(
          FinancialEntry(
            id: 'large',
            flockId: const FlockId('preview'),
            category: 'خوراک آغازین',
            item: 'خرید دان',
            amount: const MoneyRial(1234567800),
            direction: FinanceDirection.expense,
            entryDate: DateTime(2026, 12, 2),
            paymentMethod: PaymentMethod.cash,
          ),
        );
      await pumpUiPreview(
        tester,
        FinanceScreen(
          controller: FinanceController(repository),
          counterparties: CounterpartyController(FakeCounterpartyRepository()),
          settlements: SettlementController(FakeSettlementRepository()),
          flockId: const FlockId('preview'),
          date: DateTime(2026, 12, 2),
          currencyUnit: CurrencyUnit.toman,
        ),
        'recent-entry-form',
        width: 360,
        textScale: 1.5,
      );
      const text = '۱۲۳,۴۵۶,۷۸۰ تومان';
      final amount = find.text(text);
      await tester.ensureVisible(amount);
      await tester.pumpAndSettle();
      final paragraph = tester.renderObject<RenderParagraph>(amount);
      final digit = paragraph
          .getBoxesForSelection(
            const TextSelection(baseOffset: 1, extentOffset: 2),
          )
          .single;
      final unitStart = text.indexOf('تومان');
      final unit = paragraph
          .getBoxesForSelection(
            TextSelection(baseOffset: unitStart, extentOffset: unitStart + 1),
          )
          .single;
      expect(unit.top, closeTo(digit.top, 1));
      await captureUiPreview(tester, 'recent-amount');
      expect(find.byTooltip(AppStrings.financeEditTooltip), findsOneWidget);
      expect(find.byIcon(Icons.delete_outline), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'financial save stays reachable with large text and the keyboard',
    (tester) async {
      final repository = _FakeFinanceRepository();
      await pumpUiPreview(
        tester,
        FinanceScreen(
          controller: FinanceController(repository),
          counterparties: CounterpartyController(FakeCounterpartyRepository()),
          settlements: SettlementController(FakeSettlementRepository()),
          flockId: const FlockId('preview'),
          date: DateTime(2026, 12, 2),
          currencyUnit: CurrencyUnit.toman,
        ),
        'finance-large',
        width: 360,
        textScale: 1.5,
      );
      tester.view.viewInsets = const FakeViewPadding(bottom: 280);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final save = find.widgetWithText(FilledButton, AppStrings.save);
      expect(tester.getRect(save).bottom, lessThanOrEqualTo(580));
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'دان');
      await tester.enterText(fields.at(1), 'خوراک');
      await tester.enterText(fields.at(2), '100');
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(repository.saved!.amount.value, 1000);
    },
  );

  for (final direction in FinanceDirection.values) {
    testWidgets(
      'financial entry shows its recording direction ${direction.name}',
      (tester) async {
        await pumpUiPreview(
          tester,
          FinanceScreen(
            controller: FinanceController(_FakeFinanceRepository()),
            counterparties: CounterpartyController(FakeCounterpartyRepository()),
            settlements: SettlementController(FakeSettlementRepository()),
            flockId: const FlockId('preview'),
            date: DateTime(2026, 12, 2),
            currencyUnit: CurrencyUnit.toman,
            initialDirection: direction,
          ),
          'finance-${direction.name}',
        );
        expect(
          find.text(
            direction == FinanceDirection.income
                ? AppStrings.recordIncome
                : AppStrings.recordExpense,
          ),
          findsOneWidget,
        );
        expect(find.byType(TextField), findsNWidgets(3));
        expect(
          find.widgetWithText(FilledButton, AppStrings.save),
          findsOneWidget,
        );
      },
    );
  }

  testWidgets('failed save preserves entered values and permits retry', (
    tester,
  ) async {
    var fail = true;
    final repository = _FakeFinanceRepository(
      saveFuture: () async {
        if (fail) throw StateError('disk write failed');
      },
    );
    await tester.pumpWidget(_app(repository, CurrencyUnit.toman));
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'دان');
    await tester.enterText(fields.at(1), 'خوراک');
    await tester.enterText(fields.at(2), '100');
    await tester.tap(find.text(AppStrings.save));
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(tester.widget<TextField>(fields.at(1)).controller!.text, 'خوراک');
    fail = false;
    await tester.tap(find.text(AppStrings.save));
    await tester.pumpAndSettle();
    expect(repository.saveCalls, 2);
    expect(repository.saved!.amount.value, 1000);
  });
  testWidgets('income shortcut initializes and saves an income entry', (
    tester,
  ) async {
    final repository = _FakeFinanceRepository();
    await tester.pumpWidget(
      _app(
        repository,
        CurrencyUnit.toman,
        initialDirection: FinanceDirection.income,
      ),
    );
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'فروش');
    await tester.enterText(fields.at(1), 'مرغ');
    await tester.enterText(fields.at(2), '100');
    await tester.tap(find.text(AppStrings.save));
    await tester.pump();
    expect(repository.saved!.direction, FinanceDirection.income);
  });

  testWidgets('saves a Persian finance entry', (tester) async {
    final repository = _FakeFinanceRepository();
    await tester.pumpWidget(_app(repository, CurrencyUnit.toman));

    // Field order is category, then item, then amount (_categoryField is
    // built before _itemField so item suggestions can read the category
    // text — see finance_screen.dart's build()).
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'خوراک');
    await tester.enterText(fields.at(1), 'دان');
    await tester.enterText(fields.at(2), '۱۲۵۰');
    await tester.tap(find.text(AppStrings.save));
    await tester.pump();

    expect(repository.saved?.item, 'دان');
    expect(repository.saved?.category, 'خوراک');
    expect(repository.saved?.amount.value, 12500);
  });

  testWidgets('converts the amount to rial using CurrencyUnit.toman', (
    tester,
  ) async {
    final repository = _FakeFinanceRepository();
    await tester.pumpWidget(_app(repository, CurrencyUnit.toman));

    // The unit now renders as the NumberField's suffix, not inline in the
    // label — 'مبلغ (ریال)' as one combined string no longer exists.
    expect(find.text(AppStrings.financeAmountLabel), findsOneWidget);

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'خوراک');
    await tester.enterText(fields.at(1), 'دان');
    await tester.enterText(fields.at(2), '۵۰۰');
    await tester.tap(find.text(AppStrings.save));
    await tester.pump();

    expect(repository.saved?.amount.value, 5000);
  });

  testWidgets(
    'converts the same input to a different rial value using CurrencyUnit.rial',
    (tester) async {
      final repository = _FakeFinanceRepository();
      await tester.pumpWidget(_app(repository, CurrencyUnit.rial));

      expect(find.text(AppStrings.financeAmountLabel), findsOneWidget);

      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'خوراک');
      await tester.enterText(fields.at(1), 'دان');
      await tester.enterText(fields.at(2), '۵۰۰');
      await tester.tap(find.text(AppStrings.save));
      await tester.pump();

      expect(repository.saved?.amount.value, 500);
    },
  );

  testWidgets('selecting درآمد saves a draft with FinanceDirection.income', (
    tester,
  ) async {
    final repository = _FakeFinanceRepository();
    await tester.pumpWidget(_app(repository, CurrencyUnit.toman));

    await tester.tap(find.text(AppStrings.financeIncomeLabel));
    await tester.pump();

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'فروش');
    await tester.enterText(fields.at(1), 'فروش مرغ');
    await tester.enterText(fields.at(2), '۸۵۰۰۰۰۰');
    await tester.tap(find.text(AppStrings.save));
    await tester.pump();

    expect(repository.saved?.direction, FinanceDirection.income);
  });

  testWidgets('a saved entry appears in the recent entries list', (
    tester,
  ) async {
    final repository = _FakeFinanceRepository();
    await tester.pumpWidget(_app(repository, CurrencyUnit.toman));

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'خوراک آغازین');
    await tester.enterText(fields.at(1), 'دان استارتر');
    await tester.enterText(fields.at(2), '۱۲۵۰');
    await tester.tap(find.text(AppStrings.save));
    await tester.pump();
    await tester.pump();

    expect(find.text('خوراک آغازین'), findsOneWidget);
  });

  testWidgets('dismissing the delete confirmation deletes nothing', (
    tester,
  ) async {
    final repository = _FakeFinanceRepository()..seed(_seedEntry());
    await tester.pumpWidget(_app(repository, CurrencyUnit.toman));
    await tester.pump();

    await tester.ensureVisible(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pump();
    expect(find.text(AppStrings.financeDeleteConfirmTitle), findsOneWidget);

    await tester.tap(find.text(AppStrings.financeDeleteCancelAction));
    await tester.pump();

    expect(repository.deletedId, isNull);
    expect(find.text('خوراک آغازین'), findsOneWidget);
  });

  testWidgets(
    'the delete confirmation shows the unsigned amount for an expense',
    (tester) async {
      final repository = _FakeFinanceRepository()..seed(_seedEntry());
      await tester.pumpWidget(_app(repository, CurrencyUnit.toman));
      await tester.pump();

      await tester.ensureVisible(find.byIcon(Icons.delete_outline));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.delete_outline));
      await tester.pump();

      // The confirmation and transaction row both show an unsigned amount.
      expect(
        find.text(
          '${AppStrings.financeDeleteConfirmMessagePrefix}دان استارتر'
          '${AppStrings.financeDeleteConfirmMessageMiddle}۱,۲۵۰ تومان'
          '${AppStrings.financeDeleteConfirmMessageSuffix}',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets('a sale-owned entry has no edit or delete action and points to '
      'the sales screen', (tester) async {
    final repository = _FakeFinanceRepository()
      ..seed(
        FinancialEntry(
          id: 'sale-entry',
          flockId: const FlockId('flock-1'),
          category: 'فروش مرغ',
          amount: const MoneyRial(9000000),
          direction: FinanceDirection.income,
          entryDate: DateTime.utc(2026, 1, 2),
          paymentMethod: PaymentMethod.cash,
          saleId: 'sale-1',
        ),
      );
    await tester.pumpWidget(_app(repository, CurrencyUnit.toman));
    await tester.pump();

    expect(find.text('فروش مرغ'), findsOneWidget);
    expect(find.text(AppStrings.financeSaleOwnedNote), findsOneWidget);
    expect(find.byIcon(Icons.edit_outlined), findsNothing);
    expect(find.byIcon(Icons.delete_outline), findsNothing);
  });

  testWidgets('a failed delete shows its message', (tester) async {
    final repository = _FakeFinanceRepository(
      deleteError: StateError(CoreMessages.errorEntryOwnedBySale),
    )..seed(_seedEntry());
    await tester.pumpWidget(_app(repository, CurrencyUnit.toman));
    await tester.pump();

    await tester.ensureVisible(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pump();
    await tester.tap(find.text(AppStrings.financeDeleteConfirmAction));
    await tester.pump();

    expect(find.text(CoreMessages.errorEntryOwnedBySale), findsOneWidget);
    expect(find.text(AppStrings.financeDeleteFailedSnackbar), findsNothing);
    await tester.pumpAndSettle();
  });

  testWidgets('a failed delete shows a failure snackbar and keeps the entry', (
    tester,
  ) async {
    final repository = _FakeFinanceRepository(deleteFails: true)
      ..seed(_seedEntry());
    await tester.pumpWidget(_app(repository, CurrencyUnit.toman));
    await tester.pump();

    await tester.ensureVisible(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pump();
    await tester.tap(find.text(AppStrings.financeDeleteConfirmAction));
    await tester.pump();

    expect(find.text(AppStrings.financeDeleteFailedSnackbar), findsOneWidget);
    expect(find.text('خوراک آغازین'), findsOneWidget);

    // Flush the SnackBar's pending auto-dismiss timer(s) so none remain
    // active when the test tears down.
    await tester.pumpAndSettle();
  });

  testWidgets('confirming the delete dialog removes the entry', (tester) async {
    final repository = _FakeFinanceRepository()..seed(_seedEntry());
    await tester.pumpWidget(_app(repository, CurrencyUnit.toman));
    await tester.pump();

    await tester.ensureVisible(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pump();
    await tester.tap(find.text(AppStrings.financeDeleteConfirmAction));
    await tester.pump();
    await tester.pump();

    expect(repository.deletedId, isNotNull);
    expect(find.text('خوراک آغازین'), findsNothing);
  });

  testWidgets(
    'a watchEntries stream error shows the fetch-error message, not the empty state',
    (tester) async {
      final repository = _FakeFinanceRepository(
        entriesError: StateError('bad row'),
      );
      await tester.pumpWidget(_app(repository, CurrencyUnit.toman));
      await tester.pump();

      expect(find.text(AppStrings.financeFetchError), findsOneWidget);
      expect(find.text(AppStrings.financeNoEntriesMessage), findsNothing);
    },
  );

  testWidgets('double-tapping save produces exactly one entry', (tester) async {
    final completer = Completer<void>();
    final repository = _FakeFinanceRepository(
      saveFuture: () => completer.future,
    );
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

  testWidgets('the import action opens FinanceImportScreen', (tester) async {
    final repository = _FakeFinanceRepository();
    await tester.pumpWidget(_app(repository, CurrencyUnit.toman));

    await tester.tap(find.byIcon(Icons.upload_file));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.financeImportScreenTitle), findsOneWidget);
  });

  testWidgets(
    'typing a known expense category narrows item suggestions to that group',
    (tester) async {
      final repository = _FakeFinanceRepository();
      await tester.pumpWidget(_app(repository, CurrencyUnit.toman));

      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'خوراک دام');
      await tester.pump();
      await tester.enterText(fields.at(1), 'ذ');
      await tester.pump();

      expect(find.text('ذرت'), findsOneWidget);
    },
  );

  testWidgets('tapping the edit icon prefills the form and updates on save', (
    tester,
  ) async {
    final repository = _FakeFinanceRepository()..seed(_seedEntry());
    await tester.pumpWidget(_app(repository, CurrencyUnit.toman));
    await tester.pump();

    await tester.ensureVisible(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pump();

    expect(find.text(AppStrings.financeUpdateAction), findsOneWidget);
    expect(find.text(AppStrings.financeCancelEditAction), findsOneWidget);

    final fields = find.byType(TextField);
    expect(
      tester.widget<TextField>(fields.at(0)).controller?.text,
      'خوراک آغازین',
    );
    expect(
      tester.widget<TextField>(fields.at(1)).controller?.text,
      'دان استارتر',
    );

    await tester.enterText(fields.at(1), 'دان استارتر ویژه');
    await tester.tap(find.text(AppStrings.financeUpdateAction));
    await tester.pump();

    expect(repository.updatedId, 'seed-1');
    expect(repository.updated?.item, 'دان استارتر ویژه');
    expect(find.text(AppStrings.financeUpdatedSnackbar), findsOneWidget);
    // Update mode should be exited: back to the "ذخیره" add button.
    expect(find.text(AppStrings.save), findsOneWidget);
  });

  testWidgets('cancelling an edit restores the blank add form', (tester) async {
    final repository = _FakeFinanceRepository()..seed(_seedEntry());
    await tester.pumpWidget(_app(repository, CurrencyUnit.toman));
    await tester.pump();

    await tester.ensureVisible(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pump();
    await tester.tap(find.text(AppStrings.financeCancelEditAction));
    await tester.pump();

    expect(find.text(AppStrings.save), findsOneWidget);
    final fields = find.byType(TextField);
    expect(tester.widget<TextField>(fields.at(0)).controller?.text, '');
    expect(tester.widget<TextField>(fields.at(1)).controller?.text, '');
  });

  testWidgets('picking a date from the calendar changes the saved entry date', (
    tester,
  ) async {
    final repository = _FakeFinanceRepository();
    await tester.pumpWidget(_app(repository, CurrencyUnit.toman));

    await tester.tap(find.byIcon(Icons.edit_calendar_outlined));
    await tester.pumpAndSettle();

    // The fixture's initial date (2026-01-02) sets the calendar's lower
    // bound to that same day, so day 15 of the same displayed month is
    // always selectable without navigating months.
    await tester.tap(find.text('۱۵'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'خوراک');
    await tester.enterText(fields.at(1), 'دان');
    await tester.enterText(fields.at(2), '۱۲۵۰');
    await tester.tap(find.text(AppStrings.save));
    await tester.pump();

    expect(
      repository.saved?.entryDate,
      isNot(equals(DateTime.utc(2026, 1, 2))),
    );
  });
}

/// A single expense entry shared by the delete-flow tests below — seeded
/// directly into the fake repository so those tests exercise only the
/// delete interaction, not the save form or its own 'ثبت شد' SnackBar.
FinancialEntry _seedEntry() => FinancialEntry(
  id: 'seed-1',
  flockId: const FlockId('flock-1'),
  category: 'خوراک آغازین',
  item: 'دان استارتر',
  amount: const MoneyRial(12500),
  direction: FinanceDirection.expense,
  entryDate: DateTime.utc(2026, 1, 2),
  paymentMethod: PaymentMethod.cash,
);

Widget _app(
  FinanceRepository repository,
  CurrencyUnit unit, {
  FinanceDirection initialDirection = FinanceDirection.expense,
}) {
  return MaterialApp(
    home: Directionality(
      textDirection: TextDirection.rtl,
      child: FinanceScreen(
        controller: FinanceController(repository),
        counterparties: CounterpartyController(FakeCounterpartyRepository()),
        settlements: SettlementController(FakeSettlementRepository()),
        flockId: const FlockId('flock-1'),
        date: DateTime.utc(2026, 1, 2),
        currencyUnit: unit,
        initialDirection: initialDirection,
      ),
    ),
  );
}

final class _FakeFinanceRepository implements FinanceRepository {
  _FakeFinanceRepository({
    this.saveFuture,
    this.entriesError,
    this.deleteFails = false,
    this.deleteError,
  });

  /// When set, [delete] throws it — the repository's own reason (for
  /// example a sale-owned entry) rather than a generic failure.
  final Object? deleteError;

  /// Optional hook run (and awaited) inside [save], after recording the
  /// call but before the entry lands in [entries] — used to hold a save
  /// "in flight" for the busy-guard/double-tap test.
  final Future<void> Function()? saveFuture;

  /// When set, newly-listening subscribers of [watchEntries] receive this
  /// as a stream error instead of the current entries snapshot — used to
  /// exercise the screen's `snapshot.hasError` branch.
  final Object? entriesError;

  /// When true, [delete] throws instead of removing the entry — used to
  /// exercise the screen's delete-failure snackbar.
  final bool deleteFails;

  final List<FinancialEntry> _entries = [];
  late final StreamController<List<FinancialEntry>> _entriesController =
      StreamController<List<FinancialEntry>>.broadcast(
        onListen: () {
          final error = entriesError;
          if (error != null) {
            _entriesController.addError(error);
          } else {
            _emit();
          }
        },
      );

  FinancialEntryDraft? saved;
  String? deletedId;
  int saveCalls = 0;
  int _nextId = 0;

  List<FinancialEntry> get entries => List.unmodifiable(_entries);

  /// Test-only seam: adds an entry directly, bypassing [save] — used by
  /// the delete-flow tests so they don't have to drive the save form (and
  /// its own SnackBar) first.
  void seed(FinancialEntry entry) => _entries.add(entry);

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
        paymentMethod: draft.paymentMethod ?? PaymentMethod.cash,
        item: draft.item,
        note: draft.note,
      ),
    );
    _emit();
  }

  String? updatedId;
  FinancialEntryDraft? updated;

  @override
  Future<void> update(String id, FinancialEntryDraft draft) async {
    updatedId = id;
    updated = draft;
    updateCalls++;
    final index = _entries.indexWhere((entry) => entry.id == id);
    if (index != -1) {
      _entries[index] = FinancialEntry(
        id: id,
        flockId: draft.flockId,
        category: draft.category,
        amount: draft.amount,
        direction: draft.direction,
        entryDate: draft.entryDate,
        paymentMethod: draft.paymentMethod ?? PaymentMethod.cash,
        item: draft.item,
        note: draft.note,
      );
    }
    _emit();
  }

  int updateCalls = 0;

  @override
  Future<void> saveAll(List<FinancialEntryDraft> drafts) async {}

  @override
  Stream<FinanceSummary> watchSummary(
    FlockId flockId, {
    DateTime? start,
    DateTime? end,
  }) => Stream.value(
    const FinanceSummary(
      totalExpenses: MoneyRial(0),
      totalIncome: MoneyRial(0),
    ),
  );

  @override
  Stream<List<FinancialEntry>> watchEntries(FlockId flockId) =>
      _entriesController.stream;

  @override
  Future<void> delete(String id) async {
    final error = deleteError;
    if (error != null) throw error;
    if (deleteFails) {
      throw Exception('delete failed');
    }
    deletedId = id;
    _entries.removeWhere((entry) => entry.id == id);
    _emit();
  }

  void _emit() => _entriesController.add(List.unmodifiable(_entries));
}
