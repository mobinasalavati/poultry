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
import '../core/database/tables.dart';
import '../core/money/money.dart';
import '../core/security/biometric_service.dart';
import '../core/security/key_store.dart';
import '../core/security/pin_service.dart';
import '../features/authentication/application/auth_controller.dart';
import '../features/backup/application/backup_controller.dart';
import '../features/daily_logs/application/daily_log_controller.dart';
import '../features/daily_logs/data/daily_log_repository.dart';
import '../features/dashboard/application/dashboard_controller.dart';
import '../features/reports/application/report_controller.dart';
import 'app_shell.dart';
import 'app_strings.dart';
import '../features/finance/data/finance_repository.dart';
import '../features/flocks/data/flock_repository.dart';
import '../features/onboarding/application/onboarding_controller.dart';
import '../features/onboarding/presentation/onboarding_screen.dart';
import '../features/schedules/data/schedule_repository.dart';
import '../features/settings/application/settings_controller.dart';
import 'app_theme.dart';

class App extends StatefulWidget {
  const App({super.key});

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  late final Future<_AppSession> _sessionFuture;

  @override
  void initState() {
    super.initState();
    _sessionFuture = _AppSession.open();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.build(),
        locale: const Locale('fa'),
        supportedLocales: const [Locale('fa')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        builder: (context, child) => Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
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
            return _StartupContent(session: snapshot.data!);
          },
        ),
      );
}

final class _StartupContent extends StatefulWidget {
  const _StartupContent({required this.session});

  final _AppSession session;

  @override
  State<_StartupContent> createState() => _StartupContentState();
}

final class _StartupContentState extends State<_StartupContent> {
  var _initialized = false;

  // `widget.session` is a snapshot taken by `_AppSession.open()` *before*
  // onboarding ran, so it always carries the pre-onboarding defaults
  // (`مزرعه` / تومان / biometrics off). These overrides hold the values
  // actually chosen once onboarding completes, re-read from the database
  // rather than trusted from the stale snapshot — see `_refreshAfterOnboarding`.
  String? _farmNameOverride;
  CurrencyUnit? _currencyUnitOverride;
  bool? _biometricEnabledOverride;

  @override
  Widget build(BuildContext context) {
    if (_initialized || widget.session.hasProfile) {
      return AppShell(
        dashboardController: widget.session.dashboardController,
        reportController: widget.session.reportController,
        farmName: _farmNameOverride ?? widget.session.farmName,
        settingsController: widget.session.settingsController,
        backupController: widget.session.backupController,
        currencyUnit: _currencyUnitOverride ?? widget.session.currencyUnit,
        biometricEnabled:
            _biometricEnabledOverride ?? widget.session.biometricEnabled,
      );
    }
    return OnboardingScreen(
      controller: widget.session.onboardingController,
      onCompleted: _refreshAfterOnboarding,
    );
  }

  /// Re-reads the just-written `AppProfiles` row instead of trusting
  /// `widget.session`'s pre-onboarding snapshot. Without this, a farmer who
  /// picks ریال during onboarding would have the rest of the first session
  /// treat every amount as تومان (a 10x error — `displayToRial` multiplies
  /// تومان input by 10) and a chosen biometric preference would appear off
  /// for the whole session despite the database already saying otherwise.
  Future<void> _refreshAfterOnboarding() async {
    final overrides = await loadProfileOverrides(widget.session.database);
    if (!mounted) return;
    setState(() {
      _initialized = true;
      if (overrides != null) {
        _farmNameOverride = overrides.farmName;
        _currencyUnitOverride = overrides.currencyUnit;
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
    required this.farmName,
    required this.currencyUnit,
    required this.biometricEnabled,
  });

  final String farmName;
  final CurrencyUnit currencyUnit;
  final bool biometricEnabled;
}

/// Reads the current `AppProfiles` row (there is at most one) and maps it to
/// [ProfileOverrides], or `null` when onboarding has not run yet.
Future<ProfileOverrides?> loadProfileOverrides(AppDatabase database) async {
  final profile = await (database.select(database.appProfiles)..limit(1))
      .getSingleOrNull();
  if (profile == null) return null;
  return ProfileOverrides(
    farmName: profile.displayName,
    currencyUnit: switch (AppProfileCurrency.parse(profile.currencyUnit)) {
      AppProfileCurrency.toman => CurrencyUnit.toman,
      AppProfileCurrency.rial => CurrencyUnit.rial,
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
    required this.hasProfile,
    required this.farmName,
    required this.currencyUnit,
    required this.biometricEnabled,
    required this.biometricService,
    required this.settingsController,
    required this.backupController,
  });

  final AppDatabase database;
  final SecureKeyStore keyStore;
  final OnboardingController onboardingController;
  final DashboardController dashboardController;
  final ReportController reportController;
  final bool hasProfile;
  final String farmName;
  final CurrencyUnit currencyUnit;
  final bool biometricEnabled;
  final BiometricService biometricService;
  final SettingsController settingsController;
  final BackupController backupController;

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
    final database = AppDatabase(
      EncryptedDatabaseDriver.open(
        file: File('${directory.path}/poultryfarm.sqlite'),
        key: databaseKey,
      ),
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
    final dailyLogController =
        DailyLogController(DriftDailyLogRepository(database));
    final financeRepository = DriftFinanceRepository(database);
    final reportController = ReportController(
      flockRepository: flockRepository,
      dailyLogRepository: dailyLogController.repository,
      financeRepository: financeRepository,
    );
    final dashboardController = DashboardController(
      flockRepository: flockRepository,
      dailyLogController: dailyLogController,
      financeRepository: financeRepository,
      scheduleRepository: DriftScheduleRepository(database),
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
    final backupController = BackupController(
      service: BackupService(
        crypto: BackupCrypto(),
        exportData: () => exportDatabaseData(database),
        replaceData: (data) => replaceDatabaseData(database, data),
        verifyPin: authController.unlockWithPin,
      ),
    );

    return _AppSession(
      database: database,
      keyStore: keyStore,
      onboardingController: onboardingController,
      dashboardController: dashboardController,
      reportController: reportController,
      hasProfile: hasProfile,
      farmName: overrides?.farmName ?? 'مزرعه',
      currencyUnit: overrides?.currencyUnit ?? CurrencyUnit.toman,
      biometricEnabled: overrides?.biometricEnabled ?? false,
      biometricService: biometricService,
      settingsController: settingsController,
      backupController: backupController,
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
  Widget build(BuildContext context) => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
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
                Text(
                  AppStrings.errorStartupHint,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
