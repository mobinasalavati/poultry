import 'package:cryptography/cryptography.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/backup/backup_crypto.dart';
import 'package:poultryfarm/core/backup/backup_service.dart';
import 'package:poultryfarm/core/backup/database_backup_data.dart';
import 'package:poultryfarm/core/messages.dart';
import 'package:poultryfarm/core/database/app_database.dart';
import 'package:poultryfarm/core/licensing/installation_id_store.dart';
import 'package:poultryfarm/core/licensing/license_models.dart';
import 'package:poultryfarm/core/licensing/license_repository.dart';
import 'package:poultryfarm/core/licensing/license_verifier.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/core/security/pin_service.dart';
import 'package:poultryfarm/features/authentication/application/auth_controller.dart';
import 'package:poultryfarm/features/daily_logs/application/daily_log_controller.dart';
import 'package:poultryfarm/features/daily_logs/data/daily_log_repository.dart';
import 'package:poultryfarm/features/daily_logs/domain/daily_log_models.dart';
import 'package:poultryfarm/features/dashboard/application/dashboard_controller.dart';
import 'package:poultryfarm/features/finance/data/finance_repository.dart';
import 'package:poultryfarm/features/finance/data/counterparty_repository.dart';
import 'package:poultryfarm/features/finance/data/settlement_repository.dart';
import 'package:poultryfarm/features/finance/domain/finance_models.dart';
import 'package:poultryfarm/features/flocks/data/flock_repository.dart';
import 'package:poultryfarm/features/farms/application/farm_selection_controller.dart';
import 'package:poultryfarm/features/farms/data/farm_repository.dart';
import 'package:poultryfarm/features/farms/data/farm_selection_store.dart';
import 'package:poultryfarm/features/farms/domain/farm_models.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';
import 'package:poultryfarm/features/onboarding/application/onboarding_controller.dart';
import 'package:poultryfarm/features/onboarding/domain/onboarding_models.dart';
import 'package:poultryfarm/features/reports/application/report_controller.dart';
import 'package:poultryfarm/features/reports/data/all_farms_report_source.dart';
import 'package:poultryfarm/features/reports/domain/report_models.dart';
import 'package:poultryfarm/features/schedules/data/schedule_repository.dart';
import 'package:poultryfarm/features/schedules/domain/schedule_models.dart';

import '../tool/license_issuer.dart';
import 'support/fakes.dart';

import 'package:poultryfarm/features/sales/data/stock_repository.dart';
import 'package:poultryfarm/features/sales/data/sales_repository.dart';
import 'package:poultryfarm/features/sales/domain/sale_models.dart';

