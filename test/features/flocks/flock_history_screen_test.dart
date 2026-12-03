import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app_strings.dart';
import 'package:poultryfarm/features/farms/domain/farm_models.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';
import 'package:poultryfarm/features/flocks/presentation/flock_closeout_screen.dart';
import 'package:poultryfarm/features/flocks/presentation/flock_history_screen.dart';

import '../../support/fakes.dart';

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
          farmId: const FarmId('farm-1'),
          onOpenSales: (_) async {},
          onOpenFinance: (_) async {},
          repository: _repo(const []),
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
        home: FlockHistoryScreen(
          farmId: const FarmId('farm-1'),
          onOpenSales: (_) async {},
          onOpenFinance: (_) async {},
          repository: _repo(flocks)),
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
      final repository = _repo(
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
        MaterialApp(home: FlockHistoryScreen(
          farmId: const FarmId('farm-1'),
          onOpenSales: (_) async {},
          onOpenFinance: (_) async {},
          repository: repository)),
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
      final repository = _repo([flock]);

      await tester.pumpWidget(
        MaterialApp(
          home: FlockHistoryScreen(
          farmId: const FarmId('farm-1'),
          repository: repository,
            onOpenSales: (_) async {},
            onOpenFinance: (_) async {},
          ),
        ),
      );
      await tester.pump();

      expect(find.text('تکمیل گله'), findsOneWidget);
    },
  );

  testWidgets(
    'tapping "تکمیل گله" on the active row pushes the closeout screen for '
    'that flock',
    (tester) async {
      final flock = Flock(
        farmId: const FarmId('farm-1'),
        id: const FlockId('flock-5'),
        name: 'گله بهار',
        initialBirds: 400,
        arrivalDate: DateTime.utc(2026, 5, 1),
        status: FlockStatus.active,
      );
      final repository = _repo([flock]);

      await tester.pumpWidget(
        MaterialApp(
          home: FlockHistoryScreen(
          farmId: const FarmId('farm-1'),
          repository: repository,
            onOpenSales: (_) async {},
            onOpenFinance: (_) async {},
          ),
        ),
      );
      await tester.pump();

      await tester.tap(find.text('تکمیل گله'));
      await tester.pumpAndSettle();

      expect(find.byType(FlockCloseoutScreen), findsOneWidget);
      expect(find.text('گله: گله بهار'), findsOneWidget);
    },
  );

  testWidgets(
    'a completed flock offers its sales so a wrong amount can still be fixed',
    (tester) async {
      final flock = Flock(
        farmId: const FarmId('farm-1'),
        id: const FlockId('flock-6'),
        name: 'گله پاییز',
        initialBirds: 300,
        arrivalDate: DateTime.utc(2026, 3, 1),
        status: FlockStatus.completed,
      );
      final opened = <FlockId>[];

      await tester.pumpWidget(
        MaterialApp(
          home: FlockHistoryScreen(
            farmId: const FarmId('farm-1'),
            repository: _repo([flock]),
            onOpenSales: (flock) async => opened.add(flock.id),
            onOpenFinance: (_) async {},
          ),
        ),
      );
      await tester.pump();
      await tester.pump();

      await tester.tap(find.text('فروش‌ها'));
      await tester.pump();

      expect(opened, [flock.id]);
    },
  );

  testWidgets('an active row has no sales button of its own', (tester) async {
    final flock = Flock(
      farmId: const FarmId('farm-1'),
      id: const FlockId('flock-7'),
      name: 'گله بهار',
      initialBirds: 400,
      arrivalDate: DateTime.utc(2026, 5, 1),
      status: FlockStatus.active,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: FlockHistoryScreen(
          farmId: const FarmId('farm-1'),
          repository: _repo([flock]),
          onOpenSales: (_) async {},
          onOpenFinance: (_) async {},
        ),
      ),
    );
    await tester.pump();

    expect(find.text('فروش‌ها'), findsNothing);
  });
  testWidgets('a completed flock offers its finance and an active row does not',
      (tester) async {
    Flock flock(String id, FlockStatus status) => Flock(
      farmId: const FarmId('farm-1'),
      id: FlockId(id),
      name: 'گله $id',
      initialBirds: 300,
      arrivalDate: DateTime.utc(2026, 3, 1),
      status: status,
    );
    final opened = <FlockId>[];

    await tester.pumpWidget(
      MaterialApp(
        home: FlockHistoryScreen(
          farmId: const FarmId('farm-1'),
          repository: _repo([flock('done', FlockStatus.completed)]),
          onOpenSales: (_) async {},
          onOpenFinance: (flock) async => opened.add(flock.id),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    await tester.tap(find.text(AppStrings.flockHistoryFinanceAction));
    await tester.pump();
    expect(opened, [const FlockId('done')]);

    await tester.pumpWidget(
      MaterialApp(
        home: FlockHistoryScreen(
          farmId: const FarmId('farm-1'),
          repository: _repo([flock('live', FlockStatus.active)]),
          onOpenSales: (_) async {},
          onOpenFinance: (_) async {},
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text(AppStrings.flockHistoryFinanceAction), findsNothing);
  });
}

FakeFlockRepository _repo(
  List<Flock> flocks, {
  Map<String, FlockCloseout>? closeouts,
}) => FakeFlockRepository(flocks: flocks, closeouts: closeouts);
