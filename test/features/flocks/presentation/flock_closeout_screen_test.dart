import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app_strings.dart';
import 'package:poultryfarm/features/flocks/application/flock_controller.dart';
import 'package:poultryfarm/features/flocks/data/flock_repository.dart';
import 'package:poultryfarm/features/farms/domain/farm_models.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';
import 'package:poultryfarm/features/flocks/presentation/flock_closeout_screen.dart';

final _flock = Flock(
  farmId: const FarmId('farm-1'),
  id: const FlockId('flock-1'),
  name: 'گله بهار',
  initialBirds: 10000,
  arrivalDate: DateTime.utc(2026, 1, 1),
  status: FlockStatus.active,
);

// The AppBar title and the PrimaryAction button both render
// 'تکمیل گله', so a plain find.text() is ambiguous; this targets the
// FilledButton specifically (PrimaryAction wraps a FilledButton) — mirrors
// flock_create_screen_test.dart's own convention.
final Finder _submitButtonFinder =
    find.widgetWithText(FilledButton, AppStrings.flockHistoryCompleteFlockAction);

void main() {
  testWidgets(
    'a valid closeout calls completeActiveFlock with the parsed values',
    (tester) async {
      final repository = _FakeFlockRepository();
      final controller = FlockController(repository);

      await tester.pumpWidget(
        MaterialApp(
          home: FlockCloseoutScreen(
            controller: controller,
            flock: _flock,
            liveBirds: 9420,
          ),
        ),
      );

      await tester.enterText(find.byType(TextField).at(0), '9400');
      await tester.enterText(find.byType(TextField).at(1), '18500.5');

      await tester.tap(_submitButtonFinder);
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.flockCloseoutConfirmTitle), findsOneWidget);

      await tester.tap(find.text(AppStrings.flockCloseoutConfirmAction));
      await tester.pumpAndSettle();

      expect(repository.completeCalls, hasLength(1));
      final closeout = repository.completeCalls.single;
      expect(closeout.flockId, _flock.id);
      expect(closeout.soldBirds, 9400);
      expect(closeout.soldKg, 18500.5);
    },
  );

  testWidgets(
    'soldBirds greater than liveBirds is rejected with the inline error, '
    'and completeActiveFlock is never called',
    (tester) async {
      final repository = _FakeFlockRepository();
      final controller = FlockController(repository);

      await tester.pumpWidget(
        MaterialApp(
          home: FlockCloseoutScreen(
            controller: controller,
            flock: _flock,
            liveBirds: 100,
          ),
        ),
      );

      await tester.enterText(find.byType(TextField).at(0), '150');

      await tester.tap(_submitButtonFinder);
      await tester.pump();

      expect(find.text(AppStrings.flockCloseoutInvalidSoldBirdsError), findsOneWidget);
      expect(repository.completeCalls, isEmpty);
      // The confirmation dialog must not have been reached.
      expect(find.text(AppStrings.flockCloseoutConfirmTitle), findsNothing);
    },
  );

  testWidgets(
    'the confirmation dialog can be dismissed without completing',
    (tester) async {
      final repository = _FakeFlockRepository();
      final controller = FlockController(repository);

      await tester.pumpWidget(
        MaterialApp(
          home: FlockCloseoutScreen(
            controller: controller,
            flock: _flock,
            liveBirds: 9420,
          ),
        ),
      );

      await tester.enterText(find.byType(TextField).at(0), '9400');

      await tester.tap(_submitButtonFinder);
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.flockCloseoutConfirmTitle), findsOneWidget);

      await tester.tap(find.text(AppStrings.flockCloseoutCancelAction));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.flockCloseoutConfirmTitle), findsNothing);
      expect(repository.completeCalls, isEmpty);
      // Still on the closeout screen.
      expect(_submitButtonFinder, findsOneWidget);
    },
  );

  testWidgets(
    'double-tapping the completion action through the confirm dialog '
    'completes exactly once',
    (tester) async {
      final completer = Completer<void>();
      final repository = _FakeFlockRepository(completeFuture: () => completer.future);
      final controller = FlockController(repository);

      await tester.pumpWidget(
        MaterialApp(
          home: FlockCloseoutScreen(
            controller: controller,
            flock: _flock,
            liveBirds: 9420,
          ),
        ),
      );

      await tester.enterText(find.byType(TextField).at(0), '9400');

      await tester.tap(_submitButtonFinder);
      await tester.pumpAndSettle();

      await tester.tap(find.text(AppStrings.flockCloseoutConfirmAction));
      await tester.pump();

      // Busy: spinner shown in place of the icon, one call made so far.
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(repository.completeCalls, hasLength(1));

      // PrimaryAction's busy flag disables the tap target, so this second
      // tap must not reach onPressed / trigger a second completion.
      await tester.tap(_submitButtonFinder, warnIfMissed: false);
      await tester.pump();
      expect(repository.completeCalls, hasLength(1));

      completer.complete();
      await tester.pumpAndSettle();
    },
  );
}

final class _FakeFlockRepository implements FlockRepository {
  // TRANSITIONAL(multi-farm): removed in Task 6 with the single-farm shims;
  // the fake ignores the farm and answers from its single-farm members.
  @override
  Future<Flock?> activeFor(FarmId farmId) => active();
  @override
  Stream<Flock?> watchActiveFor(FarmId farmId) => watchActive();
  @override
  Future<List<Flock>> historyFor(FarmId farmId) => history();
  @override
  Future<Flock?> byId(FlockId id) async =>
      (await history()).where((flock) => flock.id == id).firstOrNull;
  @override
  Stream<Flock?> watchById(FlockId id) => Stream.fromFuture(byId(id));
  _FakeFlockRepository({this.completeFuture});

  final Future<void> Function()? completeFuture;
  final List<FlockCloseout> completeCalls = [];

  @override
  Future<void> complete(FlockCloseout closeout) async {
    completeCalls.add(closeout);
    if (completeFuture != null) {
      return completeFuture!();
    }
  }

  @override
  Future<Flock?> active() async => null;

  @override
  Stream<Flock?> watchActive() => Stream.value(null);

  @override
  Future<Flock> create(FlockDraft draft) async => throw UnimplementedError();

  @override
  Future<void> updateArrivalDate(FlockId flockId, DateTime arrivalDate) async {}

  @override
  Future<void> updateInitialBirds(FlockId flockId, int initialBirds) async {}

  @override
  Future<List<Flock>> history() async => const [];

  @override
  Future<FlockCloseout?> closeoutFor(FlockId flockId) async => null;
}
