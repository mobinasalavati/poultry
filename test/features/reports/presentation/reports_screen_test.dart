import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app_strings.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/features/daily_logs/data/daily_log_repository.dart';
import 'package:poultryfarm/features/daily_logs/domain/daily_log_models.dart';
import 'package:poultryfarm/features/finance/data/finance_repository.dart';
import 'package:poultryfarm/features/finance/domain/finance_models.dart';
import 'package:poultryfarm/features/flocks/data/flock_repository.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';
import 'package:poultryfarm/features/reports/application/report_controller.dart';
import 'package:poultryfarm/features/reports/domain/report_models.dart';
import 'package:poultryfarm/features/reports/presentation/reports_screen.dart';

void main() {
  testWidgets('shows an empty state without an active flock', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: ReportsScreen(
        controller: _controller(const ReportState()),
        currencyUnit: CurrencyUnit.toman,
      ),
    ));
    await tester.pump();

    expect(find.text('گزارش‌ها'), findsOneWidget);
    expect(find.text('برای مشاهده گزارش، ابتدا یک گله ایجاد کنید.'), findsOneWidget);
  });

  testWidgets('shows flock, daily, and financial report values', (tester) async {
    final flock = Flock(
      id: const FlockId('flock-1'),
      name: 'گله نمونه',
      initialBirds: 100,
      arrivalDate: DateTime.now(),
      status: FlockStatus.active,
    );
    final state = ReportState(
      flock: flock,
      dailyRecordCount: 2,
      totalMortality: 5,
      totalFeedKg: 22.5,
      totalWaterLiters: 38,
      financeSummary: const FinanceSummary(
        totalExpenses: MoneyRial(150),
        totalIncome: MoneyRial(400),
      ),
    );

    await tester.pumpWidget(MaterialApp(
      home: ReportsScreen(
        controller: _controller(state),
        currencyUnit: CurrencyUnit.toman,
      ),
    ));
    await tester.pump();
    await tester.pump();

    expect(find.textContaining('پرندگان اولیه: ۱۰۰'), findsOneWidget);
    expect(find.textContaining('پرندگان اولیه: ۱۰۰'), findsOneWidget);
    expect(find.textContaining('تلفات در دوره: ۵'), findsOneWidget);
    expect(find.textContaining('مصرف دان: ۲۲.۵ کیلوگرم'), findsOneWidget);
    expect(find.textContaining('مصرف آب: ۳۸.۰ لیتر'), findsOneWidget);
    expect(find.textContaining('درآمد: ۴۰ تومان'), findsOneWidget);
    expect(find.textContaining('هزینه: ۱۵ تومان'), findsOneWidget);

    // Money renders through formatMoney: Persian digits + the unit word, and
    // never the pre-plan ASCII form 'درآمد: 400 ...'.
    expect(find.textContaining('تومان'), findsWidgets);
    expect(find.textContaining('درآمد: 400'), findsNothing);
    expect(find.textContaining('درآمد: ۴۰۰'), findsNothing);

    // Raw-timestamp regression guard: no report value leaks a Gregorian
    // DateTime.toString() ('YYYY-MM-DD HH:MM:SS.000').
    expect(find.textContaining('00:00:00'), findsNothing);
    expect(find.textContaining('.000'), findsNothing);
  });

  testWidgets('custom-range button shows the default label, never a raw timestamp', (tester) async {
    // No active flock keeps the screen to just the period selector, the
    // custom-range button, and the empty-state sentence — none of which contain
    // an ASCII ':' — so a raw HH:MM:SS timestamp leak would stand out.
    await tester.pumpWidget(MaterialApp(
      home: ReportsScreen(
        controller: _controller(const ReportState()),
        currencyUnit: CurrencyUnit.toman,
      ),
    ));
    await tester.pump();
    await tester.pump();

    // Switch the period selector to 'بازه دلخواه' (custom). The period selector
    // is now a SegmentedButton (plan-010 task-10) whose segments are tappable
    // directly, without opening a menu first — unlike the old
    // DropdownButtonFormField, which needed a tap-to-open then tap-to-select
    // sequence. The five segments overflow the default test viewport width, so
    // the selector is wrapped in a horizontally scrollable container; the
    // 'بازه دلخواه' segment starts off-screen and must be scrolled into view
    // before it can be hit-tested. The Gregorian showDatePicker itself can't be
    // driven headlessly, but selecting the period is enough to render the
    // custom-range button in its unpicked state.
    await tester.ensureVisible(find.text('بازه دلخواه'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('بازه دلخواه'));
    await tester.pumpAndSettle();

    // With no range picked yet, the button shows the literal default label,
    // not a formatJalaliRange result and definitely not a raw DateTime string.
    expect(find.widgetWithText(OutlinedButton, 'انتخاب بازه'), findsOneWidget);
    expect(find.textContaining(':'), findsNothing);
    expect(find.textContaining('00:00:00'), findsNothing);
    expect(find.textContaining('.000'), findsNothing);
  });

  testWidgets('shows insufficient-data for FCR when weight-gain data is absent', (tester) async {
    final flock = Flock(
      id: const FlockId('flock-1'),
      name: 'گله نمونه',
      initialBirds: 100,
      arrivalDate: DateTime.now(),
      status: FlockStatus.active,
    );
    final state = ReportState(
      flock: flock,
      totalFeedKg: 500,
      financeSummary: const FinanceSummary(
        totalExpenses: MoneyRial(1000000),
        totalIncome: MoneyRial(0),
      ),
    );

    // No liveWeightGainKg on the underlying log, so the real controller's
    // fold (report_controller.dart) produces metrics.fcr == null — the
    // common, honest case (override #4: FCR needs a farmer-entered weight
    // sample that most daily logs won't carry).
    await tester.pumpWidget(MaterialApp(
      home: ReportsScreen(
        controller: _controller(state),
        currencyUnit: CurrencyUnit.toman,
      ),
    ));
    await tester.pump();
    await tester.pump();

    expect(
      find.textContaining(
        '${AppStrings.reportsFcrLabelPrefix}${AppStrings.insufficientData}',
      ),
      findsOneWidget,
    );
  });

  testWidgets('shows a real FCR number when weight-gain data is present', (tester) async {
    final flock = Flock(
      id: const FlockId('flock-1'),
      name: 'گله نمونه',
      initialBirds: 100,
      arrivalDate: DateTime.now(),
      status: FlockStatus.active,
    );
    final state = ReportState(
      flock: flock,
      totalFeedKg: 500,
      financeSummary: const FinanceSummary(
        totalExpenses: MoneyRial(1000000),
        totalIncome: MoneyRial(0),
      ),
    );

    // totalFeedKg 500 / liveWeightGainKg 200 == fcr 2.5.
    await tester.pumpWidget(MaterialApp(
      home: ReportsScreen(
        controller: _controller(state, liveWeightGainKg: 200),
        currencyUnit: CurrencyUnit.toman,
      ),
    ));
    await tester.pump();
    await tester.pump();

    expect(
      find.textContaining('${AppStrings.reportsFcrLabelPrefix}۲.۵'),
      findsOneWidget,
    );
    expect(
      find.textContaining(
        '${AppStrings.reportsFcrLabelPrefix}${AppStrings.insufficientData}',
      ),
      findsNothing,
    );
  });

  testWidgets('shows insufficient-data for both cost figures without a closeout', (tester) async {
    final flock = Flock(
      id: const FlockId('flock-1'),
      name: 'گله نمونه',
      initialBirds: 100,
      arrivalDate: DateTime.now(),
      status: FlockStatus.active,
    );
    final state = ReportState(
      flock: flock,
      financeSummary: const FinanceSummary(
        totalExpenses: MoneyRial(1000000),
        totalIncome: MoneyRial(0),
      ),
    );

    // The realistic "still active" case: the flock has no closeout yet, so
    // both cost figures must render the honest "insufficient data" string,
    // never a fabricated zero.
    await tester.pumpWidget(MaterialApp(
      home: ReportsScreen(
        controller: _controller(state),
        currencyUnit: CurrencyUnit.toman,
      ),
    ));
    await tester.pump();
    await tester.pump();
    // One more pump lets the nested FutureBuilder<FlockCloseout?> resolve.
    await tester.pump();

    expect(
      find.textContaining(
        '${AppStrings.reportsCostPerKgLabelPrefix}${AppStrings.insufficientData}',
      ),
      findsOneWidget,
    );
    expect(
      find.textContaining(
        '${AppStrings.reportsCostPerBirdLabelPrefix}${AppStrings.insufficientData}',
      ),
      findsOneWidget,
    );
  });

  testWidgets('shows real cost-per-kg and cost-per-bird once a closeout exists', (tester) async {
    final flock = Flock(
      id: const FlockId('flock-1'),
      name: 'گله نمونه',
      initialBirds: 100,
      arrivalDate: DateTime.now(),
      status: FlockStatus.completed,
    );
    final state = ReportState(
      flock: flock,
      financeSummary: const FinanceSummary(
        totalExpenses: MoneyRial(1000000),
        totalIncome: MoneyRial(0),
      ),
    );

    // costPerKg = 1,000,000 / 500 == 2,000 rial/kg == ۲۰۰ تومان.
    // costPerBird = 1,000,000 / 250 == 4,000 rial/bird == ۴۰۰ تومان.
    await tester.pumpWidget(MaterialApp(
      home: ReportsScreen(
        controller: _controller(
          state,
          closeout: FlockCloseout(
            flockId: flock.id,
            closedAt: DateTime.now(),
            soldBirds: 250,
            soldKg: 500,
          ),
        ),
        currencyUnit: CurrencyUnit.toman,
      ),
    ));
    await tester.pump();
    await tester.pump();
    // One more pump lets the nested FutureBuilder<FlockCloseout?> resolve.
    await tester.pump();

    expect(
      find.textContaining('${AppStrings.reportsCostPerKgLabelPrefix}۲۰۰ تومان'),
      findsOneWidget,
    );
    expect(
      find.textContaining('${AppStrings.reportsCostPerBirdLabelPrefix}۴۰۰ تومان'),
      findsOneWidget,
    );
    expect(
      find.textContaining(
        '${AppStrings.reportsCostPerKgLabelPrefix}${AppStrings.insufficientData}',
      ),
      findsNothing,
    );
    expect(
      find.textContaining(
        '${AppStrings.reportsCostPerBirdLabelPrefix}${AppStrings.insufficientData}',
      ),
      findsNothing,
    );
  });
}

