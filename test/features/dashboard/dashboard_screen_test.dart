import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/backup/backup_crypto.dart';
import 'package:poultryfarm/core/backup/backup_service.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/core/security/biometric_service.dart';
import 'package:poultryfarm/core/security/key_store.dart';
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
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';
import 'package:poultryfarm/features/schedules/application/schedule_controller.dart';
import 'package:poultryfarm/features/schedules/data/schedule_repository.dart';
import 'package:poultryfarm/features/schedules/domain/schedule_models.dart';
import 'package:poultryfarm/features/schedules/presentation/schedules_screen.dart';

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
      keyStore: _FakeKeyStore(),
      pinService: PinService(),
      biometricService: _FakeBiometricService(),
    );

void main() {
  testWidgets('offers first flock creation when dashboard is empty', (tester) async {
    final controller = DashboardController(
      flockRepository: _FakeFlockRepository(null),
      dailyLogController: DailyLogController(_FakeDailyLogRepository()),
      financeRepository: _FakeFinanceRepository(),
      scheduleRepository: _FakeScheduleRepository(const FlockId('flock-1')),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: DashboardScreen(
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

  testWidgets('shows account access and workflow actions for an active flock', (tester) async {
    final flock = Flock(
      id: const FlockId('flock-1'),
      name: 'گله',
      initialBirds: 100,
      arrivalDate: DateTime.utc(2026, 1, 1),
      status: FlockStatus.active,
    );
    final controller = DashboardController(
      flockRepository: _FakeFlockRepository(flock),
      dailyLogController: DailyLogController(_FakeDailyLogRepository()),
      financeRepository: _FakeFinanceRepository(),
      scheduleRepository: _FakeScheduleRepository(flock.id),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: DashboardScreen(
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
    expect(find.text('ثبت روزانه'), findsOneWidget);
    expect(find.text('مالی'), findsOneWidget);
    expect(find.text('تاریخچه گله‌ها'), findsOneWidget);
  });

  testWidgets('shows active flock metrics and pending reminder', (tester) async {
    final flock = Flock(
      id: const FlockId('flock-1'),
      name: 'گله',
      initialBirds: 100,
      arrivalDate: DateTime.utc(2026, 1, 1),
      status: FlockStatus.active,
    );
    final controller = DashboardController(
      flockRepository: _FakeFlockRepository(flock),
      dailyLogController: DailyLogController(_FakeDailyLogRepository()),
      financeRepository: _FakeProfitFinanceRepository(),
      scheduleRepository: _FakeScheduleRepository(flock.id),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: DashboardScreen(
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

    // Money renders through formatMoney: Persian digits, a '٬' thousands
    // separator and the unit word, never the pre-plan ASCII "سود: 0 ریال" form.
    // The fake finance summary is 5٬000٬000 ریال income / 0 expenses and the
    // default currencyUnit is تومان, so the ÷10 conversion + grouping yields
    // 'سود: ۵۰۰٬۰۰۰ تومان'.
    // The "خلاصه مالی" card is the last item in a lazy ListView, so scroll it in.
    await tester.scrollUntilVisible(
      find.text('سود: ۵۰۰٬۰۰۰ تومان'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('تومان'), findsWidgets);
    expect(find.text('سود: ۵۰۰٬۰۰۰ تومان'), findsOneWidget);
    expect(find.textContaining('سود: 500000 تومان'), findsNothing);
    expect(find.textContaining('سود: 0 ریال'), findsNothing);
    expect(find.textContaining('سود: ۵۰۰٬۰۰۰ ریال'), findsNothing);
  });

  testWidgets('tapping «انجام شد» on a reminder completes it via the schedule controller', (tester) async {
    // The dashboard's sections all live in one non-lazy Column inside the
    // ListView, so every row is in the tree from the first frame but the
    // reminder row sits below the default 800x600 test surface. Enlarge the
    // surface so it is on-screen and tappable without scrolling.
    tester.view.physicalSize = const Size(1000, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final flock = Flock(
      id: const FlockId('flock-1'),
      name: 'گله',
      initialBirds: 100,
      arrivalDate: DateTime.utc(2026, 1, 1),
      status: FlockStatus.active,
    );
    final scheduleRepository = _FakeScheduleRepository(flock.id);
    final controller = DashboardController(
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
        home: DashboardScreen(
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
  });

  testWidgets('the «همه یادآوری‌ها» link opens the schedules screen', (tester) async {
    tester.view.physicalSize = const Size(1000, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final flock = Flock(
      id: const FlockId('flock-1'),
      name: 'گله',
      initialBirds: 100,
      arrivalDate: DateTime.utc(2026, 1, 1),
      status: FlockStatus.active,
    );
    final scheduleRepository = _FakeScheduleRepository(flock.id);
    final controller = DashboardController(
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
        home: DashboardScreen(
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

  testWidgets('the reminders section and its link render with no urgent items', (tester) async {
    final flock = Flock(
      id: const FlockId('flock-1'),
      name: 'گله',
      initialBirds: 100,
      arrivalDate: DateTime.utc(2026, 1, 1),
      status: FlockStatus.active,
    );
    final scheduleRepository =
        _FakeScheduleRepository(flock.id, items: const []);
    final controller = DashboardController(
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
        home: DashboardScreen(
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
  });
}

final class _FakeFlockRepository implements FlockRepository {
  _FakeFlockRepository(this.flock);

  final Flock? flock;

  @override
  Future<Flock?> active() async => flock;

  @override
  Stream<Flock?> watchActive() => Stream.value(flock);

  @override
  Future<Flock> create(FlockDraft draft) async => flock ?? _defaultFlock;

  @override
  Future<void> complete(FlockCloseout closeout) async {}

  @override
  Future<List<Flock>> history() async => flock == null ? const [] : [flock!];

  @override
  Future<FlockCloseout?> closeoutFor(FlockId flockId) async => null;

  Flock get _defaultFlock => Flock(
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
  Stream<List<DailyLog>> watch(FlockId flockId, {DateTime? start, DateTime? end}) => Stream.value(const []);
}

final class _FakeFinanceRepository implements FinanceRepository {
  @override
  Future<void> save(FinancialEntryDraft draft) async {}

  @override
  Stream<FinanceSummary> watchSummary(FlockId flockId, {DateTime? start, DateTime? end}) => Stream.value(
        const FinanceSummary(
          totalExpenses: MoneyRial(0),
          totalIncome: MoneyRial(0),
        ),
      );

  @override
  Stream<List<FinancialEntry>> watchEntries(FlockId flockId) => Stream.value(const []);

  @override
  Future<void> delete(String id) async {}
}

final class _FakeProfitFinanceRepository implements FinanceRepository {
  @override
  Future<void> save(FinancialEntryDraft draft) async {}

  @override
  Stream<FinanceSummary> watchSummary(FlockId flockId, {DateTime? start, DateTime? end}) => Stream.value(
        const FinanceSummary(
          totalExpenses: MoneyRial(0),
          totalIncome: MoneyRial(5000000),
        ),
      );

  @override
  Stream<List<FinancialEntry>> watchEntries(FlockId flockId) => Stream.value(const []);

  @override
  Future<void> delete(String id) async {}
}

final class _FakeKeyStore implements SecureKeyStore {
  final _values = <String, String>{};

  @override
  Future<void> delete(String key) async => _values.remove(key);

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> write(String key, String value) async => _values[key] = value;
}

final class _FakeBiometricService implements BiometricService {
  @override
  Future<bool> authenticate(String localizedReason) async => false;

  @override
  Future<bool> isAvailable() async => false;
}

final class _FakeScheduleRepository implements ScheduleRepository {
  _FakeScheduleRepository(this.flockId, {List<ScheduleItem>? items})
      : _items = items ??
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
