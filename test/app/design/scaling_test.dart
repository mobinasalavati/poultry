// Plan 010, Step 9 — accessibility and scaling floor.
//
// Pumps the dashboard screen (active-flock state, which renders every
// metric row, action row, reminder row and the finance-summary section —
// the richest render of that screen, where overflow risk concentrates) and
// the daily-log screen at `TextScaler.linear(1.5)` and `TextScaler.linear(
// 2.0)`. In a Flutter widget test a `RenderFlex` overflow throws during
// layout and fails the test on its own, so pumping + settling *is* the
// overflow assertion — no custom overflow-detection code is added here.
//
// Structure: 4 separate `testWidgets` (one per screen x scale) rather than 2
// tests that assert both scales sequentially, so each scale gets a fresh
// widget tree / controller / stream subscription and a failure at one scale
// can never be masked or complicated by state left over from the other.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/backup/backup_crypto.dart';
import 'package:poultryfarm/core/backup/backup_service.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/core/security/pin_service.dart';
import 'package:poultryfarm/features/authentication/application/auth_controller.dart';
import 'package:poultryfarm/features/backup/application/backup_controller.dart';
import 'package:poultryfarm/features/daily_logs/application/daily_log_controller.dart';
import 'package:poultryfarm/features/daily_logs/data/daily_log_repository.dart';
import 'package:poultryfarm/features/daily_logs/domain/daily_log_models.dart';
import 'package:poultryfarm/features/daily_logs/presentation/daily_log_screen.dart';
import 'package:poultryfarm/features/dashboard/application/dashboard_controller.dart';
import 'package:poultryfarm/features/dashboard/presentation/dashboard_screen.dart';
import 'package:poultryfarm/features/finance/data/finance_repository.dart';
import 'package:poultryfarm/features/finance/domain/finance_models.dart';
import 'package:poultryfarm/features/flocks/data/flock_repository.dart';
import 'package:poultryfarm/features/farms/domain/farm_models.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';
import 'package:poultryfarm/features/schedules/data/schedule_repository.dart';
import 'package:poultryfarm/features/schedules/domain/schedule_models.dart';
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

// Real AuthController over local fakes — only needed to satisfy
// DashboardScreen's now-required parameter; these tests don't touch auth.
AuthController _buildAuthController() => AuthController(
      keyStore: FakeKeyStore(),
      pinService: PinService(),
      biometricService: FakeBiometricService(),
    );

