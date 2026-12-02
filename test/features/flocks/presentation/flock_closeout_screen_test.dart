import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app_strings.dart';
import 'package:poultryfarm/core/format/persian_numerals.dart';
import 'package:poultryfarm/core/messages.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/features/farms/domain/farm_models.dart';
import 'package:poultryfarm/features/flocks/application/flock_controller.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';
import 'package:poultryfarm/features/flocks/presentation/flock_closeout_screen.dart';

import '../../../support/fakes.dart';

final _flock = Flock(
  farmId: const FarmId('farm-1'),
  id: const FlockId('flock-1'),
  name: 'گله بهار',
  initialBirds: 10000,
  arrivalDate: DateTime.utc(2026, 1, 1),
  status: FlockStatus.active,
);

final _now = DateTime(2026, 2, 15, 10);

CloseoutPreview _preview({
  int liveBirds = 0,
  int soldBirds = 10000,
  double? soldKg = 18500.5,
  int salesCount = 2,
  int expenses = 4000000,
  int income = 9000000,
  DateTime? earliest,
}) => CloseoutPreview(
  liveBirds: liveBirds,
  soldBirds: soldBirds,
  soldKg: soldKg,
  salesCount: salesCount,
  salesTotal: MoneyRial(income),
  totalExpenses: MoneyRial(expenses),
  totalIncome: MoneyRial(income),
  earliestCloseDate: earliest ?? DateTime.utc(2026, 2, 10),
);

// The AppBar title and the PrimaryAction button both render 'تکمیل گله', so a
// plain find.text() is ambiguous; this targets the FilledButton specifically.
final Finder _submit = find.widgetWithText(
  FilledButton,
  AppStrings.flockHistoryCompleteFlockAction,
);

bool _submitEnabled(WidgetTester tester) =>
    tester.widget<FilledButton>(_submit).onPressed != null;