void main() {
  test('completes the offline v1 farm flow and restores a backup', () async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    final keyStore = FakeKeyStore();
    final pinService = PinService();
    final authController = AuthController(
      keyStore: keyStore,
      pinService: pinService,
      biometricService: FakeBiometricService(),
    );

    final onboarding = OnboardingController(
      database: database,
      keyStore: keyStore,
      pinService: pinService,
      biometricService: FakeBiometricService(),
    );
    final onboardingResult = await onboarding.initialize(
      const OnboardingDraft(
        displayName: 'مزرعه نمونه',
        pin: '۱۲۳۴',
        currencyUnit: CurrencyUnit.toman,
        enableBiometric: true,
      ),
    );
    expect(onboardingResult.biometricEnabled, isFalse);
    expect(await authController.unlockWithPin('۱۲۳۴'), isTrue);
    // The farm onboarding created; every flock below belongs to it.
    final farmId = FarmId(
      (await database.select(database.farms).get()).single.id,
    );

    final installationId = await InstallationIdStore(keyStore).getOrCreate();
    final signingAlgorithm = Ed25519();
    final signingKey = await signingAlgorithm.newKeyPair();
    final verificationKey = await signingKey.extractPublicKey();
    final licenseRepository = LocalLicenseRepository(
      keyStore: keyStore,
      verifier: LicenseVerifier(verificationKey),
      installationId: installationId,
      now: () => DateTime.utc(2026, 1, 2),
    );
    expect(await licenseRepository.hasValidActivation(), isFalse);

    final preActivationBackupService = BackupService(
      crypto: BackupCrypto(),
      exportData: () => _exportDatabase(database),
      replaceData: (data) => _replaceDatabase(database, data),
      verifyPin: authController.unlockWithPin,
      now: () => DateTime.utc(2026, 1, 2),
    );
    final preActivationBackup = await preActivationBackupService.exportBackup(
      password: 'backup-pass',
    );
    expect(preActivationBackup, isNotEmpty);

    final signedLicense = await issueLicense(
      LicensePayload(
        licenseId: 'license-integration',
        productId: 'broiler-farm-v1',
        customerReference: 'acceptance-customer',
        installationId: installationId,
        entitlement: 'full',
        issuedAt: DateTime.utc(2026, 1, 1),
        activationAllowance: 1,
      ),
      signingKey,
    );
    expect(
      (await licenseRepository.activateCode(signedLicense.serialized)).isValid,
      isTrue,
    );
    expect(await licenseRepository.hasValidActivation(), isTrue);

    final flockRepository = DriftFlockRepository(database);
    final flock = await flockRepository.create(
      FlockDraft(
        farmId: farmId,
        name: 'گله زمستانی',
        initialBirds: 100,
        arrivalDate: DateTime.utc(2026, 1, 1),
      ),
    );

    final dailyLogRepository = DriftDailyLogRepository(database);
    final dailyLogController = DailyLogController(dailyLogRepository);
    await dailyLogController.saveDailyLog(
      currentLiveBirds: 100,
      draft: DailyLogDraft(
        flockId: flock.id,
        date: DateTime.utc(2026, 1, 2),
        mortalityCount: 3,
        feedKg: 12.5,
        waterLiters: 25,
        temperatureCelsius: 24,
        liveWeightGainKg: 5,
      ),
    );

    final financeRepository = DriftFinanceRepository(database);
    await financeRepository.save(
      FinancialEntryDraft(
        flockId: flock.id,
        category: 'دان',
        amount: const MoneyRial(125000),
        direction: FinanceDirection.expense,
        entryDate: DateTime.utc(2026, 1, 2),
        paymentMethod: PaymentMethod.cash,
      ),
    );

    final scheduleRepository = DriftScheduleRepository(database);
    final schedule = await scheduleRepository.save(
      ScheduleDraft(
        flockId: flock.id,
        kind: ScheduleKind.payment,
        title: 'سررسید چک دان',
        scheduledAt: DateTime.utc(2026, 1, 3),
      ),
    );

    final dashboard = DashboardController(
      stockRepository: DriftStockRepository(database),
      salesRepository: DriftSalesRepository(database),
      counterpartyRepository: DriftCounterpartyRepository(database),
      settlementRepository: DriftSettlementRepository(database),
      flockRepository: flockRepository,
      dailyLogController: dailyLogController,
      financeRepository: financeRepository,
      scheduleRepository: scheduleRepository,
    );
    final beforeCompletion = await dashboard
        .watchDashboard(farmId: farmId)
        .first;
    expect(beforeCompletion.activeFlock?.id, flock.id);
    expect(beforeCompletion.metrics?.liveBirds, 97);
    expect(beforeCompletion.financeSummary?.totalExpenses.value, 125000);
    expect(beforeCompletion.urgentSchedules, hasLength(1));

    await scheduleRepository.complete(schedule.id);
    expect(await scheduleRepository.watchActive(flock.id).first, isEmpty);

    final backupService = BackupService(
      crypto: BackupCrypto(),
      exportData: () => _exportDatabase(database),
      replaceData: (data) => _replaceDatabase(database, data),
      verifyPin: authController.unlockWithPin,
      now: () => DateTime.utc(2026, 1, 4),
    );
    final backup = await backupService.exportBackup(password: 'backup-pass');
    final summary = await backupService.inspectBackup(backup, 'backup-pass');
    expect(summary.flockCount, 1);
    expect(summary.activeFlockCount, 1);

    await _clearDatabase(database);
    expect(await flockRepository.activeFor(farmId), isNull);

    await backupService.restoreBackup(
      backup,
      password: 'backup-pass',
      currentPin: '۱۲۳۴',
    );

    final restoredFlock = await flockRepository.activeFor(farmId);
    expect(restoredFlock?.id, flock.id);
    expect(restoredFlock?.name, 'گله زمستانی');
    expect(
      (await database.select(database.dailyFlockLogs).get()).single.feedKg,
      12.5,
    );
    expect(
      (await financeRepository.watchSummary(flock.id).first)
          .totalExpenses
          .value,
      125000,
    );
    expect(
      (await database.select(database.scheduleItems).get()).single.status,
      ScheduleStatus.completed.name,
    );
  });

  test(
    'manages two farms end to end and keeps them through a backup',
    () async {
      final database = AppDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      final onboarding = OnboardingController(
        database: database,
        keyStore: FakeKeyStore(),
        pinService: PinService(),
        biometricService: FakeBiometricService(),
      );
      await onboarding.initialize(
        const OnboardingDraft(
          displayName: 'مرغداری شمال',
          pin: '۱۲۳۴',
          currencyUnit: CurrencyUnit.toman,
          enableBiometric: false,
        ),
      );

      final farmRepository = DriftFarmRepository(database);
      final selection = FarmSelectionController(
        farms: farmRepository,
        store: DriftFarmSelectionStore(database),
      );
      await selection.start();
      addTearDown(selection.dispose);
      final farmA = selection.current!;
      expect(farmA.name, 'مرغداری شمال');

      final flockRepository = DriftFlockRepository(database);
      final flockA = await flockRepository.create(
        FlockDraft(
          farmId: farmA.id,
          name: 'گله الف',
          initialBirds: 100,
          arrivalDate: DateTime.utc(2026, 1, 1),
        ),
      );
      final farmB = await farmRepository.create(
        const FarmDraft(name: 'مرغداری جنوب', kind: FarmKind.rented),
      );
      final flockB = await flockRepository.create(
        FlockDraft(
          farmId: farmB.id,
          name: 'گله ب',
          initialBirds: 200,
          arrivalDate: DateTime.utc(2026, 1, 1),
        ),
      );

      final dailyLogRepository = DriftDailyLogRepository(database);
      final dailyLogController = DailyLogController(dailyLogRepository);
      for (final (flock, birds, deaths) in [
        (flockA, 100, 3),
        (flockB, 200, 2),
      ]) {
        await dailyLogController.saveDailyLog(
          currentLiveBirds: birds,
          draft: DailyLogDraft(
            flockId: flock.id,
            date: DateTime.utc(2026, 1, 2),
            mortalityCount: deaths,
            feedKg: 10,
            waterLiters: 20,
          ),
        );
      }
      final financeRepository = DriftFinanceRepository(database);
      for (final (flock, direction, amount) in [
        (flockA, FinanceDirection.expense, 125000),
        (flockB, FinanceDirection.expense, 75000),
        (flockB, FinanceDirection.income, 300000),
      ]) {
        await financeRepository.save(
          FinancialEntryDraft(
            flockId: flock.id,
            category: direction == FinanceDirection.income ? 'فروش' : 'دان',
            amount: MoneyRial(amount),
            direction: direction,
            entryDate: DateTime.utc(2026, 1, 2),
            paymentMethod: PaymentMethod.cash,
          ),
        );
      }

      // Each farm's dashboard shows only its own flock and money.
      final dashboard = DashboardController(
        stockRepository: DriftStockRepository(database),
        salesRepository: DriftSalesRepository(database),
        counterpartyRepository: DriftCounterpartyRepository(database),
        settlementRepository: DriftSettlementRepository(database),
        flockRepository: flockRepository,
        dailyLogController: dailyLogController,
        financeRepository: financeRepository,
        scheduleRepository: DriftScheduleRepository(database),
      );
      Future<DashboardState> dashboardOf(FarmId farm) => dashboard
          .watchDashboard(farmId: farm)
          .firstWhere((state) => state.financeSummary != null)
          .timeout(const Duration(seconds: 10));
      final stateA = await dashboardOf(farmA.id);
      final stateB = await dashboardOf(farmB.id);
      expect(stateA.activeFlock?.id, flockA.id);
      expect(stateA.financeSummary!.totalExpenses.value, 125000);
      expect(stateA.financeSummary!.totalIncome.value, 0);
      expect(stateB.activeFlock?.id, flockB.id);
      expect(stateB.financeSummary!.totalExpenses.value, 75000);
      expect(stateB.financeSummary!.totalIncome.value, 300000);

      // The all-farms report is the sum of both.
      final reports = ReportController(
        stockRepository: DriftStockRepository(database),
        flockRepository: flockRepository,
        dailyLogRepository: dailyLogRepository,
        financeRepository: financeRepository,
        farmRepository: farmRepository,
        allFarmsSource: DriftAllFarmsReportSource(database),
      );
      final all = await reports
          .watchReport(
            scope: const AllFarmsReportScope(),
            period: ReportPeriod.custom,
            customStart: DateTime.utc(2026, 1, 1),
            customEnd: DateTime.utc(2026, 1, 31),
          )
          .firstWhere(
            (state) =>
                state.financeSummary != null &&
                state.financeSummary!.totalExpenses.value == 200000 &&
                state.totalMortality == 5,
          )
          .timeout(const Duration(seconds: 10));
      expect(all.isAllFarms, isTrue);
      expect(all.flock, isNull);
      expect(all.financeSummary!.totalIncome.value, 300000);

      // Back up (document v3), restore into a fresh database.
      await selection.select(farmB.id);
      final service = BackupService(
        crypto: BackupCrypto(),
        exportData: () => exportDatabaseData(database),
        replaceData: (data) async {},
        verifyPin: (_) async => true,
        now: () => DateTime.utc(2026, 1, 4),
      );
      final backup = await service.exportBackup(password: 'backup-pass');
      final summary = await service.inspectBackup(backup, 'backup-pass');
      expect(summary.formatVersion, 4);
      expect(summary.flockCount, 2);
      expect(summary.activeFlockCount, 2);

      final restored = AppDatabase(NativeDatabase.memory());
      addTearDown(restored.close);
      await BackupService(
        crypto: BackupCrypto(),
        exportData: () => exportDatabaseData(restored),
        replaceData: (data) => replaceDatabaseData(restored, data),
        verifyPin: (_) async => true,
      ).restoreBackup(backup, password: 'backup-pass', currentPin: '۱۲۳۴');

      final restoredFarms = DriftFarmRepository(restored);
      final restoredFlocks = DriftFlockRepository(restored);
      expect((await restoredFarms.all()).map((farm) => farm.name), [
        'مرغداری شمال',
        'مرغداری جنوب',
      ]);
      expect((await restoredFlocks.activeFor(farmA.id))?.id, flockA.id);
      expect((await restoredFlocks.activeFor(farmB.id))?.id, flockB.id);
      expect(
        (await DriftFinanceRepository(
          restored,
        ).watchSummary(flockB.id).first).totalIncome.value,
        300000,
      );
      final restoredSelection = FarmSelectionController(
        farms: restoredFarms,
        store: DriftFarmSelectionStore(restored),
      );
      await restoredSelection.start();
      addTearDown(restoredSelection.dispose);
      expect(restoredSelection.current?.id, farmB.id);

      // One active flock per farm: farm A refuses a second one, farm B is
      // untouched, and the rule survives the restore.
      for (final repository in [flockRepository, restoredFlocks]) {
        await expectLater(
          repository.create(
            FlockDraft(
              farmId: farmA.id,
              name: 'گله دوم',
              initialBirds: 50,
              arrivalDate: DateTime.utc(2026, 1, 5),
            ),
          ),
          throwsA(
            isA<StateError>().having(
              (error) => error.message,
              'message',
              CoreMessages.errorFlockAlreadyActive,
            ),
          ),
        );
        expect((await repository.activeFor(farmB.id))?.id, flockB.id);
      }
    },
  );

  test('sells a cycle in stages, closes it without extra income and survives a '
      'backup', () async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    await OnboardingController(
      database: database,
      keyStore: FakeKeyStore(),
      pinService: PinService(),
      biometricService: FakeBiometricService(),
    ).initialize(
      const OnboardingDraft(
        displayName: 'مرغداری شمال',
        pin: '۱۲۳۴',
        currencyUnit: CurrencyUnit.toman,
        enableBiometric: false,
      ),
    );
    final farmId = FarmId(
      (await database.select(database.farms).get()).single.id,
    );

    final flockRepository = DriftFlockRepository(database);
    final flock = await flockRepository.create(
      FlockDraft(
        farmId: farmId,
        name: 'گله پاییزه',
        initialBirds: 200,
        arrivalDate: DateTime.utc(2026, 1, 1),
      ),
    );
    await DailyLogController(DriftDailyLogRepository(database)).saveDailyLog(
      currentLiveBirds: 200,
      draft: DailyLogDraft(
        flockId: flock.id,
        date: DateTime.utc(2026, 1, 2),
        mortalityCount: 5,
        feedKg: 10,
        waterLiters: 20,
      ),
    );

    final sales = DriftSalesRepository(database);
    final stock = DriftStockRepository(database);
    await sales.create(
      SaleDraft(
        flockId: flock.id,
        date: DateTime.utc(2026, 1, 20),
        birds: 90,
        totalWeightKg: 1600,
        totalAmount: const MoneyRial(400000000),
      ),
    );
    expect(await stock.liveBirds(flock.id), 105);
    await sales.create(
      SaleDraft(
        flockId: flock.id,
        date: DateTime.utc(2026, 1, 25),
        birds: 105,
        totalWeightKg: 1900,
        totalAmount: const MoneyRial(470000000),
      ),
    );
    expect(await stock.liveBirds(flock.id), 0);

    // Every bird is accounted for: one more sale is refused.
    await expectLater(
      sales.create(
        SaleDraft(
          flockId: flock.id,
          date: DateTime.utc(2026, 1, 26),
          birds: 1,
          totalAmount: const MoneyRial(1000000),
        ),
      ),
      throwsA(
        isA<StateError>().having(
          (error) => error.message,
          'message',
          CoreMessages.errorStockNegative,
        ),
      ),
    );

    await flockRepository.complete(flock.id, DateTime.utc(2026, 1, 26));

    final financeRepository = DriftFinanceRepository(database);
    Future<void> expectCycleIntact(AppDatabase source) async {
      final repository = DriftFinanceRepository(source);
      final summary = await repository.watchSummary(flock.id).first;
      expect(
        summary.totalIncome.value,
        870000000,
        reason: 'only the two sale incomes; closing adds none',
      );
      final saleRows = await source.select(source.flockSales).get();
      expect(saleRows, hasLength(2));
      final entries = await source.select(source.financialEntries).get();
      expect(entries, hasLength(2));
      expect(
        {for (final sale in saleRows) sale.financialEntryId},
        {for (final entry in entries) entry.id},
      );
      final closeout = await DriftFlockRepository(source).closeoutFor(flock.id);
      expect(closeout?.soldBirds, 195);
      expect(closeout?.soldKg, 3500);
      expect(closeout?.closedAt, DateTime.utc(2026, 1, 26));
      expect(await DriftStockRepository(source).liveBirds(flock.id), 0);
      expect(
        (await DriftFlockRepository(source).byId(flock.id))?.status,
        FlockStatus.completed,
      );
      // A sale's income is changed from the sales screen only.
      await expectLater(
        repository.delete(entries.first.id),
        throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'message',
            CoreMessages.errorEntryOwnedBySale,
          ),
        ),
      );
    }

    await expectCycleIntact(database);

    // Back up (document v3) and restore into a fresh database.
    final service = BackupService(
      crypto: BackupCrypto(),
      exportData: () => exportDatabaseData(database),
      replaceData: (data) async {},
      verifyPin: (_) async => true,
      now: () => DateTime.utc(2026, 2, 1),
    );
    final backup = await service.exportBackup(password: 'backup-pass');
    expect(
      (await service.inspectBackup(backup, 'backup-pass')).formatVersion,
      4,
    );

    final restored = AppDatabase(NativeDatabase.memory());
    addTearDown(restored.close);
    await BackupService(
      crypto: BackupCrypto(),
      exportData: () => exportDatabaseData(restored),
      replaceData: (data) => replaceDatabaseData(restored, data),
      verifyPin: (_) async => true,
    ).restoreBackup(backup, password: 'backup-pass', currentPin: '۱۲۳۴');

    await expectCycleIntact(restored);
    expect(
      (await financeRepository.watchSummary(flock.id).first).totalIncome.value,
      870000000,
    );
  });
}

