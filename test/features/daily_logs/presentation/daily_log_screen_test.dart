import 'dart:async';

import '../../../support/ui_preview.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app_strings.dart';
import 'package:poultryfarm/core/messages.dart';
import 'package:poultryfarm/core/units/farm_units.dart';
import 'package:poultryfarm/features/daily_logs/application/daily_log_controller.dart';
import 'package:poultryfarm/features/daily_logs/data/daily_log_repository.dart';
import 'package:poultryfarm/features/daily_logs/domain/daily_log_models.dart';
import 'package:poultryfarm/features/daily_logs/presentation/daily_log_screen.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';

void main() {
  testWidgets('shows the farm and flock it records for', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: DailyLogScreen(
          controller: DailyLogController(_FakeDailyLogRepository()),
          flockId: const FlockId('flock-1'),
          currentLiveBirds: 100,
          date: DateTime.utc(2026, 1, 2),
          contextLabel: 'مرغداری شمال · دوره ۱',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('مرغداری شمال · دوره ۱'), findsOneWidget);
  });

  testWidgets('daily entry matches the green recording layout', (tester) async {
    await pumpUiPreview(
      tester,
      DailyLogScreen(
        controller: DailyLogController(_FakeDailyLogRepository()),
        flockId: const FlockId('preview'),
        currentLiveBirds: 12000,
        date: DateTime(2026, 12, 2),
      ),
      'daily-entry',
    );
    expect(find.text(AppStrings.dailyLogHeaderTitle), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(5));
    expect(find.widgetWithText(FilledButton, AppStrings.save), findsOneWidget);
  });

  testWidgets('the feed field carries the same-day consumption hint', (
    tester,
  ) async {
    await pumpUiPreview(
      tester,
      DailyLogScreen(
        controller: DailyLogController(_FakeDailyLogRepository()),
        flockId: const FlockId('preview'),
        currentLiveBirds: 12000,
        date: DateTime(2026, 12, 2),
      ),
      'daily-entry-feed-hint',
    );
    expect(find.text(AppStrings.dailyLogFeedHelper), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(5));
  });

  testWidgets('failed loading blocks save and offers a working retry', (
    tester,
  ) async {
    final repository = _FakeDailyLogRepository(loadFails: true);
    await tester.pumpWidget(
      MaterialApp(
        home: DailyLogScreen(
          controller: DailyLogController(repository),
          flockId: const FlockId('flock-1'),
          currentLiveBirds: 100,
          date: DateTime.utc(2026, 1, 2),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.dailyLogLoadError), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, AppStrings.save),
          )
          .onPressed,
      isNull,
    );
    repository.loadFails = false;
    await tester.tap(find.text(AppStrings.retry));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.dailyLogLoadError), findsNothing);
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, AppStrings.save),
          )
          .onPressed,
      isNotNull,
    );
    expect(repository.upsertCalls, 0);
  });

  testWidgets('a stock error from the repository is shown', (tester) async {
    final repository = _FakeDailyLogRepository(
      upsertFuture: () async =>
          throw StateError(CoreMessages.errorStockNegative),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: DailyLogScreen(
          controller: DailyLogController(repository),
          flockId: const FlockId('flock-1'),
          currentLiveBirds: 100,
          date: DateTime.utc(2026, 1, 2),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), '2');
    await tester.enterText(fields.at(1), '10');
    await tester.enterText(fields.at(2), '20');
    await tester.tap(find.text(AppStrings.save));
    await tester.pump();

    expect(find.text(CoreMessages.errorStockNegative), findsOneWidget);
    expect(find.text(AppStrings.dailyLogSaveError), findsNothing);
  });

  testWidgets('failed write retains daily inputs and enables another save', (
    tester,
  ) async {
    var fail = true;
    final repository = _FakeDailyLogRepository(
      upsertFuture: () async {
        if (fail) throw StateError('disk write failed');
      },
    );
    await tester.pumpWidget(
      MaterialApp(
        home: DailyLogScreen(
          controller: DailyLogController(repository),
          flockId: const FlockId('flock-1'),
          currentLiveBirds: 100,
          date: DateTime.utc(2026, 1, 2),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), '2');
    await tester.enterText(fields.at(1), '10');
    await tester.enterText(fields.at(2), '20');
    await tester.tap(find.text(AppStrings.save));
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(tester.widget<TextField>(fields.at(1)).controller!.text, '10');
    fail = false;
    await tester.tap(find.text(AppStrings.save));
    await tester.pumpAndSettle();
    expect(repository.upsertCalls, 2);
  });
  testWidgets(
    'loads saved values in the selected display units before editing',
    (tester) async {
      final repository = _FakeDailyLogRepository(
        existing: DailyLog(
          flockId: const FlockId('flock-1'),
          date: DateTime.utc(2026, 1, 2),
          mortalityCount: 8,
          feedKg: 1.5,
          waterLiters: 2,
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: DailyLogScreen(
            controller: DailyLogController(repository),
            flockId: const FlockId('flock-1'),
            currentLiveBirds: 2,
            date: DateTime.utc(2026, 1, 2),
            feedUnit: FeedUnit.gram,
            waterUnit: WaterUnit.milliliter,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final fields = tester
          .widgetList<TextField>(find.byType(TextField))
          .toList();
      expect(fields[0].controller!.text, '۸');
      expect(fields[1].controller!.text, '۱۵۰۰');
      expect(fields[2].controller!.text, '۲۰۰۰');
      await tester.tap(find.text(AppStrings.save));
      await tester.pumpAndSettle();
      expect(repository.saved!.feedKg, 1.5);
      expect(repository.saved!.waterLiters, 2);
    },
  );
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

    await tester.pump();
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

  testWidgets('accepts Persian digits typed on a Persian keyboard', (
    tester,
  ) async {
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

    await tester.pump();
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

  testWidgets('weight gain typed in the last field flows through save, the '
      'repository, and controller.watchMetrics into a non-null FCR', (
    tester,
  ) async {
    final repository = _RecordingDailyLogRepository();
    final controller = DailyLogController(repository);

    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: DailyLogScreen(
            controller: controller,
            flockId: const FlockId('flock-1'),
            currentLiveBirds: 100,
            date: DateTime.utc(2026, 1, 2),
            onSaved: () {},
          ),
        ),
      ),
    );

    await tester.pump();
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), '0'); // mortality
    await tester.enterText(fields.at(1), '10'); // feed kg
    await tester.enterText(fields.at(2), '20'); // water liters
    // fields.at(3) is temperature — left empty on purpose.
    await tester.enterText(fields.at(4), '5'); // weight gain kg, last field
    await tester.tap(find.text(AppStrings.save));
    await tester.pump();

    expect(repository.saved?.liveWeightGainKg, 5);

    final metrics = await controller
        .watchMetrics(flockId: const FlockId('flock-1'), initialBirds: 100)
        .first;

    expect(metrics.fcr, 2); // 10kg feed / 5kg weight gain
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

  group('mortality stepper', () {
    Future<void> pumpScreen(
      WidgetTester tester, {
      DailyLogRepository? repository,
    }) {
      return tester.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: DailyLogScreen(
              controller: DailyLogController(
                repository ?? _FakeDailyLogRepository(),
              ),
              flockId: const FlockId('flock-1'),
              currentLiveBirds: 100,
              date: DateTime.utc(2026, 1, 2),
              onSaved: () {},
            ),
          ),
        ),
      );
    }

    testWidgets('+۱ on an empty mortality field sets it to ۱', (tester) async {
      await pumpScreen(tester);
      await tester.pump();

      await tester.tap(find.text('+۱'));
      await tester.pump();

      expect(
        find.byType(TextField).at(0).evaluate().single.widget,
        isA<TextField>(),
      );
      final field = tester.widget<TextField>(find.byType(TextField).at(0));
      expect(field.controller?.text, '۱');
    });

    testWidgets('+۱۰ on an empty mortality field sets it to ۱۰', (
      tester,
    ) async {
      await pumpScreen(tester);
      await tester.pump();

      await tester.tap(find.text('+۱۰'));
      await tester.pump();

      final field = tester.widget<TextField>(find.byType(TextField).at(0));
      expect(field.controller?.text, '۱۰');
    });

    testWidgets('−۱ on an empty mortality field clamps at ۰', (tester) async {
      await pumpScreen(tester);
      await tester.pump();

      await tester.tap(find.text('−۱'));
      await tester.pump();

      final field = tester.widget<TextField>(find.byType(TextField).at(0));
      expect(field.controller?.text, '۰');
    });

    testWidgets('−۱۰ on an empty mortality field clamps at ۰', (tester) async {
      await pumpScreen(tester);
      await tester.pump();

      await tester.tap(find.text('−۱۰'));
      await tester.pump();

      final field = tester.widget<TextField>(find.byType(TextField).at(0));
      expect(field.controller?.text, '۰');
    });

    testWidgets('−۱ decrements an already-typed mortality value', (
      tester,
    ) async {
      await pumpScreen(tester);
      await tester.pump();

      await tester.enterText(find.byType(TextField).at(0), '5');
      await tester.tap(find.text('−۱'));
      await tester.pump();

      final field = tester.widget<TextField>(find.byType(TextField).at(0));
      expect(field.controller?.text, '۴');
    });

    testWidgets('repeated −۱ taps never take mortality below ۰', (
      tester,
    ) async {
      await pumpScreen(tester);
      await tester.pump();

      await tester.enterText(find.byType(TextField).at(0), '1');
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.text('−۱'));
        await tester.pump();
      }

      final field = tester.widget<TextField>(find.byType(TextField).at(0));
      expect(field.controller?.text, '۰');
    });
  });

  testWidgets(
    'save button is busy (disabled) while saveDailyLog is in flight, on the pop branch',
    (tester) async {
      final completer = Completer<void>();
      final repository = _FakeDailyLogRepository(
        upsertFuture: () => completer.future,
      );
      var savedAndClosed = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) => DailyLogScreen(
                        controller: DailyLogController(repository),
                        flockId: const FlockId('flock-1'),
                        currentLiveBirds: 100,
                        date: DateTime.utc(2026, 1, 2),
                        onSaved: () => savedAndClosed = true,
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

      await tester.pump();
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), '2');
      await tester.enterText(fields.at(1), '10');
      await tester.enterText(fields.at(2), '20');

      final saveButton = find.widgetWithText(FilledButton, AppStrings.save);
      await tester.tap(saveButton);
      await tester.pump();

      // Busy: spinner shown, and a second tap must not trigger a second save.
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(repository.upsertCalls, 1);
      await tester.tap(saveButton, warnIfMissed: false);
      await tester.pump();
      expect(repository.upsertCalls, 1);

      completer.complete();
      await tester.pumpAndSettle();

      expect(savedAndClosed, isTrue);
      // Popped back to the screen that pushed DailyLogScreen.
      expect(find.text('open'), findsOneWidget);
    },
  );

  testWidgets(
    'on the snackbar branch (no Navigator to pop), _busy resets to false '
    'so the save button is usable again after completion',
    (tester) async {
      final completer = Completer<void>();
      final repository = _FakeDailyLogRepository(
        upsertFuture: () => completer.future,
      );

      // No MaterialPageRoute push here: this DailyLogScreen is the root of
      // the Navigator, so Navigator.of(context).canPop() is false and
      // _save() takes the snackbar branch instead of popping.
      await tester.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: DailyLogScreen(
              controller: DailyLogController(repository),
              flockId: const FlockId('flock-1'),
              currentLiveBirds: 100,
              date: DateTime.utc(2026, 1, 2),
              onSaved: () {},
            ),
          ),
        ),
      );

      await tester.pump();
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), '2');
      await tester.enterText(fields.at(1), '10');
      await tester.enterText(fields.at(2), '20');

      final saveButton = find.widgetWithText(FilledButton, AppStrings.save);
      await tester.tap(saveButton);
      await tester.pump();

      // Busy while the first save is in flight.
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      // Deliberately `pump()`, not `pumpAndSettle()`: the SnackBar this
      // branch shows carries a real multi-second auto-dismiss timer, and
      // settling it fully isn't needed to observe the `_busy` reset — a
      // single frame is enough for the completed future's continuation
      // (the `setState` that clears `_busy`) to run.
      completer.complete();
      await tester.pump();

      // Screen is still mounted (not disposed) and no longer busy: the
      // spinner is gone and a second save reaches the repository again.
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('ثبت شد'), findsOneWidget);
      expect(repository.upsertCalls, 1);

      await tester.tap(saveButton);
      await tester.pump();

      expect(repository.upsertCalls, 2);

      // Flush the SnackBar's pending auto-dismiss timer(s) so none remain
      // active when the test tears down.
      await tester.pumpAndSettle();
    },
  );
}

