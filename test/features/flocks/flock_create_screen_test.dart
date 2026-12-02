import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/features/flocks/application/flock_controller.dart';
import 'package:poultryfarm/features/flocks/data/flock_repository.dart';
import 'package:poultryfarm/features/farms/domain/farm_models.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';
import 'package:poultryfarm/features/flocks/presentation/flock_create_screen.dart';

// The AppBar title and the PrimaryAction button both render the text
// 'ایجاد گله', so a plain find.text() is ambiguous; this targets the
// FilledButton specifically (PrimaryAction wraps a FilledButton).
final Finder _submitButtonFinder = find.widgetWithText(FilledButton, 'ایجاد گله');

void main() {
  testWidgets('shows only the farm name as its context', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: FlockCreateScreen(
          controller: FlockController(_FakeFlockRepository()),
          farmId: const FarmId('farm-1'),
          contextLabel: 'مرغداری شمال',
        ),
      ),
    );

    expect(find.text('مرغداری شمال'), findsOneWidget);
  });

  testWidgets(
    'successful creation calls createActiveFlock with parsed values and pops',
    (tester) async {
      final repository = _FakeFlockRepository();
      final controller = FlockController(repository);

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) => FlockCreateScreen(
                controller: controller,
                farmId: const FarmId('farm-1'),
              ),
                    ),
                  ),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).at(0), 'گله شماره یک');
      await tester.enterText(find.byType(TextField).at(1), '۱۵۰');

      await tester.tap(_submitButtonFinder);
      await tester.pumpAndSettle();

      expect(repository.createCalls, hasLength(1));
      expect(repository.createCalls.single.name, 'گله شماره یک');
      expect(repository.createCalls.single.initialBirds, 150);

      // Popped back to the screen that pushed FlockCreateScreen.
      expect(find.text('open'), findsOneWidget);
      expect(_submitButtonFinder, findsNothing);
    },
  );

  testWidgets(
    'invalid bird count shows the Persian error and does not call createActiveFlock',
    (tester) async {
      final repository = _FakeFlockRepository();
      final controller = FlockController(repository);

      await tester.pumpWidget(
        MaterialApp(
          home: FlockCreateScreen(
                controller: controller,
                farmId: const FarmId('farm-1'),
              ),
        ),
      );

      await tester.enterText(find.byType(TextField).at(0), 'گله شماره یک');
      await tester.enterText(find.byType(TextField).at(1), 'abc');

      await tester.tap(_submitButtonFinder);
      await tester.pump();

      expect(find.text('تعداد جوجه معتبر نیست'), findsOneWidget);
      expect(repository.createCalls, isEmpty);
    },
  );

  testWidgets(
    'submit button is disabled (busy) while a create is in flight, '
    'and re-tapping it does not trigger a second call',
    (tester) async {
      final completer = Completer<Flock>();
      final repository = _FakeFlockRepository(createFuture: () => completer.future);
      final controller = FlockController(repository);

      await tester.pumpWidget(
        MaterialApp(
          home: FlockCreateScreen(
                controller: controller,
                farmId: const FarmId('farm-1'),
              ),
        ),
      );

      await tester.enterText(find.byType(TextField).at(0), 'گله شماره یک');
      await tester.enterText(find.byType(TextField).at(1), '۱۵۰');

      await tester.tap(_submitButtonFinder);
      await tester.pump();

      // Busy: spinner shown in place of the icon, one call made so far.
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(repository.createCalls, hasLength(1));

      // PrimaryAction's busy flag disables the tap target, so this second
      // tap must not reach onPressed / trigger a second create call.
      await tester.tap(_submitButtonFinder, warnIfMissed: false);
      await tester.pump();
      expect(repository.createCalls, hasLength(1));

      completer.complete(
        Flock(
          farmId: const FarmId('farm-1'),
          id: const FlockId('flock-1'),
          name: 'گله شماره یک',
          initialBirds: 150,
          arrivalDate: DateTime.utc(2026, 1, 1),
          status: FlockStatus.active,
        ),
      );
      await tester.pumpAndSettle();
    },
  );
}

final class _FakeFlockRepository implements FlockRepository {
  @override
  Future<Flock?> byId(FlockId id) async =>
      (await historyFor(const FarmId('farm-1'))).where((flock) => flock.id == id).firstOrNull;
  @override
  Stream<Flock?> watchById(FlockId id) => Stream.fromFuture(byId(id));
  _FakeFlockRepository({this.createFuture});

  final Future<Flock> Function()? createFuture;
  final List<FlockDraft> createCalls = [];

  @override
  Future<Flock> create(FlockDraft draft) async {
    createCalls.add(draft);
    if (createFuture != null) {
      return createFuture!();
    }
    return Flock(
      farmId: const FarmId('farm-1'),
      id: const FlockId('flock-1'),
      name: draft.name.trim(),
      initialBirds: draft.initialBirds,
      arrivalDate: draft.arrivalDate ?? DateTime.now().toUtc(),
      status: FlockStatus.active,
    );
  }

  @override
  Future<Flock?> activeFor(FarmId farmId) async => null;

  @override
  Stream<Flock?> watchActiveFor(FarmId farmId) => Stream.value(null);

  @override
  Future<List<Flock>> historyFor(FarmId farmId) async => [];

  @override
  Future<void> complete(FlockId flockId, DateTime closedAt) async {}
  @override
  Future<CloseoutPreview> closeoutPreview(FlockId flockId) async =>
      throw UnimplementedError();

  @override
  Future<void> updateArrivalDate(FlockId flockId, DateTime arrivalDate) async {}

  @override
  Future<void> updateInitialBirds(FlockId flockId, int initialBirds) async {}

  @override
  Future<FlockCloseout?> closeoutFor(FlockId flockId) async => null;
}
