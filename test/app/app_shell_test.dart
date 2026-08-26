import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/features/daily_logs/application/daily_log_controller.dart';
import 'package:poultryfarm/features/daily_logs/data/daily_log_repository.dart';
import 'package:poultryfarm/features/daily_logs/domain/daily_log_models.dart';
import 'package:poultryfarm/features/dashboard/application/dashboard_controller.dart';
import 'package:poultryfarm/features/finance/data/finance_repository.dart';
import 'package:poultryfarm/features/finance/domain/finance_models.dart';
import 'package:poultryfarm/features/flocks/data/flock_repository.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';
import 'package:poultryfarm/features/schedules/data/schedule_repository.dart';
import 'package:poultryfarm/features/schedules/domain/schedule_models.dart';
import 'package:poultryfarm/features/reports/application/report_controller.dart';
import 'package:poultryfarm/app/app_shell.dart';

void main() {
  testWidgets('switches between dashboard and reports tabs', (tester) async {
    final dashboard = DashboardController(
      flockRepository: _FlockRepository(),
      dailyLogController: DailyLogController(_DailyLogRepository()),
      financeRepository: _FinanceRepository(),
      scheduleRepository: _ScheduleRepository(),
    );
    final reports = ReportController(
      flockRepository: _FlockRepository(),
      dailyLogRepository: _DailyLogRepository(),
      financeRepository: _FinanceRepository(),
    );

    await tester.pumpWidget(MaterialApp(
      home: AppShell(dashboardController: dashboard, reportController: reports),
    ));
    await tester.pump();

    expect(find.text('داشبورد'), findsNWidgets(2));
    expect(find.text('گزارش‌ها'), findsOneWidget);
    expect(find.text('هنوز گله‌ای ثبت نشده است'), findsOneWidget);

    await tester.tap(find.text('گزارش‌ها'));
    await tester.pump();

    expect(find.text('برای مشاهده گزارش، ابتدا یک گله ایجاد کنید.'), findsOneWidget);
  });
}

final class _FlockRepository implements FlockRepository {
  @override Future<Flock?> active() async => null;
  @override Future<Flock> create(FlockDraft draft) async => throw UnimplementedError();
  @override Future<void> complete(FlockCloseout closeout) async {}
  @override Future<List<Flock>> history() async => const [];
}
final class _DailyLogRepository implements DailyLogRepository {
  @override Future<DailyLog?> forDate(FlockId flockId, DateTime date) async => null;
  @override Future<void> upsert(DailyLogDraft draft) async {}
  @override Stream<List<DailyLog>> watch(FlockId flockId, {DateTime? start, DateTime? end}) => Stream.value(const []);
}
final class _FinanceRepository implements FinanceRepository {
  @override Future<void> save(FinancialEntryDraft draft) async {}
  @override Stream<FinanceSummary> watchSummary(FlockId flockId, {DateTime? start, DateTime? end}) => Stream.value(
        const FinanceSummary(totalExpenses: MoneyRial(0), totalIncome: MoneyRial(0)),
      );
}
final class _ScheduleRepository implements ScheduleRepository {
  @override Future<ScheduleItem> save(ScheduleDraft draft) async => throw UnimplementedError();
  @override Stream<List<ScheduleItem>> watchActive(FlockId flockId) => Stream.value(const []);
  @override Future<void> complete(ScheduleItemId id) async {}
  @override Future<void> cancel(ScheduleItemId id) async {}
}
