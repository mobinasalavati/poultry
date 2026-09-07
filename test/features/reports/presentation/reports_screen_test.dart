import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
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
}

ReportController _controller(ReportState state) => ReportController(
      flockRepository: _FlockRepository(state.flock),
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
                ),
              ],
      ),
      financeRepository: _FinanceRepository(state.financeSummary),
    );

final class _FlockRepository implements FlockRepository {
  _FlockRepository(this.flock);
  final Flock? flock;
  @override Future<Flock?> active() async => flock;
  @override Future<Flock> create(FlockDraft draft) async => flock!;
  @override Future<void> complete(FlockCloseout closeout) async {}
  @override Future<List<Flock>> history() async => flock == null ? const [] : [flock!];
  @override Future<FlockCloseout?> closeoutFor(FlockId flockId) async => null;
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
