import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app_strings.dart';
import 'package:poultryfarm/core/backup/backup_crypto.dart';
import 'package:poultryfarm/core/backup/backup_service.dart';
import 'package:poultryfarm/core/messages.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/core/security/pin_service.dart';
import 'package:poultryfarm/features/authentication/application/auth_controller.dart';
import 'package:poultryfarm/features/backup/application/backup_controller.dart';
import 'package:poultryfarm/features/daily_logs/application/daily_log_controller.dart';
import 'package:poultryfarm/features/daily_logs/data/daily_log_repository.dart';
import 'package:poultryfarm/features/daily_logs/domain/daily_log_models.dart';
import 'package:poultryfarm/core/notifications/notification_scheduler.dart';
import 'package:poultryfarm/features/dashboard/application/dashboard_controller.dart';
import 'package:poultryfarm/features/dashboard/presentation/dashboard_screen.dart';
import 'package:poultryfarm/features/finance/data/finance_repository.dart';
import 'package:poultryfarm/features/finance/domain/finance_models.dart';
import 'package:poultryfarm/features/flocks/data/flock_repository.dart';
import 'package:poultryfarm/features/farms/domain/farm_models.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';
import 'package:poultryfarm/features/flocks/presentation/flock_closeout_screen.dart';
import 'package:poultryfarm/features/schedules/application/schedule_controller.dart';
import 'package:poultryfarm/features/schedules/data/schedule_repository.dart';
import 'package:poultryfarm/features/schedules/domain/schedule_models.dart';
import 'package:poultryfarm/features/schedules/presentation/schedules_screen.dart';

import '../../support/fakes.dart';
import '../../support/farm_fakes.dart';

// Inert scaffolding: none of these tests exercise backup behavior, so a
// no-op BackupController is enough — see task-3 brief.
BackupController _buildBackupController() => BackupController(
  service: BackupService(
    crypto: BackupCrypto(),
    exportData: () async => <String, Object?>{},
    replaceData: (_) async {},
    verifyPin: (_) async => false,
  ),
);

// Real AuthController over local fakes — only satisfies DashboardScreen's
// now-required parameter; these tests don't exercise the change-PIN flow.
AuthController _buildAuthController() => AuthController(
  keyStore: FakeKeyStore(),
  pinService: PinService(),
  biometricService: FakeBiometricService(),
);

