import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/features/flocks/data/flock_repository.dart';
import 'package:poultryfarm/features/farms/domain/farm_models.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';
import 'package:poultryfarm/features/flocks/presentation/flock_closeout_screen.dart';
import 'package:poultryfarm/features/flocks/presentation/flock_history_screen.dart';

void main() {
  testWidgets('empty history shows EmptyState with an action that pops the route', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) => FlockHistoryScreen(
                      repository: _FakeFlockRepository(const []),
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

    expect(find.text('هنوز گله‌ای ثبت نشده است'), findsOneWidget);
    expect(find.text('بازگشت'), findsOneWidget);
    expect(find.text('تاریخچه گله‌ها'), findsOneWidget);

    await tester.tap(find.text('بازگشت'));
    await tester.pumpAndSettle();

    // Popped back to the screen that pushed FlockHistoryScreen.
    expect(find.text('open'), findsOneWidget);
    expect(find.text('تاریخچه گله‌ها'), findsNothing);
  });

  testWidgets('renders each flock name, bird count, and status text', (tester) async {
    final flocks = [
      Flock(
        farmId: const FarmId('farm-1'),
        id: const FlockId('flock-1'),
        name: 'گله شماره یک',
        initialBirds: 100,
        arrivalDate: DateTime.utc(2026, 1, 1),
        status: FlockStatus.active,
      ),
      Flock(
        farmId: const FarmId('farm-1'),
        id: const FlockId('flock-2'),
        name: 'گله شماره دو',
        initialBirds: 200,
        arrivalDate: DateTime.utc(2026, 2, 1),
        status: FlockStatus.completed,
      ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: FlockHistoryScreen(repository: _FakeFlockRepository(flocks)),
      ),
    );
    await tester.pump();

    expect(find.text('گله شماره یک'), findsOneWidget);
    expect(find.text('۱۰۰ قطعه'), findsOneWidget);
    expect(find.text('فعال'), findsOneWidget);

    expect(find.text('گله شماره دو'), findsOneWidget);
    expect(find.text('۲۰۰ قطعه'), findsOneWidget);
    expect(find.text('تکمیل‌شده'), findsOneWidget);
  });

  testWidgets(
    'a completed flock shows its closeout summary instead of an action',
    (tester) async {
      final flock = Flock(
        farmId: const FarmId('farm-1'),
        id: const FlockId('flock-3'),
        name: 'گله پاییز',
        initialBirds: 300,
        arrivalDate: DateTime.utc(2026, 3, 1),
        status: FlockStatus.completed,
      );
      final repository = _FakeFlockRepository(
        [flock],
        closeouts: {
          'flock-3': FlockCloseout(
            flockId: flock.id,
            closedAt: DateTime.utc(2026, 4, 1),
            soldBirds: 290,
            soldKg: 550,
          ),
        },
      );

      await tester.pumpWidget(
        MaterialApp(home: FlockHistoryScreen(repository: repository)),
      );
      // One pump for the row's own FutureBuilder<List<Flock>>, another for
      // the nested per-row FutureBuilder<FlockCloseout?>.
      await tester.pump();
      await tester.pump();

      expect(find.text('۲۹۰ قطعه · ۵۵۰.۰ کیلوگرم'), findsOneWidget);
      // No "تکمیل گله" action on a completed row.
      expect(find.text('تکمیل گله'), findsNothing);
    },
  );

  testWidgets(
    'an active flock with no repository call to closeoutFor still shows the action',
    (tester) async {
      final flock = Flock(
        farmId: const FarmId('farm-1'),
        id: const FlockId('flock-4'),
        name: 'گله بهار',
        initialBirds: 400,
        arrivalDate: DateTime.utc(2026, 5, 1),
        status: FlockStatus.active,
      );
      final repository = _FakeFlockRepository([flock]);

      await tester.pumpWidget(
        MaterialApp(
          home: FlockHistoryScreen(
            repository: repository,
            activeFlockLiveBirds: 390,
          ),
        ),
      );
      await tester.pump();

      expect(find.text('تکمیل گله'), findsOneWidget);
    },
  );

  testWidgets(
    'tapping "تکمیل گله" on the active row pushes the closeout screen with '
    'the threaded live-bird count',
    (tester) async {
      final flock = Flock(
        farmId: const FarmId('farm-1'),
        id: const FlockId('flock-5'),
        name: 'گله بهار',
        initialBirds: 400,
        arrivalDate: DateTime.utc(2026, 5, 1),
        status: FlockStatus.active,
      );
      final repository = _FakeFlockRepository([flock]);

      await tester.pumpWidget(
        MaterialApp(
          home: FlockHistoryScreen(
            repository: repository,
            activeFlockLiveBirds: 390,
          ),
        ),
      );
      await tester.pump();

      await tester.tap(find.text('تکمیل گله'));
      await tester.pumpAndSettle();

      expect(find.byType(FlockCloseoutScreen), findsOneWidget);
      expect(find.text('پرندگان زنده: ۳۹۰'), findsOneWidget);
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
  _FakeFlockRepository(this.flocks, {Map<String, FlockCloseout>? closeouts})
      : closeouts = closeouts ?? {};

  final List<Flock> flocks;

  /// In-memory closeout store keyed by flock id — populated directly by
  /// test setup, or by [complete] when a test exercises the closeout screen
  /// end to end.
  final Map<String, FlockCloseout> closeouts;

  @override
  Future<Flock?> active() async => null;

  @override
  Stream<Flock?> watchActive() => Stream.value(null);

  @override
  Future<Flock> create(FlockDraft draft) async => throw UnimplementedError();

  @override
  Future<void> complete(FlockCloseout closeout) async {
    closeouts[closeout.flockId.value] = closeout;
  }

  @override
  Future<void> updateArrivalDate(FlockId flockId, DateTime arrivalDate) async {}

  @override
  Future<void> updateInitialBirds(FlockId flockId, int initialBirds) async {}

  @override
  Future<List<Flock>> history() async => flocks;

  @override
  Future<FlockCloseout?> closeoutFor(FlockId flockId) async => closeouts[flockId.value];
}
