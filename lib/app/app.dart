import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:path_provider/path_provider.dart';

import '../core/backup/backup_crypto.dart';
import '../core/backup/backup_service.dart';
import '../core/backup/database_backup_data.dart';
import '../core/database/app_database.dart';
import '../core/database/encrypted_database_driver.dart';
import '../core/database/pre_migration_snapshot.dart';
import '../core/database/tables.dart';
import '../core/licensing/installation_id_store.dart';
import '../core/licensing/license_repository.dart';
import '../core/licensing/license_verifier.dart';
import '../core/licensing/licensing_config.dart';
import '../core/money/money.dart';
import '../core/notifications/notification_scheduler.dart';
import '../core/units/farm_units.dart';
import '../core/security/biometric_service.dart';
import '../core/security/key_store.dart';
import '../core/security/pin_service.dart';
import '../features/authentication/application/auth_controller.dart';
import '../features/authentication/presentation/lock_screen.dart';
import '../features/authentication/presentation/set_new_pin_screen.dart';
import '../features/backup/application/backup_controller.dart';
import '../features/backup/presentation/backup_screen.dart';
import '../features/daily_logs/application/daily_log_controller.dart';
import '../features/daily_logs/data/daily_log_repository.dart';
import '../features/dashboard/application/dashboard_controller.dart';
import '../features/farms/application/farm_controller.dart';
import '../features/farms/application/farm_selection_controller.dart';
import '../features/farms/data/farm_repository.dart';
import '../features/farms/data/farm_selection_store.dart';
import '../features/reports/application/report_controller.dart';
import '../features/sales/data/sales_repository.dart';
import '../features/sales/data/stock_repository.dart';
import '../features/reports/data/all_farms_report_source.dart';
import 'app_shell.dart';
import 'app_strings.dart';
import '../features/finance/data/counterparty_repository.dart';
import '../features/finance/data/finance_repository.dart';
import '../features/finance/data/settlement_repository.dart';
import '../features/flocks/data/flock_repository.dart';
import '../features/licensing/presentation/license_activation_screen.dart';
import '../features/onboarding/application/onboarding_controller.dart';
import '../features/onboarding/presentation/onboarding_screen.dart';
import '../features/schedules/application/schedule_controller.dart';
import '../features/schedules/data/schedule_repository.dart';
import '../features/settings/application/settings_controller.dart';
import '../features/settings/data/text_size_store.dart';
import 'app_theme.dart';
import 'app_text_settings.dart';
import 'app_updates.dart';
import 'app_update_banner.dart';
import 'app_update_prompt.dart';

class App extends StatefulWidget {
  const App({super.key});

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  late final Future<_AppSession> _sessionFuture;
  late final TextSizeStore _textSizeStore;
  // `null` until the session reports whether the license is valid: the updater
  // must not be disabled (which clears a downloaded update) just because the
  // session is still opening.
  final ValueNotifier<bool?> _hasValidLicense = ValueNotifier<bool?>(null);

  @override
  void initState() {
    super.initState();
    _textSizeStore = TextSizeStore(FlutterSecureKeyStore());
    _sessionFuture = _AppSession.open().then(
      (session) {
        if (mounted) _hasValidLicense.value = session.hasValidLicense;
        return session;
      },
      onError: (Object error, StackTrace stackTrace) {
        // A failed startup shows StartupError and must keep the updater off.
        if (mounted) _hasValidLicense.value = false;
        Error.throwWithStackTrace(error, stackTrace);
      },
    );
  }

  @override
  void dispose() {
    _hasValidLicense.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool?>(
    valueListenable: _hasValidLicense,
    builder: (context, hasValidLicense, child) =>
        AppUpdates(enabled: hasValidLicense, child: child!),
    child: AppTextSettings(
      store: _textSizeStore,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.build(),
        locale: const Locale('fa'),
        supportedLocales: const [Locale('fa')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        builder: (context, child) => MediaQuery(
          // App typography owns text sizes, independently of system font scaling.
          // Preserve the other metrics, including keyboard insets and safe areas.
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(
              AppTextSettingsScope.maybeOf(context)!.size.scale,
            ),
          ),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: AppUpdateBanner(child: child ?? const SizedBox.shrink()),
          ),
        ),
        home: FutureBuilder<_AppSession>(
          future: _sessionFuture,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return StartupError(error: snapshot.error!);
            }
            if (!snapshot.hasData) {
              return const _StartupLoading();
            }
            return _StartupContent(
              session: snapshot.data!,
              onLicensed: () => _hasValidLicense.value = true,
            );
          },
        ),
      ),
    ),
  );
}