void main() {
  testWidgets('home labels a loss explicitly without a minus sign', (
    tester,
  ) async {
    final flock = Flock(
      farmId: const FarmId('farm-1'),
      id: const FlockId('loss'),
      name: 'گله',
      initialBirds: 100,
      arrivalDate: DateTime(2026, 1, 1),
      status: FlockStatus.active,
    );
    final controller = DashboardController(
      stockRepository: FakeStockRepository(),
      salesRepository: FakeSalesRepository(),
      counterpartyRepository: FakeCounterpartyRepository(),
      settlementRepository: FakeSettlementRepository(),
      flockRepository: _FakeFlockRepository(flock),
      dailyLogController: DailyLogController(_FakeDailyLogRepository()),
      financeRepository: _FakeFinanceRepository(
        summary: const FinanceSummary(
          totalExpenses: MoneyRial(10000),
          totalIncome: MoneyRial(0),
        ),
      ),
      scheduleRepository: _FakeScheduleRepository(flock.id),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: DashboardScreen(farmController: fakeFarmController(), selection: fakeSelection(), farmName: 'مرغداری آزمون', farmId: const FarmId('farm-1'), 
          controller: controller,
          backupController: _buildBackupController(),
          authController: _buildAuthController(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('زیان: ۱,۰۰۰ تومان'), findsOneWidget);
    expect(find.textContaining('-۱,۰۰۰'), findsNothing);
    expect(find.textContaining('سود: ۱,۰۰۰'), findsNothing);
  });

  testWidgets('offers first flock creation when dashboard is empty', (
    tester,
  ) async {
    final controller = DashboardController(
      stockRepository: FakeStockRepository(),
      salesRepository: FakeSalesRepository(),
      counterpartyRepository: FakeCounterpartyRepository(),
      settlementRepository: FakeSettlementRepository(),
      flockRepository: _FakeFlockRepository(null),
      dailyLogController: DailyLogController(_FakeDailyLogRepository()),
      financeRepository: _FakeFinanceRepository(),
      scheduleRepository: _FakeScheduleRepository(const FlockId('flock-1')),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: DashboardScreen(farmController: fakeFarmController(), selection: fakeSelection(), farmName: 'مرغداری آزمون', farmId: const FarmId('farm-1'), 
          controller: controller,
          backupController: _buildBackupController(),
          authController: _buildAuthController(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('هنوز گله‌ای ثبت نشده است'), findsOneWidget);
    expect(find.text('ایجاد اولین گله'), findsOneWidget);
  });

  testWidgets('shows account access and workflow actions for an active flock', (
    tester,
  ) async {
    final flock = Flock(
      farmId: const FarmId('farm-1'),
      id: const FlockId('flock-1'),
      name: 'گله',
      initialBirds: 100,
      arrivalDate: DateTime.utc(2026, 1, 1),
      status: FlockStatus.active,
    );
    final controller = DashboardController(
      stockRepository: FakeStockRepository(),
      salesRepository: FakeSalesRepository(),
      counterpartyRepository: FakeCounterpartyRepository(),
      settlementRepository: FakeSettlementRepository(),
      flockRepository: _FakeFlockRepository(flock),
      dailyLogController: DailyLogController(_FakeDailyLogRepository()),
      financeRepository: _FakeFinanceRepository(),
      scheduleRepository: _FakeScheduleRepository(flock.id),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: DashboardScreen(farmController: fakeFarmController(), selection: fakeSelection(), farmId: const FarmId('farm-1'), 
          controller: controller,
          backupController: _buildBackupController(),
          authController: _buildAuthController(),
          farmName: 'مزرعه نمونه',
          currencyUnit: CurrencyUnit.toman,
          biometricEnabled: false,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.byTooltip('حساب مزرعه'), findsOneWidget);
    // Daily entry is now active rather than marked as coming soon.
    expect(find.text('ثبت روزانه (به‌زودی)'), findsNothing);
    expect(find.text('ثبت روزانه'), findsOneWidget);
    expect(find.text('مالی'), findsOneWidget);
    expect(find.text('تاریخچه گله‌ها'), findsOneWidget);
  });

  testWidgets('the home card offers ending the cycle', (tester) async {
    tester.view.physicalSize = const Size(1000, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final flock = Flock(
      farmId: const FarmId('farm-1'),
      id: const FlockId('flock-1'),
      name: 'گله',
      initialBirds: 100,
      arrivalDate: DateTime.utc(2026, 1, 1),
      status: FlockStatus.active,
    );
    final controller = DashboardController(
      stockRepository: FakeStockRepository(),
      salesRepository: FakeSalesRepository(),
      counterpartyRepository: FakeCounterpartyRepository(),
      settlementRepository: FakeSettlementRepository(),
      flockRepository: _FakeFlockRepository(flock),
      dailyLogController: DailyLogController(_FakeDailyLogRepository()),
      financeRepository: _FakeFinanceRepository(),
      scheduleRepository: _FakeScheduleRepository(flock.id),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: DashboardScreen(
          farmController: fakeFarmController(),
          selection: fakeSelection(),
          farmId: const FarmId('farm-1'),
          controller: controller,
          backupController: _buildBackupController(),
          authController: _buildAuthController(),
          farmName: 'مزرعه نمونه',
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    await tester.tap(find.text(AppStrings.dashboardCloseCycleAction));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    final screen = tester.widget<FlockCloseoutScreen>(
      find.byType(FlockCloseoutScreen),
    );
    expect(screen.flock, flock);
  });

  testWidgets('shows active flock metrics and pending reminder', (
    tester,
  ) async {
    final flock = Flock(
      farmId: const FarmId('farm-1'),
      id: const FlockId('flock-1'),
      name: 'گله',
      initialBirds: 100,
      arrivalDate: DateTime.utc(2026, 1, 1),
      status: FlockStatus.active,
    );
    final controller = DashboardController(
      stockRepository: FakeStockRepository(),
      salesRepository: FakeSalesRepository(),
      counterpartyRepository: FakeCounterpartyRepository(),
      settlementRepository: FakeSettlementRepository(),
      flockRepository: _FakeFlockRepository(flock),
      dailyLogController: DailyLogController(_FakeDailyLogRepository()),
      financeRepository: _FakeProfitFinanceRepository(),
      scheduleRepository: _FakeScheduleRepository(flock.id),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: DashboardScreen(farmController: fakeFarmController(), selection: fakeSelection(), farmName: 'مرغداری آزمون', farmId: const FarmId('farm-1'), 
          controller: controller,
          backupController: _buildBackupController(),
          authController: _buildAuthController(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('گله'), findsOneWidget);
    expect(find.textContaining('پرندگان زنده'), findsOneWidget);
    expect(find.text('واکسن'), findsOneWidget);

    // Counts render through toPersianDigits: the flock's initialBirds of 100
    // shows as '۱۰۰', not the ASCII '100'.
    expect(find.textContaining('پرندگان اولیه: ۱۰۰'), findsOneWidget);
    expect(find.textContaining('پرندگان اولیه: 100'), findsNothing);

    // Money renders through formatMoney: Persian digits, a ',' thousands
    // separator and the unit word, never the pre-plan ASCII "سود: 0 ریال" form.
    // The fake finance summary is 5,000,000 ریال income / 0 expenses and the
    // default currencyUnit is تومان, so the ÷10 conversion + grouping yields
    // 'سود: ۵۰۰,۰۰۰ تومان'.
    // The "خلاصه مالی" card is the last item in a lazy ListView, so scroll it in.
    await tester.scrollUntilVisible(
      find.text('سود: ۵۰۰,۰۰۰ تومان'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('تومان'), findsWidgets);
    expect(find.text('سود: ۵۰۰,۰۰۰ تومان'), findsOneWidget);
    expect(find.textContaining('سود: 500000 تومان'), findsNothing);
    expect(find.textContaining('سود: 0 ریال'), findsNothing);
    expect(find.textContaining('سود: ۵۰۰,۰۰۰ ریال'), findsNothing);
  });

  testWidgets('editing the arrival date updates the active flock', (
    tester,
  ) async {
    final flock = Flock(
      farmId: const FarmId('farm-1'),
      id: const FlockId('flock-1'),
      name: 'گله',
      initialBirds: 100,
      arrivalDate: DateTime.utc(2026, 1, 1),
      status: FlockStatus.active,
    );
    final flockRepository = _FakeFlockRepository(flock);
    final controller = DashboardController(
      stockRepository: FakeStockRepository(),
      salesRepository: FakeSalesRepository(),
      counterpartyRepository: FakeCounterpartyRepository(),
      settlementRepository: FakeSettlementRepository(),
      flockRepository: flockRepository,
      dailyLogController: DailyLogController(_FakeDailyLogRepository()),
      financeRepository: _FakeFinanceRepository(),
      scheduleRepository: _FakeScheduleRepository(flock.id),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: DashboardScreen(farmController: fakeFarmController(), selection: fakeSelection(), farmName: 'مرغداری آزمون', farmId: const FarmId('farm-1'), 
          controller: controller,
          backupController: _buildBackupController(),
          authController: _buildAuthController(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.textContaining('تاریخ ورود جوجه:'), findsOneWidget);
    expect(find.byTooltip('ویرایش تاریخ ورود'), findsOneWidget);

    await tester.ensureVisible(find.byTooltip('ویرایش تاریخ ورود'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('ویرایش تاریخ ورود'));
    await tester.pumpAndSettle();

    // The custom Jalali calendar dialog confirms on day-cell tap. Picking
    // the already-selected day (flock.arrivalDate) is enough to prove the
    // edit flow wires through to the repository.
    await tester.tap(find.text('۱').first);
    await tester.pumpAndSettle();

    expect(flockRepository.updatedArrivalDateFlockId, flock.id);
    expect(flockRepository.updatedArrivalDate, isNotNull);
  });

  testWidgets('editing the initial bird count updates the active flock', (
    tester,
  ) async {
    final flock = Flock(
      farmId: const FarmId('farm-1'),
      id: const FlockId('flock-1'),
      name: 'گله',
      initialBirds: 100,
      arrivalDate: DateTime.utc(2026, 1, 1),
      status: FlockStatus.active,
    );
    final flockRepository = _FakeFlockRepository(flock);
    final controller = DashboardController(
      stockRepository: FakeStockRepository(),
      salesRepository: FakeSalesRepository(),
      counterpartyRepository: FakeCounterpartyRepository(),
      settlementRepository: FakeSettlementRepository(),
      flockRepository: flockRepository,
      dailyLogController: DailyLogController(_FakeDailyLogRepository()),
      financeRepository: _FakeFinanceRepository(),
      scheduleRepository: _FakeScheduleRepository(flock.id),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: DashboardScreen(farmController: fakeFarmController(), selection: fakeSelection(), farmName: 'مرغداری آزمون', farmId: const FarmId('farm-1'), 
          controller: controller,
          backupController: _buildBackupController(),
          authController: _buildAuthController(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.byTooltip('ویرایش تعداد جوجه'), findsOneWidget);

    await tester.ensureVisible(find.byTooltip('ویرایش تعداد جوجه'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('ویرایش تعداد جوجه'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).last, '150');
    await tester.tap(find.text('ذخیره'));
    await tester.pumpAndSettle();

    expect(flockRepository.updatedInitialBirdsFlockId, flock.id);
    expect(flockRepository.updatedInitialBirds, 150);
  });

  testWidgets('a rejected initial-birds correction shows the message and '
      'does not crash', (tester) async {
    final flock = Flock(
      farmId: const FarmId('farm-1'),
      id: const FlockId('flock-1'),
      name: 'گله',
      initialBirds: 100,
      arrivalDate: DateTime.utc(2026, 1, 1),
      status: FlockStatus.active,
    );
    final flockRepository = _FakeFlockRepository(flock)
      ..updateInitialBirdsError = StateError(CoreMessages.errorStockNegative);
    final controller = DashboardController(
      stockRepository: FakeStockRepository(),
      salesRepository: FakeSalesRepository(),
      counterpartyRepository: FakeCounterpartyRepository(),
      settlementRepository: FakeSettlementRepository(),
      flockRepository: flockRepository,
      dailyLogController: DailyLogController(_FakeDailyLogRepository()),
      financeRepository: _FakeFinanceRepository(),
      scheduleRepository: _FakeScheduleRepository(flock.id),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: DashboardScreen(
          farmController: fakeFarmController(),
          selection: fakeSelection(),
          farmName: 'مرغداری آزمون',
          farmId: const FarmId('farm-1'),
          controller: controller,
          backupController: _buildBackupController(),
          authController: _buildAuthController(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    await tester.ensureVisible(find.byTooltip('ویرایش تعداد جوجه'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('ویرایش تعداد جوجه'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '10');
    await tester.tap(find.text('ذخیره'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text(CoreMessages.errorStockNegative), findsOneWidget);
  });

  testWidgets(
    'tapping «انجام شد» on a reminder completes it via the schedule controller',
    (tester) async {
      // The dashboard's sections all live in one non-lazy Column inside the
      // ListView, so every row is in the tree from the first frame but the
      // reminder row sits below the default 800x600 test surface. Enlarge the
      // surface so it is on-screen and tappable without scrolling.
      tester.view.physicalSize = const Size(1000, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final flock = Flock(
        farmId: const FarmId('farm-1'),
        id: const FlockId('flock-1'),
        name: 'گله',
        initialBirds: 100,
        arrivalDate: DateTime.utc(2026, 1, 1),
        status: FlockStatus.active,
      );
      final scheduleRepository = _FakeScheduleRepository(flock.id);
      final controller = DashboardController(
      stockRepository: FakeStockRepository(),
      salesRepository: FakeSalesRepository(),
      counterpartyRepository: FakeCounterpartyRepository(),
      settlementRepository: FakeSettlementRepository(),
        flockRepository: _FakeFlockRepository(flock),
        dailyLogController: DailyLogController(_FakeDailyLogRepository()),
        financeRepository: _FakeFinanceRepository(),
        scheduleRepository: scheduleRepository,
        scheduleController: ScheduleController(
          repository: scheduleRepository,
          scheduler: NotificationScheduler(_FakeNotificationService()),
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: DashboardScreen(farmController: fakeFarmController(), selection: fakeSelection(), farmName: 'مرغداری آزمون', farmId: const FarmId('farm-1'), 
            controller: controller,
            backupController: _buildBackupController(),
            authController: _buildAuthController(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      await tester.tap(find.text('انجام شد'));
      await tester.pump();
      await tester.pump();

      expect(
        scheduleRepository.completedIds,
        contains(const ScheduleItemId('schedule-1')),
      );
    },
  );

  testWidgets('the «همه یادآوری‌ها» link opens the schedules screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final flock = Flock(
      farmId: const FarmId('farm-1'),
      id: const FlockId('flock-1'),
      name: 'گله',
      initialBirds: 100,
      arrivalDate: DateTime.utc(2026, 1, 1),
      status: FlockStatus.active,
    );
    final scheduleRepository = _FakeScheduleRepository(flock.id);
    final controller = DashboardController(
      stockRepository: FakeStockRepository(),
      salesRepository: FakeSalesRepository(),
      counterpartyRepository: FakeCounterpartyRepository(),
      settlementRepository: FakeSettlementRepository(),
      flockRepository: _FakeFlockRepository(flock),
      dailyLogController: DailyLogController(_FakeDailyLogRepository()),
      financeRepository: _FakeFinanceRepository(),
      scheduleRepository: scheduleRepository,
      scheduleController: ScheduleController(
        repository: scheduleRepository,
        scheduler: NotificationScheduler(_FakeNotificationService()),
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: DashboardScreen(farmController: fakeFarmController(), selection: fakeSelection(), farmName: 'مرغداری آزمون', farmId: const FarmId('farm-1'), 
          controller: controller,
          backupController: _buildBackupController(),
          authController: _buildAuthController(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    await tester.tap(find.text('همه یادآوری‌ها'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(SchedulesScreen), findsOneWidget);
    // SchedulesScreen's AppBar title (AppStrings.schedulesTitle).
    expect(find.text('برنامه‌ها و یادآوری‌ها'), findsOneWidget);
  });

  testWidgets(
    'the reminders section and its link render with no urgent items',
    (tester) async {
      final flock = Flock(
        farmId: const FarmId('farm-1'),
        id: const FlockId('flock-1'),
        name: 'گله',
        initialBirds: 100,
        arrivalDate: DateTime.utc(2026, 1, 1),
        status: FlockStatus.active,
      );
      final scheduleRepository = _FakeScheduleRepository(
        flock.id,
        items: const [],
      );
      final controller = DashboardController(
      stockRepository: FakeStockRepository(),
      salesRepository: FakeSalesRepository(),
      counterpartyRepository: FakeCounterpartyRepository(),
      settlementRepository: FakeSettlementRepository(),
        flockRepository: _FakeFlockRepository(flock),
        dailyLogController: DailyLogController(_FakeDailyLogRepository()),
        financeRepository: _FakeFinanceRepository(),
        scheduleRepository: scheduleRepository,
        scheduleController: ScheduleController(
          repository: scheduleRepository,
          scheduler: NotificationScheduler(_FakeNotificationService()),
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: DashboardScreen(farmController: fakeFarmController(), selection: fakeSelection(), farmName: 'مرغداری آزمون', farmId: const FarmId('farm-1'), 
            controller: controller,
            backupController: _buildBackupController(),
            authController: _buildAuthController(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(find.text('همه یادآوری‌ها'), findsOneWidget);
      expect(find.text('یادآوری فعالی وجود ندارد'), findsOneWidget);
      expect(find.text('انجام شد'), findsNothing);
    },
  );

  group('counterparties entry', () {
    Future<void> pumpDashboard(
      WidgetTester tester, {
      double scale = 1,
    }) async {
      final controller = DashboardController(
        stockRepository: FakeStockRepository(),
        salesRepository: FakeSalesRepository(),
        counterpartyRepository: FakeCounterpartyRepository(),
        settlementRepository: FakeSettlementRepository(),
        flockRepository: _FakeFlockRepository(null),
        dailyLogController: DailyLogController(_FakeDailyLogRepository()),
        financeRepository: _FakeFinanceRepository(),
        scheduleRepository: _FakeScheduleRepository(const FlockId('flock-1')),
      );
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(scale)),
            child: Directionality(
              textDirection: TextDirection.rtl,
              child: child!,
            ),
          ),
          home: DashboardScreen(
            farmController: fakeFarmController(),
            selection: fakeSelection(),
            farmId: const FarmId('farm-1'),
            controller: controller,
            backupController: _buildBackupController(),
            authController: _buildAuthController(),
            farmName: 'مزرعه نمونه',
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }

    testWidgets('the dashboard app bar offers the counterparties screen', (
      tester,
    ) async {
      await pumpDashboard(tester);

      await tester.tap(find.byTooltip(AppStrings.dashboardCounterpartiesTooltip));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.counterpartyListTitle), findsOneWidget);
      expect(find.text(AppStrings.counterpartyEmpty), findsOneWidget);
    });

    testWidgets('the dashboard app bar still fits at width 360, scale 1.5 '
        'with the new action', (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await pumpDashboard(tester, scale: 1.5);

      expect(tester.takeException(), isNull);
      expect(
        find.byTooltip(AppStrings.dashboardCounterpartiesTooltip),
        findsOneWidget,
      );
    });
  });
}

final class _FakeFlockRepository implements FlockRepository {
  @override
  Future<Flock?> byId(FlockId id) async =>
      (await historyFor(const FarmId('farm-1'))).where((flock) => flock.id == id).firstOrNull;
  @override
  Stream<Flock?> watchById(FlockId id) => Stream.fromFuture(byId(id));
  _FakeFlockRepository(this.flock);

  final Flock? flock;

  @override
  Future<Flock?> activeFor(FarmId farmId) async => flock;

  @override
  Stream<Flock?> watchActiveFor(FarmId farmId) => Stream.value(flock);

  @override
  Future<Flock> create(FlockDraft draft) async => flock ?? _defaultFlock;

  @override
  Future<void> complete(FlockId flockId, DateTime closedAt) async {}
  @override
  Future<CloseoutPreview> closeoutPreview(FlockId flockId) async =>
      throw UnimplementedError();

  FlockId? updatedArrivalDateFlockId;
  DateTime? updatedArrivalDate;

  @override
  Future<void> updateArrivalDate(FlockId flockId, DateTime arrivalDate) async {
    updatedArrivalDateFlockId = flockId;
    updatedArrivalDate = arrivalDate;
  }

  FlockId? updatedInitialBirdsFlockId;
  int? updatedInitialBirds;
  Object? updateInitialBirdsError;

  @override
  Future<void> updateInitialBirds(FlockId flockId, int initialBirds) async {
    final error = updateInitialBirdsError;
    if (error != null) throw error;
    updatedInitialBirdsFlockId = flockId;
    updatedInitialBirds = initialBirds;
  }

  @override
  Future<List<Flock>> historyFor(FarmId farmId) async => flock == null ? const [] : [flock!];

  @override
  Future<FlockCloseout?> closeoutFor(FlockId flockId) async => null;

  Flock get _defaultFlock => Flock(
    farmId: const FarmId('farm-1'),
    id: const FlockId('flock-created'),
    name: 'گله جدید',
    initialBirds: 100,
    arrivalDate: DateTime.utc(2026, 1, 1),
    status: FlockStatus.active,
  );
}

final class _FakeDailyLogRepository implements DailyLogRepository {
  @override
  Future<DailyLog?> forDate(FlockId flockId, DateTime date) async => null;

  @override
  Future<void> upsert(DailyLogDraft draft) async {}

  @override
  Stream<List<DailyLog>> watch(
    FlockId flockId, {
    DateTime? start,
    DateTime? end,
  }) => Stream.value(const []);
}

final class _FakeFinanceRepository implements FinanceRepository {
  _FakeFinanceRepository({
    this.summary = const FinanceSummary(
      totalExpenses: MoneyRial(0),
      totalIncome: MoneyRial(0),
    ),
  });
  final FinanceSummary summary;
  @override
  Future<void> save(FinancialEntryDraft draft) async {}

  @override
  Future<void> saveAll(List<FinancialEntryDraft> drafts) async {}

  @override
  Future<void> update(String id, FinancialEntryDraft draft) async {}

  @override
  Stream<FinanceSummary> watchSummary(
    FlockId flockId, {
    DateTime? start,
    DateTime? end,
  }) => Stream.value(summary);

  @override
  Stream<List<FinancialEntry>> watchEntries(FlockId flockId) =>
      Stream.value(const []);

  @override
  Future<void> delete(String id) async {}
}

final class _FakeProfitFinanceRepository implements FinanceRepository {
  @override
  Future<void> save(FinancialEntryDraft draft) async {}

  @override
  Future<void> saveAll(List<FinancialEntryDraft> drafts) async {}

  @override
  Future<void> update(String id, FinancialEntryDraft draft) async {}

  @override
  Stream<FinanceSummary> watchSummary(
    FlockId flockId, {
    DateTime? start,
    DateTime? end,
  }) => Stream.value(
    const FinanceSummary(
      totalExpenses: MoneyRial(0),
      totalIncome: MoneyRial(5000000),
    ),
  );

  @override
  Stream<List<FinancialEntry>> watchEntries(FlockId flockId) =>
      Stream.value(const []);

  @override
  Future<void> delete(String id) async {}
}

final class _FakeScheduleRepository implements ScheduleRepository {
  _FakeScheduleRepository(this.flockId, {List<ScheduleItem>? items})
    : _items =
          items ??
          [
            ScheduleItem(
              id: const ScheduleItemId('schedule-1'),
              flockId: flockId,
              kind: ScheduleKind.medication,
              title: 'واکسن',
              scheduledAt: DateTime.utc(2026, 1, 3),
              status: ScheduleStatus.pending,
            ),
          ];

  final FlockId flockId;
  final List<ScheduleItem> _items;

  /// Records every id passed to [complete] so a widget test can assert that a
  /// dashboard `انجام شد` tap reached `ScheduleController.complete`.
  final completedIds = <ScheduleItemId>[];

  @override
  Future<ScheduleItem> save(ScheduleDraft draft) async => ScheduleItem(
    id: const ScheduleItemId('schedule-1'),
    flockId: flockId,
    kind: ScheduleKind.medication,
    title: 'واکسن',
    scheduledAt: DateTime.utc(2026, 1, 3),
    status: ScheduleStatus.pending,
  );

  @override
  Stream<List<ScheduleItem>> watchActive(FlockId flockId) =>
      Stream.value(List.unmodifiable(_items));

  @override
  Future<void> complete(ScheduleItemId id) async => completedIds.add(id);

  @override
  Future<void> cancel(ScheduleItemId id) async {}
}

final class _FakeNotificationService implements NotificationService {
  @override
  Future<void> cancel(int id) async {}

  @override
  Future<void> schedule({
    required int id,
    required String title,
    required DateTime scheduledAt,
  }) async {}
}
