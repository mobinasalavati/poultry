import 'package:drift/drift.dart' show OrderingTerm;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app_strings.dart';
import 'package:poultryfarm/features/daily_logs/application/daily_log_controller.dart';
import 'package:poultryfarm/features/daily_logs/data/daily_log_repository.dart';
import 'package:poultryfarm/features/daily_logs/presentation/daily_log_screen.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';

import '../../support/database.dart';

/// Plan 018, Step 5 — the surviving "same-day daily log" leg, as a wiring test.
///
/// Pins the property: [DailyLogScreen] hands its `date` straight to
/// [DailyLogController.saveDailyLog] / [DriftDailyLogRepository.upsert], which
/// keys on `(flockId, logDate)`, so two saves for the *same* calendar day
/// collapse to one row — the half of the plan-004 bug that lives above the
/// repository (the screen's caller passing a date the repo can key on).
void main() {
  testWidgets(
    'two saves through DailyLogScreen for the same day collapse to one row, '
    'holding the second (afternoon) values',
    (tester) async {
      final db = newTestDatabase();
      addTearDown(db.close);
      final flockId = await seedActiveFlock(db);
      final controller = DailyLogController(DriftDailyLogRepository(db));
      final day = DateTime.utc(2026, 3, 10);

      // A host with a pop-able Navigator, so each save pops the screen (rather
      // than taking the no-Navigator snackbar branch). Pushing twice builds a
      // fresh DailyLogScreen — fresh State — each time, same controller/date.
      await tester.pumpWidget(MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) => DailyLogScreen(
                      controller: controller,
                      flockId: FlockId(flockId),
                      currentLiveBirds: 100,
                      date: day,
                    ),
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ));

      Future<void> saveDay({
        required String mortality,
        required String feed,
        required String water,
      }) async {
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();

        final fields = find.byType(TextField);
        await tester.enterText(fields.at(0), mortality);
        await tester.enterText(fields.at(1), feed);
        await tester.enterText(fields.at(2), water);
        await tester.tap(find.text(AppStrings.save));
        await tester.pumpAndSettle();

        // Back on the host screen: the DailyLogScreen popped on success.
        expect(find.text('open'), findsOneWidget);
      }

      // Morning, then afternoon — same flock, same day.
      await saveDay(mortality: '۲', feed: '۱۰', water: '۲۰');
      await saveDay(mortality: '۵', feed: '۲۵', water: '۴۰');

      // Exactly one row, holding the afternoon values.
      final rows = await (db.select(db.dailyFlockLogs)
            ..where((log) => log.flockId.equals(flockId))
            ..orderBy([(log) => OrderingTerm.asc(log.logDate)]))
          .get();

      expect(rows, hasLength(1));
      expect(rows.single.mortalityCount, 5);
      expect(rows.single.feedKg, 25.0);
      expect(rows.single.waterLiters, 40.0);
    },
  );
}
