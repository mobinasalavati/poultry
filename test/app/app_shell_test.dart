import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:poultryfarm/app/app_theme.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/backup/backup_crypto.dart';
import 'package:poultryfarm/core/backup/backup_service.dart';
import 'package:poultryfarm/core/database/app_database.dart'
    hide Flock, FlockCloseout, ScheduleItem, FinancialEntry;
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/core/security/pin_service.dart';
import 'package:poultryfarm/features/authentication/application/auth_controller.dart';
import 'package:poultryfarm/features/backup/application/backup_controller.dart';
import 'package:poultryfarm/features/daily_logs/application/daily_log_controller.dart';
import 'package:poultryfarm/features/daily_logs/data/daily_log_repository.dart';
import 'package:poultryfarm/features/daily_logs/domain/daily_log_models.dart';
import 'package:poultryfarm/features/dashboard/application/dashboard_controller.dart';
import 'package:poultryfarm/features/finance/data/finance_repository.dart';
import 'package:poultryfarm/features/finance/domain/finance_models.dart';
import 'package:poultryfarm/features/flocks/data/flock_repository.dart';
import 'package:poultryfarm/features/farms/domain/farm_models.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';
import 'package:poultryfarm/features/schedules/data/schedule_repository.dart';
import 'package:poultryfarm/features/schedules/domain/schedule_models.dart';
import 'package:poultryfarm/features/reports/application/report_controller.dart';
import 'package:poultryfarm/features/settings/application/settings_controller.dart';
import 'package:poultryfarm/app/app_shell.dart';

import '../support/fakes.dart';