/// Which screen `_StartupContent` shows at cold start, decided by
/// [resolveStartupRoute].
@visibleForTesting
enum StartupRoute { licenseActivation, onboarding, setNewPin, lock, shell }

/// Pure cold-start routing decision, split out of `_StartupContent.build` so
/// its precedence can be unit-tested without standing up a full `_AppSession`
/// (a real encrypted database plus every feature controller). `build` does
/// nothing but switch on the result.
///
/// Precedence:
/// 1. Fresh install (`!hasProfile && !initialized`):
///    - `!hasValidLicense` -> [StartupRoute.licenseActivation]
///    - `hasValidLicense` -> [StartupRoute.onboarding]
/// 2. Existing profile with cleared PIN (`!hasStoredPin && !unlocked &&
///    !initialized`) -> [StartupRoute.setNewPin]. This is the
///    cleared-secure-storage recovery path (an app-data wipe, or a restore
///    onto a new device). The database encryption key is independent of the
///    PIN, so the data is still readable. It is NOT a backdoor: it requires
///    physical possession of an already-unlocked phone whose secure storage
///    was already wiped, which is strictly weaker than an attacker simply
///    holding the device — do not "fix" it away.
/// 3. Not yet unlocked this launch -> [StartupRoute.lock], so existing farm
///    data (and backup export behind the license screen) stay protected behind
///    the farmer's PIN/biometrics.
/// 4. Unlocked install without a valid license (`!hasValidLicense`) ->
///    [StartupRoute.licenseActivation] (with backup export enabled when
///    `hasProfile == true`).
/// 5. Otherwise -> [StartupRoute.shell].
///
/// The `!unlocked && !initialized` guard on rule 2 is two clauses doing two
/// jobs. `!unlocked` is what actually keeps a just-onboarded farmer (and a
/// farmer who just used `SetNewPinScreen`) out of the set-new-PIN and lock
/// routes for the rest of this launch — both flows set `unlocked = true` in the
/// same `setState`, so once either has run rule 2 and rule 3 are skipped. The
/// `!initialized` clause is belt-and-braces for that same just-onboarded state,
/// AND it is the sole clause deciding the `initialized && !unlocked &&
/// !hasStoredPin` case: it deliberately routes that to [StartupRoute.lock], not
/// [StartupRoute.setNewPin].
///
/// This matters because `hasStoredPin` is a cold-start snapshot captured by
/// `_AppSession.open()`; it is NOT re-read after `_refreshAfterOnboarding` or
/// `SetNewPinScreen`'s `onPinSet`, so within a single launch it can still be a
/// stale `false` for a session that has in fact just written a PIN hash.
///
/// Consequence for the resume-lock follow-up the plan schedules (a
/// `WidgetsBindingObserver` + timeout that sets `_unlocked = false`): that
/// feature MUST first promote `hasStoredPin` to a live/mutable flag — set it
/// `true` alongside `_unlocked` in `_refreshAfterOnboarding` and in
/// `SetNewPinScreen`'s `onPinSet` — otherwise a recovered cleared-storage
/// session (PIN already re-set this launch) would be re-offered "set a new PIN"
/// with no challenge on every resume. Do NOT "simplify" rule 2 by dropping
/// `!initialized`: against a stale `hasStoredPin` that is exactly the hole it
/// closes.
@visibleForTesting
StartupRoute resolveStartupRoute({
  required bool hasProfile,
  required bool hasStoredPin,
  required bool initialized,
  required bool unlocked,
  required bool hasValidLicense,
}) {
  if (!hasProfile && !initialized) {
    if (!hasValidLicense) return StartupRoute.licenseActivation;
    return StartupRoute.onboarding;
  }
  if (!hasStoredPin && !unlocked && !initialized) return StartupRoute.setNewPin;
  if (!unlocked) return StartupRoute.lock;
  if (!hasValidLicense) return StartupRoute.licenseActivation;
  return StartupRoute.shell;
}

final class _StartupContent extends StatefulWidget {
  const _StartupContent({required this.session, required this.onLicensed});

  final _AppSession session;
  final VoidCallback onLicensed;

  @override
  State<_StartupContent> createState() => _StartupContentState();
}

final class _StartupContentState extends State<_StartupContent> {
  var _initialized = false;