Future<Map<String, Object?>> _exportDatabase(AppDatabase database) async {
  final profiles = await database.select(database.appProfiles).get();
  final farms = await database.select(database.farms).get();
  final flocks = await database.select(database.flocks).get();
  final logs = await database.select(database.dailyFlockLogs).get();
  final closeouts = await database.select(database.flockCloseouts).get();
  final sales = await database.select(database.flockSales).get();
  final entries = await database.select(database.financialEntries).get();
  final schedules = await database.select(database.scheduleItems).get();
  final notifications = await database
      .select(database.notificationRecords)
      .get();
  final counterparties = await database.select(database.counterparties).get();
  final settlements = await database.select(database.settlements).get();
  final allocations = await database
      .select(database.settlementAllocations)
      .get();

  return <String, Object?>{
    'counterparties': counterparties
        .map(
          (row) => <String, Object?>{
            'id': row.id,
            'name': row.name,
            'phone': row.phone,
            'note': row.note,
            'status': row.status,
            'createdAt': row.createdAt.toIso8601String(),
            'updatedAt': row.updatedAt.toIso8601String(),
          },
        )
        .toList(),
    'settlements': settlements
        .map(
          (row) => <String, Object?>{
            'id': row.id,
            'direction': row.direction,
            'counterpartyId': row.counterpartyId,
            'settledOn': row.settledOn.toIso8601String(),
            'amountRial': row.amountRial,
            'method': row.method,
            'note': row.note,
            'originEntryId': row.originEntryId,
            'createdAt': row.createdAt.toIso8601String(),
            'updatedAt': row.updatedAt.toIso8601String(),
          },
        )
        .toList(),
    'settlementAllocations': allocations
        .map(
          (row) => <String, Object?>{
            'id': row.id,
            'settlementId': row.settlementId,
            'financialEntryId': row.financialEntryId,
            'amountRial': row.amountRial,
          },
        )
        .toList(),
    'appProfiles': profiles
        .map(
          (row) => <String, Object?>{
            'id': row.id,
            'displayName': row.displayName,
            'currencyUnit': row.currencyUnit,
            'locale': row.locale,
            'biometricEnabled': row.biometricEnabled,
            'createdAt': row.createdAt.toIso8601String(),
            'updatedAt': row.updatedAt.toIso8601String(),
            'schemaVersion': row.schemaVersion,
            'lastSelectedFarmId': row.lastSelectedFarmId,
          },
        )
        .toList(),
    'farms': farms
        .map(
          (row) => <String, Object?>{
            'id': row.id,
            'name': row.name,
            'kind': row.kind,
            'status': row.status,
            'createdAt': row.createdAt.toIso8601String(),
            'updatedAt': row.updatedAt.toIso8601String(),
          },
        )
        .toList(),
    'flocks': flocks
        .map(
          (row) => <String, Object?>{
            'id': row.id,
            'farmId': row.farmId,
            'name': row.name,
            'initialBirds': row.initialBirds,
            'arrivalDate': row.arrivalDate.toIso8601String(),
            'status': row.status,
            'createdAt': row.createdAt.toIso8601String(),
            'updatedAt': row.updatedAt.toIso8601String(),
          },
        )
        .toList(),
    'dailyFlockLogs': logs
        .map(
          (row) => <String, Object?>{
            'id': row.id,
            'flockId': row.flockId,
            'logDate': row.logDate.toIso8601String(),
            'mortalityCount': row.mortalityCount,
            'feedKg': row.feedKg,
            'waterLiters': row.waterLiters,
            'temperatureCelsius': row.temperatureCelsius,
            'liveWeightGainKg': row.liveWeightGainKg,
            'lastEditedAt': row.lastEditedAt.toIso8601String(),
          },
        )
        .toList(),
    'flockSales': sales
        .map(
          (row) => <String, Object?>{
            'id': row.id,
            'flockId': row.flockId,
            'saleDate': row.saleDate.toIso8601String(),
            'birds': row.birds,
            'totalWeightKg': row.totalWeightKg,
            'totalAmountRial': row.totalAmountRial,
            'financialEntryId': row.financialEntryId,
            'entryAdopted': row.entryAdopted,
            'note': row.note,
            'createdAt': row.createdAt.toIso8601String(),
            'updatedAt': row.updatedAt.toIso8601String(),
          },
        )
        .toList(),
    'flockCloseouts': closeouts
        .map(
          (row) => <String, Object?>{
            'id': row.id,
            'flockId': row.flockId,
            'closedAt': row.closedAt.toIso8601String(),
            'soldBirds': row.soldBirds,
            'soldKg': row.soldKg,
            'incomeRial': row.incomeRial,
          },
        )
        .toList(),
    'financialEntries': entries
        .map(
          (row) => <String, Object?>{
            'id': row.id,
            'flockId': row.flockId,
            'category': row.category,
            'amountRial': row.amountRial,
            'direction': row.direction,
            'entryDate': row.entryDate.toIso8601String(),
            'paymentMethod': row.paymentMethod,
            'dueDate': row.dueDate?.toIso8601String(),
            'note': row.note,
            'createdAt': row.createdAt.toIso8601String(),
            'counterpartyId': row.counterpartyId,
            'settlementState': row.settlementState,
          },
        )
        .toList(),
    'scheduleItems': schedules
        .map(
          (row) => <String, Object?>{
            'id': row.id,
            'flockId': row.flockId,
            'kind': row.kind,
            'title': row.title,
            'scheduledAt': row.scheduledAt.toIso8601String(),
            'status': row.status,
            'completedAt': row.completedAt?.toIso8601String(),
            'createdAt': row.createdAt.toIso8601String(),
            'updatedAt': row.updatedAt.toIso8601String(),
          },
        )
        .toList(),
    'notificationRecords': notifications
        .map(
          (row) => <String, Object?>{
            'id': row.id,
            'scheduleItemId': row.scheduleItemId,
            'platformNotificationId': row.platformNotificationId,
            'operation': row.operation,
            'createdAt': row.createdAt.toIso8601String(),
          },
        )
        .toList(),
  };
}