final class _FakeDailyLogRepository implements DailyLogRepository {
  _FakeDailyLogRepository({
    this.upsertFuture,
    this.existing,
    this.loadFails = false,
  });

  bool loadFails;

  final DailyLog? existing;

  final Future<void> Function()? upsertFuture;
  DailyLogDraft? saved;
  int upsertCalls = 0;

  @override
  Future<DailyLog?> forDate(FlockId flockId, DateTime date) async {
    if (loadFails) throw StateError('read failed');
    return existing;
  }

  @override
  Future<void> upsert(DailyLogDraft draft) async {
    saved = draft;
    upsertCalls++;
    if (upsertFuture != null) {
      await upsertFuture!();
    }
  }

  @override
  Stream<List<DailyLog>> watch(
    FlockId flockId, {
    DateTime? start,
    DateTime? end,
  }) => Stream.value(const []);
}

/// A fake that actually persists saved drafts as [DailyLog]s so
/// [DailyLogController.watchMetrics] can read them back — used to prove the
/// full field → draft → repository → controller → `calculateFlockMetrics`
/// chain, not just that the screen renders the field.
final class _RecordingDailyLogRepository implements DailyLogRepository {
  DailyLogDraft? saved;
  final _logs = <DailyLog>[];

  @override
  Future<DailyLog?> forDate(FlockId flockId, DateTime date) async => null;

  @override
  Future<void> upsert(DailyLogDraft draft) async {
    saved = draft;
    _logs.add(
      DailyLog(
        flockId: draft.flockId!,
        date: draft.date!,
        mortalityCount: draft.mortalityCount,
        feedKg: draft.feedKg,
        waterLiters: draft.waterLiters,
        temperatureCelsius: draft.temperatureCelsius,
        liveWeightGainKg: draft.liveWeightGainKg,
      ),
    );
  }

  @override
  Stream<List<DailyLog>> watch(
    FlockId flockId, {
    DateTime? start,
    DateTime? end,
  }) => Stream.value(List.unmodifiable(_logs));
}