  // Cleared once per launch: the farmer has passed the lock (or just chose a
  // PIN in onboarding / the cleared-storage recovery screen, which count as an
  // unlock — see `resolveStartupRoute`). There is no re-lock on background or
  // resume in v1.
  var _unlocked = false;

  late var _licensed = widget.session.hasValidLicense;

  // `widget.session` is a snapshot taken by `_AppSession.open()` *before*
  // onboarding ran, so it always carries the pre-onboarding defaults
  // (تومان / biometrics off). These overrides hold the values
  // actually chosen once onboarding completes, re-read from the database
  // rather than trusted from the stale snapshot — see `_refreshAfterOnboarding`.
  CurrencyUnit? _currencyUnitOverride;
  FeedUnit? _feedUnitOverride;
  WaterUnit? _waterUnitOverride;
  bool? _biometricEnabledOverride;

  @override
  Widget build(BuildContext context) {
    final biometricEnabled =
        _biometricEnabledOverride ?? widget.session.biometricEnabled;
    final route = resolveStartupRoute(
      hasProfile: widget.session.hasProfile,
      hasStoredPin: widget.session.hasStoredPin,
      initialized: _initialized,
      unlocked: _unlocked,
      hasValidLicense: _licensed,
    );
    switch (route) {
      case StartupRoute.licenseActivation:
        return Builder(
          builder: (routeContext) => LicenseActivationScreen(
            repository: widget.session.licenseRepository,
            onActivated: () {
              widget.onLicensed();
              setState(() => _licensed = true);
            },
            onOpenBackup: widget.session.hasProfile
                ? () => Navigator.of(routeContext).push<void>(
                    MaterialPageRoute<void>(
                      builder: (_) => BackupScreen(
                        controller: widget.session.backupController,
                      ),
                    ),
                  )
                : null,
          ),
        );
      case StartupRoute.onboarding:
        return OnboardingScreen(
          controller: widget.session.onboardingController,
          onCompleted: _refreshAfterOnboarding,
        );
      case StartupRoute.setNewPin:
        // Secure storage was cleared but the farm database is intact (its key
        // is independent of the PIN). Let the farmer set a fresh PIN; on
        // success treat it as a completed unlock. NOT a backdoor — see
        // `resolveStartupRoute` and `SetNewPinScreen`'s class comment.
        return SetNewPinScreen(
          authController: widget.session.authController,
          onPinSet: () => setState(() => _unlocked = true),
        );
      case StartupRoute.lock:
        return LockScreen(
          authController: widget.session.authController,
          biometricEnabled: biometricEnabled,
          onUnlocked: () => setState(() => _unlocked = true),
        );
      case StartupRoute.shell:
        return AppUpdatePrompt(
          child: AppShell(
            dashboardController: widget.session.dashboardController,
            reportController: widget.session.reportController,
            selection: widget.session.selection,
            farmController: widget.session.farmController,
            settingsController: widget.session.settingsController,
            backupController: widget.session.backupController,
            authController: widget.session.authController,
            currencyUnit: _currencyUnitOverride ?? widget.session.currencyUnit,
            feedUnit: _feedUnitOverride ?? widget.session.feedUnit,
            waterUnit: _waterUnitOverride ?? widget.session.waterUnit,
            biometricEnabled: biometricEnabled,
          ),
        );
    }
  }

  /// Re-reads the just-written `AppProfiles` row instead of trusting
  /// `widget.session`'s pre-onboarding snapshot. Without this, a farmer who
  /// picks ریال during onboarding would have the rest of the first session
  /// treat every amount as تومان (a 10x error — `displayToRial` multiplies
  /// تومان input by 10) and a chosen biometric preference would appear off
  /// for the whole session despite the database already saying otherwise.
  Future<void> _refreshAfterOnboarding() async {
    final overrides = await loadProfileOverrides(widget.session.database);
    // Onboarding created the first farm and stored it as the selection; start
    // following it so the shell opens on that farm.
    await widget.session.selection.start();
    if (!mounted) return;
    setState(() {
      _initialized = true;
      // The farmer just chose their PIN in onboarding; do not immediately
      // turn around and demand it on the lock screen.
      _unlocked = true;
      if (overrides != null) {
        _currencyUnitOverride = overrides.currencyUnit;
        _feedUnitOverride = overrides.feedUnit;
        _waterUnitOverride = overrides.waterUnit;
        _biometricEnabledOverride = overrides.biometricEnabled;
      }
    });
  }
}