void main() {
  DashboardController buildDashboardController({Flock? flock}) =>
      DashboardController(
        flockRepository: _FlockRepository(flock),
        dailyLogController: DailyLogController(_DailyLogRepository()),
        financeRepository: _FinanceRepository(),
        scheduleRepository: _ScheduleRepository(),
      );

  ReportController buildReportController() => ReportController(
    flockRepository: _FlockRepository(),
    dailyLogRepository: _DailyLogRepository(),
    financeRepository: _FinanceRepository(),
  );

  // Inert scaffolding: none of these tests exercise backup behavior, so a
  // no-op BackupController is enough — see task-3 brief.
  BackupController buildBackupController() => BackupController(
    service: BackupService(
      crypto: BackupCrypto(),
      exportData: () async => <String, Object?>{},
      replaceData: (_) async {},
      verifyPin: (_) async => false,
    ),
  );

  // Real AuthController over local fakes: these tests don't exercise the
  // change-PIN flow, they just need the now-required parameter satisfied.
  AuthController buildAuthController() => AuthController(
    keyStore: FakeKeyStore(),
    pinService: PinService(),
    biometricService: FakeBiometricService(),
  );

  for (final width in [360.0, 412.0]) {
    for (final scale in [1.0, 1.5]) {
      testWidgets('mobile shell fits width $width scale $scale', (
        tester,
      ) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = Size(width, 860);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetViewInsets);
        final database = AppDatabase(NativeDatabase.memory());
        addTearDown(database.close);
        final boundaryKey = GlobalKey();
        if (const bool.fromEnvironment('captureUi')) {
          await tester.runAsync(() async {
            final font = FontLoader('Vazirmatn')
              ..addFont(rootBundle.load('assets/fonts/Vazirmatn-Regular.ttf'))
              ..addFont(rootBundle.load('assets/fonts/Vazirmatn-Bold.ttf'));
            await font.load();
            final icons = FontLoader('MaterialIcons')
              ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
            await icons.load();
          });
        }
        await tester.pumpWidget(
          RepaintBoundary(
            key: boundaryKey,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: AppTheme.build(),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(scale)),
                child: Directionality(
                  textDirection: TextDirection.rtl,
                  child: child!,
                ),
              ),
              home: AppShell(
                dashboardController: buildDashboardController(
                  flock: Flock(
                    farmId: const FarmId('farm-1'),
                    id: const FlockId('preview'),
                    name: 'گله بهار',
                    initialBirds: 12000,
                    arrivalDate: DateTime.now().subtract(
                      const Duration(days: 24),
                    ),
                    status: FlockStatus.active,
                  ),
                ),
                reportController: buildReportController(),
                settingsController: SettingsController(
                  database: database,
                  biometricService: FakeBiometricService(),
                ),
                backupController: buildBackupController(),
                authController: buildAuthController(),
                farmName: 'مرغداری دشت سبز',
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('ثبت امروز'), findsOneWidget);
        if (const bool.fromEnvironment('captureUi')) {
          if (width == 412 && scale == 1) {
            final oldShadows = debugDisableShadows;
            try {
              debugDisableShadows = false;
              await tester.pump();
              await tester.runAsync(() async {
                final boundary =
                    boundaryKey.currentContext!.findRenderObject()!
                        as RenderRepaintBoundary;
                final picture = await boundary.toImage(pixelRatio: 2);
                final bytes = await picture.toByteData(
                  format: ui.ImageByteFormat.png,
                );
                final file = File('build/ui-preview/home.png');
                await file.parent.create(recursive: true);
                await file.writeAsBytes(bytes!.buffer.asUint8List());
                picture.dispose();
              });
            } finally {
              debugDisableShadows = oldShadows;
            }
          }
        }
        await tester.tap(find.byType(FloatingActionButton));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('ثبت روزانه').last);
        await tester.pumpAndSettle();
        expect(find.byType(TextField), findsNWidgets(5));
        expect(tester.takeException(), isNull);
        // Simulate an open keyboard and ensure the pinned save action remains usable.
        tester.view.viewInsets = const FakeViewPadding(bottom: 280);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final buttonRect = tester.getRect(
          find.widgetWithText(FilledButton, 'ذخیره'),
        );
        expect(buttonRect.bottom, lessThanOrEqualTo(580));
        tester.view.resetViewInsets();
        await tester.pumpWidget(const SizedBox.shrink());
      });
    }
  }

  testWidgets('switches between dashboard and reports tabs', (tester) async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);

    await tester.pumpWidget(
      MaterialApp(
        home: AppShell(
          dashboardController: buildDashboardController(),
          reportController: buildReportController(),
          settingsController: SettingsController(
            database: database,
            biometricService: FakeBiometricService(),
          ),
          backupController: buildBackupController(),
          authController: buildAuthController(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('داشبورد'), findsOneWidget);
    expect(find.text('خانه'), findsOneWidget);
    expect(find.text('گزارش‌ها'), findsOneWidget);
    expect(find.text('هنوز گله‌ای ثبت نشده است'), findsOneWidget);

    await tester.tap(find.text('گزارش‌ها'));
    await tester.pump();

    expect(
      find.text('برای مشاهده گزارش، ابتدا یک گله ایجاد کنید.'),
      findsOneWidget,
    );
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expect(find.text('ثبت درآمد'), findsOneWidget);
    await tester.tap(find.text('ثبت روزانه').last);
    await tester.pumpAndSettle();
    expect(find.text('ایجاد گله'), findsNWidgets(2));
  });

  testWidgets('renders with the new required settings parameters', (
    tester,
  ) async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);

    await tester.pumpWidget(
      MaterialApp(
        home: AppShell(
          dashboardController: buildDashboardController(),
          reportController: buildReportController(),
          settingsController: SettingsController(
            database: database,
            biometricService: FakeBiometricService(),
          ),
          backupController: buildBackupController(),
          authController: buildAuthController(),
          currencyUnit: CurrencyUnit.rial,
          biometricEnabled: true,
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(AppShell), findsOneWidget);
    expect(find.text('هنوز گله‌ای ثبت نشده است'), findsOneWidget);
  });

  // Regression guard: the currency dropdown in SettingsScreen must reach the
  // SettingsController through DashboardScreen. If DashboardScreen discards the
  // callback (e.g. `onCurrencyChanged: (_) {}`), the profile row is never
  // written and this test fails.
  testWidgets('currency change from settings persists through the tree', (
    tester,
  ) async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    final now = DateTime.utc(2026, 1, 1);
    await database
        .into(database.appProfiles)
        .insert(
          AppProfilesCompanion.insert(
            id: 'profile-1',
            displayName: 'مزرعه',
            currencyUnit: const Value('toman'),
            biometricEnabled: const Value(false),
            createdAt: now,
            updatedAt: now,
          ),
        );

    await tester.pumpWidget(
      MaterialApp(
        home: AppShell(
          dashboardController: buildDashboardController(),
          reportController: buildReportController(),
          settingsController: SettingsController(
            database: database,
            biometricService: FakeBiometricService(),
          ),
          backupController: buildBackupController(),
          authController: buildAuthController(),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.byTooltip('حساب مزرعه'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('تومان').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('ریال').last);
    await tester.pumpAndSettle();

    final profile = await (database.select(
      database.appProfiles,
    )..limit(1)).getSingle();
    expect(profile.currencyUnit, 'rial');

    // In-session re-open guard: AppShell must setState its cached _currencyUnit
    // after a successful change, otherwise re-opening SettingsScreen (and, in
    // plan 008, DashboardScreen) shows the stale unit. Fails if the
    // onCurrencyChanged wrapper in app_shell.dart drops its setState.
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('حساب مزرعه'));
    await tester.pumpAndSettle();

    expect(
      tester
          .widget<DropdownButtonFormField<CurrencyUnit>>(
            find.byType(DropdownButtonFormField<CurrencyUnit>),
          )
          .initialValue,
      CurrencyUnit.rial,
    );
  });

  // Regression guard: AppShell must setState its cached _biometricEnabled after a
  // successful toggle, otherwise re-opening SettingsScreen in the same session
  // shows the pre-toggle switch position. Fails if the onBiometricChanged
  // wrapper drops the setState.
  testWidgets('biometric toggle survives re-opening settings in-session', (
    tester,
  ) async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    final now = DateTime.utc(2026, 1, 1);
    await database
        .into(database.appProfiles)
        .insert(
          AppProfilesCompanion.insert(
            id: 'profile-1',
            displayName: 'مزرعه',
            currencyUnit: const Value('toman'),
            biometricEnabled: const Value(false),
            createdAt: now,
            updatedAt: now,
          ),
        );

    await tester.pumpWidget(
      MaterialApp(
        home: AppShell(
          dashboardController: buildDashboardController(),
          reportController: buildReportController(),
          settingsController: SettingsController(
            database: database,
            biometricService: FakeBiometricService(available: true),
          ),
          backupController: buildBackupController(),
          authController: buildAuthController(),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.byTooltip('حساب مزرعه'));
    await tester.pumpAndSettle();
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);

    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('حساب مزرعه'));
    await tester.pumpAndSettle();

    expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
  });
}