ReportController _controller(
  ReportState state, {
  FlockCloseout? closeout,
  double? liveWeightGainKg,
}) =>
    ReportController(
      flockRepository: _FlockRepository(state.flock, closeout: closeout),
      dailyLogRepository: _DailyLogRepository(
        state.flock == null
            ? const []
            : [
                DailyLog(
                  flockId: state.flock!.id,
                  date: DateTime.now(),
                  mortalityCount: state.totalMortality,
                  feedKg: state.totalFeedKg,
                  waterLiters: state.totalWaterLiters,
                  liveWeightGainKg: liveWeightGainKg,
                ),
              ],
      ),
      financeRepository: _FinanceRepository(state.financeSummary),
    );

final class _FlockRepository implements FlockRepository {
  _FlockRepository(this.flock, {this.closeout});
  final Flock? flock;
  final FlockCloseout? closeout;
  @override Future<Flock?> active() async => flock;
  @override Future<Flock> create(FlockDraft draft) async => flock!;
  @override Future<void> complete(FlockCloseout closeout) async {}
  @override Future<List<Flock>> history() async => flock == null ? const [] : [flock!];
  @override Future<FlockCloseout?> closeoutFor(FlockId flockId) async => closeout;
}

final class _DailyLogRepository implements DailyLogRepository {
  _DailyLogRepository(this.logs);
  final List<DailyLog> logs;
  @override Future<DailyLog?> forDate(FlockId flockId, DateTime date) async => null;
  @override Future<void> upsert(DailyLogDraft draft) async {}
  @override Stream<List<DailyLog>> watch(FlockId flockId, {DateTime? start, DateTime? end}) => Stream.value(logs);
}

final class _FinanceRepository implements FinanceRepository {
  _FinanceRepository(this.summary);
  final FinanceSummary? summary;
  @override Future<void> save(FinancialEntryDraft draft) async {}
  @override Stream<FinanceSummary> watchSummary(FlockId flockId, {DateTime? start, DateTime? end}) => Stream.value(
        summary ?? const FinanceSummary(totalExpenses: MoneyRial(0), totalIncome: MoneyRial(0)),
      );
  @override Stream<List<FinancialEntry>> watchEntries(FlockId flockId) => Stream.value(const []);
  @override Future<void> delete(String id) async {}
}