/// Pumps the screen on top of a root route so a pop can be observed.
Future<void> _pump(
  WidgetTester tester,
  FakeFlockRepository repository, {
  Future<void> Function()? onOpenSales,
}) async {
  // Tall enough that the whole list is built (it is a lazy ListView).
  tester.view.physicalSize = const Size(800, 3000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () => Navigator.of(context).push<void>(
            MaterialPageRoute(
              builder: (_) => FlockCloseoutScreen(
                controller: FlockController(repository),
                flock: _flock,
                onOpenSales: onOpenSales ?? () async {},
                now: _now,
              ),
            ),
          ),
          child: const Text('open'),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows totals and enables closing when no birds remain', (
    tester,
  ) async {
    await _pump(tester, FakeFlockRepository(preview: _preview()));

    expect(find.text('گله: گله بهار'), findsOneWidget);
    expect(find.text(toPersianDigits('2')), findsOneWidget);
    expect(find.textContaining(toPersianDigits('10,000')), findsOneWidget);
    expect(
      find.textContaining(toPersianDigits(groupThousands('18500.5'))),
      findsOneWidget,
    );
    expect(find.textContaining(AppStrings.dashboardProfitLabelPrefix), findsOne);
    expect(find.text(AppStrings.flockCloseoutInsufficientData), findsNothing);
    expect(find.text(AppStrings.flockCloseoutBirdsRemainMessage), findsNothing);
    expect(_submitEnabled(tester), isTrue);
  });

  testWidgets('a loss is labelled as a loss and never shows a minus sign', (
    tester,
  ) async {
    await _pump(
      tester,
      FakeFlockRepository(preview: _preview(expenses: 9000000, income: 4000000)),
    );

    expect(find.textContaining(AppStrings.lossLabelPrefix), findsOneWidget);
    expect(find.textContaining('-'), findsNothing);
    expect(find.textContaining('−'), findsNothing);
  });

  testWidgets('disables closing and explains when birds remain, with a '
      'button to the sales screen', (tester) async {
    final repository = FakeFlockRepository(preview: _preview(liveBirds: 40));
    var opened = 0;
    await _pump(
      tester,
      repository,
      onOpenSales: () async {
        opened++;
        // The farmer sells the rest on the sales screen.
        repository.preview = _preview();
      },
    );

    expect(find.text(AppStrings.flockCloseoutBirdsRemainMessage), findsOne);
    expect(_submitEnabled(tester), isFalse);

    await tester.tap(find.text(AppStrings.flockCloseoutOpenSalesAction));
    await tester.pumpAndSettle();

    expect(opened, 1);
    // Back from the sales screen the preview is reloaded.
    expect(find.text(AppStrings.flockCloseoutBirdsRemainMessage), findsNothing);
    expect(_submitEnabled(tester), isTrue);
    expect(repository.completeCalls, isEmpty);
  });

  testWidgets('weight shows insufficient data when the preview has no weight', (
    tester,
  ) async {
    await _pump(tester, FakeFlockRepository(preview: _preview(soldKg: null)));

    expect(find.text(AppStrings.flockCloseoutInsufficientData), findsOneWidget);
    expect(find.text(AppStrings.flockCloseoutWeightHint), findsOneWidget);
  });

  testWidgets('the date picker cannot go before the earliest close date', (
    tester,
  ) async {
    // 1404/11/21 .. 1404/11/26 (the 21st of Bahman is 10 Feb 2026).
    await _pump(
      tester,
      FakeFlockRepository(preview: _preview(earliest: DateTime.utc(2026, 2, 10))),
    );

    await tester.tap(find.byTooltip(AppStrings.flockCloseoutPickDateTooltip));
    await tester.pumpAndSettle();

    await tester.tap(find.text(toPersianDigits('20')));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsOneWidget, reason: 'day 20 is disabled');

    await tester.tap(find.text(toPersianDigits('21')));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
    expect(
      find.textContaining(toPersianDigits('1404/11/21')),
      findsOneWidget,
    );
  });

  testWidgets('confirming calls completeActiveFlock with the chosen date '
      'and pops', (tester) async {
    final repository = FakeFlockRepository(preview: _preview());
    await _pump(tester, repository);

    await tester.tap(_submit);
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.flockCloseoutConfirmTitle), findsOneWidget);

    await tester.tap(find.text(AppStrings.flockCloseoutConfirmAction));
    await tester.pumpAndSettle();

    expect(repository.completeCalls, hasLength(1));
    expect(repository.completeCalls.single.flockId, _flock.id);
    // Today (local 15 Feb) as a UTC calendar day.
    expect(repository.completeCalls.single.closedAt, DateTime.utc(2026, 2, 15));
    expect(find.byType(FlockCloseoutScreen), findsNothing);
  });

  testWidgets('the confirmation dialog can be dismissed without completing', (
    tester,
  ) async {
    final repository = FakeFlockRepository(preview: _preview());
    await _pump(tester, repository);

    await tester.tap(_submit);
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.flockCloseoutCancelAction));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.flockCloseoutConfirmTitle), findsNothing);
    expect(repository.completeCalls, isEmpty);
    expect(find.byType(FlockCloseoutScreen), findsOneWidget);
  });

  testWidgets('a StateError is shown inline and the screen stays', (
    tester,
  ) async {
    final repository = FakeFlockRepository(
      preview: _preview(),
      completeError: StateError(CoreMessages.errorCloseoutBeforeLastRecord),
    );
    await _pump(tester, repository);

    await tester.tap(_submit);
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.flockCloseoutConfirmAction));
    await tester.pumpAndSettle();

    expect(
      find.text(CoreMessages.errorCloseoutBeforeLastRecord),
      findsOneWidget,
    );
    expect(find.byType(FlockCloseoutScreen), findsOneWidget);
    expect(_submitEnabled(tester), isTrue);
  });

  testWidgets('a preview that fails to load shows the load error', (
    tester,
  ) async {
    await _pump(tester, FakeFlockRepository());

    expect(find.text(AppStrings.flockCloseoutLoadError), findsOneWidget);
    expect(find.byType(FilledButton), findsNothing);
  });

  testWidgets('double-tapping the completion action through the confirm '
      'dialog completes exactly once', (tester) async {
    final completer = Completer<void>();
    final repository = FakeFlockRepository(
      preview: _preview(),
      completeFuture: () => completer.future,
    );
    await _pump(tester, repository);

    await tester.tap(_submit);
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.flockCloseoutConfirmAction));
    await tester.pump();

    // Busy: spinner shown in place of the icon, one call made so far.
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(repository.completeCalls, hasLength(1));

    // PrimaryAction's busy flag disables the tap target, so this second tap
    // must not trigger a second completion.
    await tester.tap(_submit, warnIfMissed: false);
    await tester.pump();
    expect(repository.completeCalls, hasLength(1));

    completer.complete();
    await tester.pumpAndSettle();
  });
}