final class _FlockRepository implements FlockRepository {
  // TRANSITIONAL(multi-farm): removed in Task 6 with the single-farm shims;
  // the fake ignores the farm and answers from its single-farm members.
  @override
  Future<Flock?> activeFor(FarmId farmId) => active();
  @override
  Stream<Flock?> watchActiveFor(FarmId farmId) => watchActive();
  @override
  Future<List<Flock>> historyFor(FarmId farmId) => history();
  @override
  Future<Flock?> byId(FlockId id) async =>
      (await history()).where((flock) => flock.id == id).firstOrNull;
  @override
  Stream<Flock?> watchById(FlockId id) => Stream.fromFuture(byId(id));
  _FlockRepository([this.flock]);
  final Flock? flock;
  @override
  Future<Flock?> active() async => flock;
  @override
  Stream<Flock?> watchActive() => Stream.value(flock);
  @override
  Future<Flock> create(FlockDraft draft) async => throw UnimplementedError();
  @override
  Future<void> complete(FlockCloseout closeout) async {}
  @override
  Future<void> updateArrivalDate(FlockId flockId, DateTime arrivalDate) async {}
  @override
  Future<void> updateInitialBirds(FlockId flockId, int initialBirds) async {}
  @override
  Future<List<Flock>> history() async => const [];
  @override
  Future<FlockCloseout?> closeoutFor(FlockId flockId) async => null;
}

final class _DailyLogRepository implements DailyLogRepository {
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

final class _FinanceRepository implements FinanceRepository {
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
      totalIncome: MoneyRial(0),
    ),
  );
  @override
  Stream<List<FinancialEntry>> watchEntries(FlockId flockId) =>
      Stream.value(const []);
  @override
  Future<void> delete(String id) async {}
}

final class _ScheduleRepository implements ScheduleRepository {
  @override
  Future<ScheduleItem> save(ScheduleDraft draft) async =>
      throw UnimplementedError();
  @override
  Stream<List<ScheduleItem>> watchActive(FlockId flockId) =>
      Stream.value(const []);
  @override
  Future<void> complete(ScheduleItemId id) async {}
  @override
  Future<void> cancel(ScheduleItemId id) async {}
}