void main() {
  Widget scaledDashboard(DashboardController controller, TextScaler scaler) {
    return MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: scaler),
        child: child!,
      ),
      home: DashboardScreen(farmController: fakeFarmController(), selection: fakeSelection(), farmName: 'مرغداری آزمون', farmId: const FarmId('farm-1'), 
        controller: controller,
        backupController: _buildBackupController(),
        authController: _buildAuthController(),
      ),
    );
  }

  Widget scaledDailyLog(DailyLogController controller, TextScaler scaler) {
    return MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: scaler),
        child: child!,
      ),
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
    );
  }

  DashboardController buildDashboardController() {
    final flock = Flock(
      farmId: const FarmId('farm-1'),
      id: const FlockId('flock-1'),
      name: 'گله',
      initialBirds: 100,
      arrivalDate: DateTime.utc(2026, 1, 1),
      status: FlockStatus.active,
    );
    return DashboardController(
      stockRepository: FakeStockRepository(),
      salesRepository: FakeSalesRepository(),
      counterpartyRepository: FakeCounterpartyRepository(),
      settlementRepository: FakeSettlementRepository(),
      flockRepository: _FakeFlockRepository(flock),
      dailyLogController: DailyLogController(_FakeDailyLogRepository()),
      financeRepository: _FakeProfitFinanceRepository(),
      scheduleRepository: _FakeScheduleRepository(flock.id),
    );
  }

  // Sanity check (not an accessibility assertion on its own): confirms the
  // MediaQuery override in `scaledDashboard`/`scaledDailyLog` actually
  // reaches the rendered tree before relying on it elsewhere to catch
  // overflow. MaterialApp's `builder` composes with, rather than clobbers,
  // its own MediaQuery here — verified by reading back the effective
  // textScaler visible to a descendant Text.
  testWidgets('the textScaler override actually reaches the rendered tree', (tester) async {
    final controller = buildDashboardController();
    await tester.pumpWidget(scaledDashboard(controller, TextScaler.linear(2.0)));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    final textElement = tester.element(find.text('گله').first);
    final effectiveScaler = MediaQuery.of(textElement).textScaler;
    expect(effectiveScaler, TextScaler.linear(2.0));
  });

  testWidgets('dashboard (active flock) has no overflow at 1.5x text scale', (tester) async {
    final controller = buildDashboardController();
    await tester.pumpWidget(scaledDashboard(controller, TextScaler.linear(1.5)));
    await tester.pump();
    await tester.pumpAndSettle(const Duration(seconds: 1));
  });

  testWidgets('dashboard (active flock) has no overflow at 2.0x text scale', (tester) async {
    final controller = buildDashboardController();
    await tester.pumpWidget(scaledDashboard(controller, TextScaler.linear(2.0)));
    await tester.pump();
    await tester.pumpAndSettle(const Duration(seconds: 1));
  });

  testWidgets('daily log screen has no overflow at 1.5x text scale', (tester) async {
    final controller = DailyLogController(_FakeDailyLogRepository());
    await tester.pumpWidget(scaledDailyLog(controller, TextScaler.linear(1.5)));
    await tester.pumpAndSettle();
  });

  testWidgets('daily log screen has no overflow at 2.0x text scale', (tester) async {
    final controller = DailyLogController(_FakeDailyLogRepository());
    await tester.pumpWidget(scaledDailyLog(controller, TextScaler.linear(2.0)));
    await tester.pumpAndSettle();
  });
}

// Minimal fakes matching the shape of the file-private
// `_Fake*Repository` classes in `dashboard_screen_test.dart` and
// `daily_log_screen_test.dart` (those are library-private and can't be
// imported, so equivalents are reimplemented here rather than invented
// anew).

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
  Future<Flock> create(FlockDraft draft) async => flock!;

  @override
  Future<void> complete(FlockId flockId, DateTime closedAt) async {}
  @override
  Future<CloseoutPreview> closeoutPreview(FlockId flockId) async =>
      throw UnimplementedError();

  @override
  Future<void> updateArrivalDate(FlockId flockId, DateTime arrivalDate) async {}

  @override
  Future<void> updateInitialBirds(FlockId flockId, int initialBirds) async {}

  @override
  Future<List<Flock>> historyFor(FarmId farmId) async => flock == null ? const [] : [flock!];

  @override
  Future<FlockCloseout?> closeoutFor(FlockId flockId) async => null;
}

final class _FakeDailyLogRepository implements DailyLogRepository {
  @override
  Future<DailyLog?> forDate(FlockId flockId, DateTime date) async => null;

  @override
  Future<void> upsert(DailyLogDraft draft) async {}

  @override
  Stream<List<DailyLog>> watch(FlockId flockId, {DateTime? start, DateTime? end}) => Stream.value(const []);
}

final class _FakeProfitFinanceRepository implements FinanceRepository {
  @override
  Future<void> save(FinancialEntryDraft draft) async {}

  @override
  Future<void> saveAll(List<FinancialEntryDraft> drafts) async {}

  @override
  Future<void> update(String id, FinancialEntryDraft draft) async {}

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

final class _FakeScheduleRepository implements ScheduleRepository {
  _FakeScheduleRepository(this.flockId);

  final FlockId flockId;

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
  Stream<List<ScheduleItem>> watchActive(FlockId flockId) => Stream.value([
        ScheduleItem(
          id: const ScheduleItemId('schedule-1'),
          flockId: flockId,
          kind: ScheduleKind.medication,
          title: 'واکسن',
          scheduledAt: DateTime.utc(2026, 1, 3),
          status: ScheduleStatus.pending,
        ),
      ]);

  @override
  Future<void> complete(ScheduleItemId id) async {}

  @override
  Future<void> cancel(ScheduleItemId id) async {}
}
