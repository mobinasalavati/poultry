import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/features/flocks/data/flock_repository.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';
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
        id: const FlockId('flock-1'),
        name: 'گله شماره یک',
        initialBirds: 100,
        arrivalDate: DateTime.utc(2026, 1, 1),
        status: FlockStatus.active,
      ),
      Flock(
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
}

final class _FakeFlockRepository implements FlockRepository {
  _FakeFlockRepository(this.flocks);

  final List<Flock> flocks;

  @override
  Future<Flock?> active() async => null;

  @override
  Future<Flock> create(FlockDraft draft) async => throw UnimplementedError();

  @override
  Future<void> complete(FlockCloseout closeout) async {}

  @override
  Future<List<Flock>> history() async => flocks;
}