/// The farmer-editable subset of a single `AppProfiles` row, mapped to the
/// display-ready types `_AppSession`/`AppShell` use. Shared by
/// `_AppSession.open()` (the pre-onboarding read) and
/// `_StartupContentState._refreshAfterOnboarding` (the post-onboarding
/// re-read) so both paths parse `currencyUnit` identically — see plan-011's
/// final review, Critical 1.
final class ProfileOverrides {
  const ProfileOverrides({
    required this.currencyUnit,
    required this.feedUnit,
    required this.waterUnit,
    required this.biometricEnabled,
  });

  final CurrencyUnit currencyUnit;
  final FeedUnit feedUnit;
  final WaterUnit waterUnit;
  final bool biometricEnabled;
}

/// Reads the current `AppProfiles` row (there is at most one) and maps it to
/// [ProfileOverrides], or `null` when onboarding has not run yet.
Future<ProfileOverrides?> loadProfileOverrides(AppDatabase database) async {
  final profile = await (database.select(
    database.appProfiles,
  )..limit(1)).getSingleOrNull();
  if (profile == null) return null;
  return ProfileOverrides(
    currencyUnit: switch (AppProfileCurrency.parse(profile.currencyUnit)) {
      AppProfileCurrency.toman => CurrencyUnit.toman,
      AppProfileCurrency.rial => CurrencyUnit.rial,
    },
    feedUnit: switch (AppProfileFeedUnit.parse(profile.feedUnit)) {
      AppProfileFeedUnit.kilogram => FeedUnit.kilogram,
      AppProfileFeedUnit.gram => FeedUnit.gram,
      AppProfileFeedUnit.tonne => FeedUnit.tonne,
    },
    waterUnit: switch (AppProfileWaterUnit.parse(profile.waterUnit)) {
      AppProfileWaterUnit.liter => WaterUnit.liter,
      AppProfileWaterUnit.milliliter => WaterUnit.milliliter,
    },
    biometricEnabled: profile.biometricEnabled,
  );
}

final class _AppSession {
  _AppSession({
    required this.database,
    required this.keyStore,
    required this.onboardingController,
    required this.dashboardController,
    required this.reportController,
    required this.selection,
    required this.farmController,
    required this.hasProfile,
    required this.hasStoredPin,
    required this.currencyUnit,
    required this.feedUnit,
    required this.waterUnit,
    required this.biometricEnabled,
    required this.biometricService,
    required this.authController,
    required this.settingsController,
    required this.backupController,
    required this.licenseRepository,
    required this.hasValidLicense,
  });

  final AppDatabase database;
  final SecureKeyStore keyStore;
  final OnboardingController onboardingController;
  final DashboardController dashboardController;
  final ReportController reportController;
  final FarmSelectionController selection;
  final FarmController farmController;
  final bool hasProfile;

  /// Whether secure storage currently holds a PIN hash. `false` with a
  /// [hasProfile] of `true` means the storage was cleared out from under an
  /// existing install — see [resolveStartupRoute]'s set-new-PIN branch.
  final bool hasStoredPin;
  final CurrencyUnit currencyUnit;
  final FeedUnit feedUnit;
  final WaterUnit waterUnit;
  final bool biometricEnabled;
  final BiometricService biometricService;
  final AuthController authController;
  final SettingsController settingsController;
  final BackupController backupController;
  final LicenseRepository licenseRepository;
  final bool hasValidLicense;