Future<void> _clearDatabase(AppDatabase database) async {
  await database.delete(database.notificationRecords).go();
  await database.delete(database.settlementAllocations).go();
  await database.delete(database.settlements).go();
  await database.delete(database.scheduleItems).go();
  await database.delete(database.flockSales).go();
  await database.delete(database.financialEntries).go();
  await database.delete(database.dailyFlockLogs).go();
  await database.delete(database.flockCloseouts).go();
  await database.delete(database.flocks).go();
  await database.delete(database.farms).go();
  await database.delete(database.appProfiles).go();
}

Future<void> _replaceDatabase(
  AppDatabase database,
  Map<String, dynamic> data,
) async {
  await _clearDatabase(database);

  for (final row
      in (data['appProfiles'] as List).cast<Map<String, dynamic>>()) {
    await database
        .into(database.appProfiles)
        .insert(
          AppProfile(
            id: row['id'] as String,
            displayName: row['displayName'] as String,
            currencyUnit: row['currencyUnit'] as String,
            feedUnit: row['feedUnit'] as String? ?? 'kilogram',
            waterUnit: row['waterUnit'] as String? ?? 'liter',
            locale: row['locale'] as String,
            biometricEnabled: row['biometricEnabled'] as bool,
            createdAt: DateTime.parse(row['createdAt'] as String),
            updatedAt: DateTime.parse(row['updatedAt'] as String),
            schemaVersion: row['schemaVersion'] as int,
            lastSelectedFarmId: row['lastSelectedFarmId'] as String?,
          ),
        );
  }
  for (final row in (data['farms'] as List).cast<Map<String, dynamic>>()) {
    await database
        .into(database.farms)
        .insert(
          FarmsCompanion.insert(
            id: row['id'] as String,
            name: row['name'] as String,
            kind: row['kind'] as String,
            status: row['status'] as String,
            createdAt: DateTime.parse(row['createdAt'] as String),
            updatedAt: DateTime.parse(row['updatedAt'] as String),
          ),
        );
  }
  for (final row in (data['flocks'] as List).cast<Map<String, dynamic>>()) {
    await database
        .into(database.flocks)
        .insert(
          FlocksCompanion.insert(
            farmId: row['farmId'] as String,
            id: row['id'] as String,
            name: row['name'] as String,
            initialBirds: row['initialBirds'] as int,
            arrivalDate: DateTime.parse(row['arrivalDate'] as String),
            status: row['status'] as String,
            createdAt: DateTime.parse(row['createdAt'] as String),
            updatedAt: DateTime.parse(row['updatedAt'] as String),
          ),
        );
  }
  for (final row
      in (data['dailyFlockLogs'] as List).cast<Map<String, dynamic>>()) {
    await database
        .into(database.dailyFlockLogs)
        .insert(
          DailyFlockLogsCompanion.insert(
            id: row['id'] as String,
            flockId: row['flockId'] as String,
            logDate: DateTime.parse(row['logDate'] as String),
            mortalityCount: row['mortalityCount'] as int,
            feedKg: row['feedKg'] as double,
            waterLiters: row['waterLiters'] as double,
            temperatureCelsius: Value(row['temperatureCelsius'] as double?),
            liveWeightGainKg: Value(row['liveWeightGainKg'] as double?),
            lastEditedAt: DateTime.parse(row['lastEditedAt'] as String),
          ),
        );
  }
  for (final row
      in (data['flockCloseouts'] as List).cast<Map<String, dynamic>>()) {
    await database
        .into(database.flockCloseouts)
        .insert(
          FlockCloseoutsCompanion.insert(
            id: row['id'] as String,
            flockId: row['flockId'] as String,
            closedAt: DateTime.parse(row['closedAt'] as String),
            soldBirds: row['soldBirds'] as int,
            soldKg: Value(row['soldKg'] as double?),
            incomeRial: Value(row['incomeRial'] as int?),
          ),
        );
  }
  for (final row
      in (data['counterparties'] as List).cast<Map<String, dynamic>>()) {
    await database
        .into(database.counterparties)
        .insert(
          CounterpartiesCompanion.insert(
            id: row['id'] as String,
            name: row['name'] as String,
            phone: Value(row['phone'] as String?),
            note: Value(row['note'] as String?),
            status: row['status'] as String,
            createdAt: DateTime.parse(row['createdAt'] as String),
            updatedAt: DateTime.parse(row['updatedAt'] as String),
          ),
        );
  }
  for (final row
      in (data['financialEntries'] as List).cast<Map<String, dynamic>>()) {
    await database
        .into(database.financialEntries)
        .insert(
          FinancialEntriesCompanion.insert(
            id: row['id'] as String,
            flockId: row['flockId'] as String,
            category: row['category'] as String,
            amountRial: row['amountRial'] as int,
            direction: row['direction'] as String,
            entryDate: DateTime.parse(row['entryDate'] as String),
            paymentMethod: row['paymentMethod'] as String,
            dueDate: Value(
              row['dueDate'] == null
                  ? null
                  : DateTime.parse(row['dueDate'] as String),
            ),
            note: Value(row['note'] as String?),
            createdAt: DateTime.parse(row['createdAt'] as String),
            counterpartyId: Value(row['counterpartyId'] as String?),
            settlementState: Value(row['settlementState'] as String),
          ),
        );
  }
  for (final row
      in (data['settlements'] as List).cast<Map<String, dynamic>>()) {
    await database
        .into(database.settlements)
        .insert(
          SettlementsCompanion.insert(
            id: row['id'] as String,
            direction: row['direction'] as String,
            counterpartyId: Value(row['counterpartyId'] as String?),
            settledOn: DateTime.parse(row['settledOn'] as String),
            amountRial: row['amountRial'] as int,
            method: row['method'] as String,
            note: Value(row['note'] as String?),
            originEntryId: Value(row['originEntryId'] as String?),
            createdAt: DateTime.parse(row['createdAt'] as String),
            updatedAt: DateTime.parse(row['updatedAt'] as String),
          ),
        );
  }
  for (final row
      in (data['settlementAllocations'] as List).cast<Map<String, dynamic>>()) {
    await database
        .into(database.settlementAllocations)
        .insert(
          SettlementAllocationsCompanion.insert(
            id: row['id'] as String,
            settlementId: row['settlementId'] as String,
            financialEntryId: row['financialEntryId'] as String,
            amountRial: row['amountRial'] as int,
          ),
        );
  }
  for (final row in (data['flockSales'] as List).cast<Map<String, dynamic>>()) {
    await database
        .into(database.flockSales)
        .insert(
          FlockSalesCompanion.insert(
            id: row['id'] as String,
            flockId: row['flockId'] as String,
            saleDate: DateTime.parse(row['saleDate'] as String),
            birds: row['birds'] as int,
            totalWeightKg: Value(row['totalWeightKg'] as double?),
            totalAmountRial: row['totalAmountRial'] as int,
            financialEntryId: row['financialEntryId'] as String,
            entryAdopted: Value(row['entryAdopted'] as bool),
            note: Value(row['note'] as String?),
            createdAt: DateTime.parse(row['createdAt'] as String),
            updatedAt: DateTime.parse(row['updatedAt'] as String),
          ),
        );
  }
  for (final row
      in (data['scheduleItems'] as List).cast<Map<String, dynamic>>()) {
    await database
        .into(database.scheduleItems)
        .insert(
          ScheduleItemsCompanion.insert(
            id: row['id'] as String,
            flockId: row['flockId'] as String,
            kind: row['kind'] as String,
            title: row['title'] as String,
            scheduledAt: DateTime.parse(row['scheduledAt'] as String),
            status: row['status'] as String,
            completedAt: Value(
              row['completedAt'] == null
                  ? null
                  : DateTime.parse(row['completedAt'] as String),
            ),
            createdAt: DateTime.parse(row['createdAt'] as String),
            updatedAt: DateTime.parse(row['updatedAt'] as String),
          ),
        );
  }
  for (final row
      in (data['notificationRecords'] as List).cast<Map<String, dynamic>>()) {
    await database
        .into(database.notificationRecords)
        .insert(
          NotificationRecordsCompanion.insert(
            id: row['id'] as String,
            scheduleItemId: row['scheduleItemId'] as String,
            platformNotificationId: row['platformNotificationId'] as int,
            operation: row['operation'] as String,
            createdAt: DateTime.parse(row['createdAt'] as String),
          ),
        );
  }
}
