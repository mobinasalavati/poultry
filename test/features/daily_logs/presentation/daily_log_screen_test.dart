import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app_strings.dart';
import 'package:poultryfarm/features/daily_logs/application/daily_log_controller.dart';
import 'package:poultryfarm/features/daily_logs/data/daily_log_repository.dart';
import 'package:poultryfarm/features/daily_logs/domain/daily_log_models.dart';
import 'package:poultryfarm/features/daily_logs/presentation/daily_log_screen.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';

void main() {
  testWidgets('enters daily values in RTL and saves the draft', (tester) async {
    final repository = _FakeDailyLogRepository();
    var savedAndClosed = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: DailyLogScreen(
            controller: DailyLogController(repository),
            flockId: const FlockId('flock-1'),
            currentLiveBirds: 100,
            date: DateTime.utc(2026, 1, 2),
            onSaved: () => savedAndClosed = true,
          ),
        ),
      ),
    );

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), '2');
    await tester.enterText(fields.at(1), '10');
    await tester.enterText(fields.at(2), '20');
    await tester.tap(find.text(AppStrings.save));
    await tester.pump();

    expect(repository.saved?.mortalityCount, 2);
    expect(repository.saved?.feedKg, 10);
    expect(repository.saved?.waterLiters, 20);
    expect(savedAndClosed, isTrue);
  });

  testWidgets('accepts Persian digits typed on a Persian keyboard', (tester) async {
    final repository = _FakeDailyLogRepository();
    var savedAndClosed = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: DailyLogScreen(
            controller: DailyLogController(repository),
            flockId: const FlockId('flock-1'),
            currentLiveBirds: 100,
            date: DateTime.utc(2026, 1, 2),
            onSaved: () => savedAndClosed = true,
          ),
        ),
      ),
    );

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), '۵');
    await tester.enterText(fields.at(1), '۱۲٫۵');
    await tester.enterText(fields.at(2), '۳۰');
    await tester.tap(find.text(AppStrings.save));
    await tester.pump();

    expect(repository.saved?.mortalityCount, 5);
    expect(repository.saved?.feedKg, 12.5);
    expect(repository.saved?.waterLiters, 30);
    expect(find.text('مقادیر ثبت‌شده معتبر نیستند'), findsNothing);
    expect(savedAndClosed, isTrue);
  });

  testWidgets('renders the Jalali date line for the log day', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: DailyLogScreen(
            controller: DailyLogController(_FakeDailyLogRepository()),
            flockId: const FlockId('flock-1'),
            currentLiveBirds: 100,
            date: DateTime.utc(2026, 3, 21),
            onSaved: () {},
          ),
        ),
      ),
    );

    expect(find.text('تاریخ: ۱۴۰۵/۰۱/۰۱'), findsOneWidget);
  });
}

final class _FakeDailyLogRepository implements DailyLogRepository {
  DailyLogDraft? saved;

  @override
  Future<DailyLog?> forDate(FlockId flockId, DateTime date) async => null;

  @override
  Future<void> upsert(DailyLogDraft draft) async => saved = draft;

  @override
  Stream<List<DailyLog>> watch(FlockId flockId, {DateTime? start, DateTime? end}) => Stream.value(const []);
}