  static Future<_AppSession> open() async {
    final keyStore = FlutterSecureKeyStore();
    final storedKey = await keyStore.read(
      OnboardingController.databaseKeyStorageKey,
    );
    final databaseKey = storedKey ?? _newDatabaseKey();
    if (storedKey == null) {
      await keyStore.write(
        OnboardingController.databaseKeyStorageKey,
        databaseKey,
      );
    }
    final directory = await getApplicationDocumentsDirectory();
    final databaseFile = File('${directory.path}/poultryfarm.sqlite');
    await snapshotBeforeMigration(
      file: databaseFile,
      key: databaseKey,
      targetVersion: AppDatabase.currentSchemaVersion,
    );
    final database = AppDatabase(
      EncryptedDatabaseDriver.open(file: databaseFile, key: databaseKey),
    );
    final overrides = await loadProfileOverrides(database);
    final hasProfile = overrides != null;
    final biometricService = LocalBiometricService();
    final pinService = PinService();
    final onboardingController = OnboardingController(
      database: database,
      keyStore: keyStore,
      pinService: pinService,
      biometricService: biometricService,
    );
    final flockRepository = DriftFlockRepository(database);
    final dailyLogController = DailyLogController(
      DriftDailyLogRepository(database),
    );
    final financeRepository = DriftFinanceRepository(database);
    final farmRepository = DriftFarmRepository(database);
    final selection = FarmSelectionController(
      farms: farmRepository,
      store: DriftFarmSelectionStore(database),
    );
    final stockRepository = DriftStockRepository(database);
    final reportController = ReportController(
      stockRepository: stockRepository,
      flockRepository: flockRepository,
      dailyLogRepository: dailyLogController.repository,
      financeRepository: financeRepository,
      farmRepository: farmRepository,
      allFarmsSource: DriftAllFarmsReportSource(database),
    );
    final notificationService = LocalNotificationService();
    try {
      await notificationService.initialize();
    } catch (_) {
      // A notification-platform failure must never stop the app from opening;
      // reminders simply won't fire until the next successful init.
    }
    final scheduleRepository = DriftScheduleRepository(database);
    final scheduleController = ScheduleController(
      repository: scheduleRepository,
      scheduler: NotificationScheduler(notificationService),
      farmLabelFor: farmRepository.notificationLabelForFlock,
    );
    final dashboardController = DashboardController(
      stockRepository: stockRepository,
      salesRepository: DriftSalesRepository(database),
      counterpartyRepository: DriftCounterpartyRepository(database),
      settlementRepository: DriftSettlementRepository(database),
      flockRepository: flockRepository,
      dailyLogController: dailyLogController,
      financeRepository: financeRepository,
      scheduleRepository: scheduleRepository,
      scheduleController: scheduleController,
    );
    final settingsController = SettingsController(
      database: database,
      biometricService: biometricService,
    );
    final authController = AuthController(
      keyStore: keyStore,
      pinService: pinService,
      biometricService: biometricService,
    );
    final storedPin = await keyStore.read(AuthController.pinStorageKey);
    // Without a profile there is no farm yet; onboarding creates it and
    // `_refreshAfterOnboarding` starts the selection afterwards.
    if (hasProfile) await selection.start();
    final backupController = BackupController(
      service: BackupService(
        crypto: BackupCrypto(),
        exportData: () => exportDatabaseData(database),
        replaceData: (data) => replaceDatabaseData(database, data),
        verifyPin: authController.unlockWithPin,
      ),
    );
    final installationId = await InstallationIdStore(keyStore).getOrCreate();
    final licenseRepository = LocalLicenseRepository(
      keyStore: keyStore,
      verifier: LicenseVerifier(embeddedLicensePublicKey()),
      installationId: installationId,
    );
    final hasValidLicense = await licenseRepository.hasValidActivation();

    return _AppSession(
      database: database,
      keyStore: keyStore,
      onboardingController: onboardingController,
      dashboardController: dashboardController,
      reportController: reportController,
      selection: selection,
      farmController: FarmController(farmRepository),
      hasProfile: hasProfile,
      hasStoredPin: storedPin != null,
      currencyUnit: overrides?.currencyUnit ?? CurrencyUnit.toman,
      feedUnit: overrides?.feedUnit ?? FeedUnit.kilogram,
      waterUnit: overrides?.waterUnit ?? WaterUnit.liter,
      biometricEnabled: overrides?.biometricEnabled ?? false,
      biometricService: biometricService,
      authController: authController,
      settingsController: settingsController,
      backupController: backupController,
      licenseRepository: licenseRepository,
      hasValidLicense: hasValidLicense,
    );
  }

  static String _newDatabaseKey() {
    final bytes = List<int>.generate(32, (_) => Random.secure().nextInt(256));
    return base64Url.encode(bytes);
  }
}

final class _StartupLoading extends StatelessWidget {
  const _StartupLoading();

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}

final class StartupError extends StatelessWidget {
  const StartupError({required this.error, super.key});

  final Object error;

  @override
  Widget build(BuildContext context) {
    // The raw error is deliberately not shown to the farmer; it is developer
    // detail. Keep it reachable in debug output only.
    assert(() {
      debugPrint('Startup failed: $error');
      return true;
    }());
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  AppStrings.errorStartupFailed,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                Text(AppStrings.errorStartupHint, textAlign: TextAlign.center),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
