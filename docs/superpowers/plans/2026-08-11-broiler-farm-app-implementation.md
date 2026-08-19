# Broiler Farm App Implementation Plan

> phased-delivery: stage=phase-plan planning_baseline=unknown roadmap=unknown

**Goal:** Build a paid, Persian-only, Android-first Flutter application that lets one farmer manage one active broiler flock, daily records, finances, reminders, encrypted local data, transferable licensing, and portable encrypted backups without cloud farm-data storage.

**Architecture:** Use a layered Flutter application with Persian RTL widgets, Riverpod feature state, domain use cases, repository interfaces, Drift over encrypted SQLite, and explicit Android platform adapters. Keep farm data entirely local; isolate licensing, backup cryptography, authentication, and notifications behind interfaces so a future iPhone client can reuse domain models and the backup format.

**Tech Stack:** Flutter/Dart; Riverpod; Drift; SQLCipher-compatible SQLite adapter selected during Task 1; `flutter_secure_storage`; `local_auth`; `flutter_local_notifications`; `timezone`; `file_picker`; `shamsi_date` or a verified equivalent; Persian font assets; `cryptography` or a verified equivalent for authenticated backup encryption and signed license verification.

## Global Constraints

- The first release is a paid, Persian-only, Android-first mobile application for small and medium-scale broiler farmers in Iran.
- Broiler workflow only; layer/egg production is deferred.
- One active flock at a time; completed flock history is retained.
- One primary user per device; multi-user access is deferred.
- Android phone first; an iPhone client is planned later.
- Persian-only interface with right-to-left layout.
- Iran-first localization with Jalali date display and farmer-selectable تومان/ریال display.
- Fully local farm data; no cloud storage, cloud account, or synchronization in v1.
- Local account protected by a PIN, with optional biometric unlock and PIN fallback.
- Encrypted, password-protected local backup and restore.
- Local notifications for important health, medication, and financial reminders while the app is closed.
- Paid direct APK distribution through the product website or sales channel.
- Transferable device license; daily app use remains offline after activation.
- Store all monetary amounts as integer ریال and convert only for display.
- Never claim FCR without valid live-weight-gain data.
- A license failure must never delete or lock farm records in a way that prevents export or recovery.
- No widget may issue raw database queries; feature code uses application services and repositories.
- Every task must preserve the existing Persian copy exactly where the spec names a user-facing phrase, including `اطلاعات کافی نیست`, `ثبت امروز`, and `ذخیره`.

---

## File and module map

The repository starts without application source, so the implementation creates the following focused structure:

```text
pubspec.yaml                         # Flutter dependencies and assets
analysis_options.yaml                # strict Dart analysis rules
android/                              # Flutter Android host and manifest permissions
assets/fonts/Vazirmatn-Regular.ttf   # Persian UI font
assets/fonts/Vazirmatn-Bold.ttf
lib/main.dart                         # secure app bootstrap
lib/app/app.dart                       # ProviderScope, MaterialApp, routing shell
lib/app/app_theme.dart                 # RTL-friendly theme and touch-size constants
lib/app/app_strings.dart               # Persian v1 copy constants
lib/core/clock.dart                    # injectable time source
lib/core/ids.dart                      # UUID generation and value objects
lib/core/result.dart                   # typed success/failure result
lib/core/validation.dart               # shared validation primitives
lib/core/security/key_store.dart       # secure key storage interface
lib/core/security/pin_service.dart     # PIN hashing and verification interface
lib/core/security/biometric_service.dart
lib/core/database/app_database.dart    # Drift database and migrations
lib/core/database/tables.dart          # Drift table definitions
lib/core/database/database_providers.dart
lib/core/backup/backup_format.dart      # versioned portable DTOs
lib/core/backup/backup_crypto.dart      # password-based authenticated encryption
lib/core/backup/backup_service.dart    # export/import orchestration
lib/core/notifications/notification_service.dart
lib/core/notifications/notification_scheduler.dart
lib/core/licensing/license_models.dart
lib/core/licensing/license_verifier.dart
lib/core/licensing/license_repository.dart
lib/core/date/jalali_date_service.dart
lib/core/money/money.dart
lib/features/onboarding/domain/onboarding_models.dart
lib/features/onboarding/application/onboarding_controller.dart
lib/features/onboarding/presentation/onboarding_screen.dart
lib/features/authentication/application/auth_controller.dart
lib/features/authentication/presentation/pin_screen.dart
lib/features/flocks/domain/flock_models.dart
lib/features/flocks/domain/flock_calculations.dart
lib/features/flocks/domain/flock_validators.dart
lib/features/flocks/data/flock_repository.dart
lib/features/flocks/application/flock_controller.dart
lib/features/flocks/presentation/flock_create_screen.dart
lib/features/flocks/presentation/flock_history_screen.dart
lib/features/daily_logs/domain/daily_log_models.dart
lib/features/daily_logs/domain/daily_log_validators.dart
lib/features/daily_logs/data/daily_log_repository.dart
lib/features/daily_logs/application/daily_log_controller.dart
lib/features/daily_logs/presentation/daily_log_screen.dart
lib/features/finance/domain/finance_models.dart
lib/features/finance/domain/finance_calculations.dart
lib/features/finance/data/finance_repository.dart
lib/features/finance/application/finance_controller.dart
lib/features/finance/presentation/finance_screen.dart
lib/features/schedules/domain/schedule_models.dart
lib/features/schedules/domain/schedule_generator.dart
lib/features/schedules/data/schedule_repository.dart
lib/features/schedules/application/schedule_controller.dart
lib/features/schedules/presentation/schedule_screen.dart
lib/features/dashboard/application/dashboard_controller.dart
lib/features/dashboard/presentation/dashboard_screen.dart
lib/features/settings/presentation/settings_screen.dart
lib/features/licensing/presentation/license_activation_screen.dart
lib/features/backup/presentation/backup_screen.dart
test/core/...                            # pure unit tests
 test/features/...                        # feature unit/widget tests
tool/license_issuer/bin/license_issuer.dart # offline admin-side signed-license CLI
tool/license_issuer/test/...             # license issuer tests
```

The exact generated Drift files remain under the project’s generated-code convention and are not hand-edited.

---

### Task 1: Bootstrap the Flutter project and lock the platform package boundary

**Files:**
- Create: `pubspec.yaml`
- Create: `analysis_options.yaml`
- Create: `lib/main.dart`
- Create: `lib/app/app.dart`
- Create: `lib/app/app_theme.dart`
- Create: `lib/app/app_strings.dart`
- Create: `test/smoke_test.dart`
- Create: `assets/fonts/Vazirmatn-Regular.ttf`
- Create: `assets/fonts/Vazirmatn-Bold.ttf`
- Create or modify: `android/app/src/main/AndroidManifest.xml`

**Interfaces:**
- Produces `AppTheme.build()` returning `ThemeData` with RTL-compatible typography and minimum 56dp primary controls.
- Produces `AppStrings.insufficientData == 'اطلاعات کافی نیست'`, `AppStrings.logToday == 'ثبت امروز'`, and `AppStrings.save == 'ذخیره'`.
- Produces a `ProviderScope` root and an `App` widget that can later receive providers without changing `main.dart`.

- [ ] **Step 1: Create the Flutter Android project shell**

Run:

```bash
flutter create --platforms=android --project-name broiler_farm_app .
```

Expected: Android host files, `pubspec.yaml`, `lib/`, and a runnable Flutter project are created without adding iOS as a v1 build target.

- [ ] **Step 2: Add and verify the declared package set**

Add the following packages using the current mutually compatible releases, then run `flutter pub get`:

```bash
flutter pub add flutter_riverpod drift sqlite3 flutter_secure_storage local_auth flutter_local_notifications timezone file_picker shamsi_date cryptography uuid intl
flutter pub add --dev drift_dev build_runner flutter_test mocktail
```

Before committing the dependency set, compile a minimal encrypted SQLite open/close test using the maintained SQLCipher-compatible adapter available for the current Drift/SQLite versions. Keep the application-facing boundary named `EncryptedDatabaseDriver`; the rest of the app must not import a package-specific SQLCipher API. Do not proceed with an unencrypted fallback in release configuration.

- [ ] **Step 3: Configure strict analysis and Persian assets**

Configure `analysis_options.yaml` to enable strict type checking, avoid implicit dynamic values in application code, and keep generated Drift code excluded from manual lint requirements. Declare both Vazirmatn fonts and the Persian locale in `pubspec.yaml`.

- [ ] **Step 4: Add the app shell and smoke test**

Create the minimal shell:

```dart
class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.build(),
        locale: const Locale('fa'),
        supportedLocales: const [Locale('fa')],
        home: const Scaffold(body: SizedBox.shrink()),
      );
}
```

Create a smoke test that pumps `App`, asserts a `MaterialApp` exists, and asserts `Directionality.of(context) == TextDirection.rtl` after the app shell is configured.

- [ ] **Step 5: Configure Android notification and file permissions without network permissions**

Add only the Android permissions required for local notifications, boot rescheduling, exact-alarm behavior where supported, and biometric/device security. Do not add `INTERNET` for farm data. Document in the manifest comments why each permission exists.

- [ ] **Step 6: Run the foundation checks**

Run:

```bash
flutter analyze
flutter test test/smoke_test.dart
```

Expected: analysis has no errors and the smoke test passes.

- [ ] **Step 7: Commit the independently runnable shell**

```bash
git add pubspec.yaml analysis_options.yaml lib/main.dart lib/app android assets test/smoke_test.dart
git commit -m "chore: bootstrap Persian Flutter app shell"
```

---

### Task 2: Build the domain primitives and calculation engine with TDD

**Files:**
- Create: `lib/core/clock.dart`
- Create: `lib/core/ids.dart`
- Create: `lib/core/result.dart`
- Create: `lib/core/validation.dart`
- Create: `lib/core/money/money.dart`
- Create: `lib/features/flocks/domain/flock_models.dart`
- Create: `lib/features/flocks/domain/flock_calculations.dart`
- Create: `lib/features/flocks/domain/flock_validators.dart`
- Create: `lib/features/daily_logs/domain/daily_log_models.dart`
- Create: `lib/features/daily_logs/domain/daily_log_validators.dart`
- Create: `lib/features/finance/domain/finance_models.dart`
- Create: `lib/features/finance/domain/finance_calculations.dart`
- Test: `test/core/money/money_test.dart`
- Test: `test/features/flocks/domain/flock_calculations_test.dart`
- Test: `test/features/flocks/domain/flock_validators_test.dart`
- Test: `test/features/daily_logs/domain/daily_log_validators_test.dart`
- Test: `test/features/finance/domain/finance_calculations_test.dart`

**Interfaces:**
- `class MoneyRial { const MoneyRial(this.value); final int value; }`
- `MoneyRial displayToRial({required int amount, required CurrencyUnit unit})` and `int rialToDisplay(MoneyRial amount, CurrencyUnit unit)`.
- `int liveBirds({required int initialBirds, required Iterable<int> mortalityCounts})`.
- `double? fcr({required double totalFeedKg, required double? liveWeightGainKg})`.
- `double? costPerKg({required MoneyRial expenses, required double? soldKg})`.
- `double? costPerBird({required MoneyRial expenses, required int? soldBirds})`.
- `ValidationResult validateDailyLog({required int currentLiveBirds, required DailyLogDraft draft})`.
- `class FlockMetrics { final int liveBirds; final int cumulativeMortality; final double feedPerLiveBirdKg; final double? fcr; }`.

- [ ] **Step 1: Write failing money and calculation tests**

Cover exact conversion and insufficient-data behavior:

```dart
test('converts entered toman to canonical rial', () {
  expect(displayToRial(amount: 1250, unit: CurrencyUnit.toman).value, 12500);
});

test('does not calculate FCR without positive live-weight gain', () {
  expect(fcr(totalFeedKg: 1000, liveWeightGainKg: null), isNull);
  expect(fcr(totalFeedKg: 1000, liveWeightGainKg: 0), isNull);
});
```

Also test `liveBirds` with zero mortality, cumulative mortality, and a result that would become negative; test profit with income below expenses; test cost per kg/bird with null and zero denominators.

- [ ] **Step 2: Run the focused tests and verify failure**

Run:

```bash
flutter test test/core/money/money_test.dart test/features/flocks/domain/flock_calculations_test.dart test/features/finance/domain/finance_calculations_test.dart
```

Expected: FAIL because the value objects and calculation functions do not exist.

- [ ] **Step 3: Implement the minimal calculation primitives**

Use integer ریال for storage/display conversion. Return nullable metrics for missing or non-positive denominators, never zero as a substitute for missing data. Throw no UI exceptions from pure calculations; return typed validation results for invalid user input.

- [ ] **Step 4: Write failing validation tests**

Test that daily mortality greater than current live birds fails, negative quantities fail, negative temperature is allowed only when physically plausible, and duplicate dates are represented as an edit rather than a new domain record. Test the one-active-flock rule with zero and one existing active flock.

- [ ] **Step 5: Implement validators and model types**

Use immutable Dart models with explicit units and enums. Keep machine dates as stable `DateTime`/ISO-compatible values; only the presentation date service renders Jalali text.

- [ ] **Step 6: Run all domain tests and commit**

Run:

```bash
flutter test test/core test/features/flocks/domain test/features/daily_logs/domain test/features/finance/domain
```

Expected: PASS. Commit:

```bash
git add lib/core lib/features/flocks/domain lib/features/daily_logs/domain lib/features/finance/domain test/core test/features/flocks/domain test/features/daily_logs/domain test/features/finance/domain
git commit -m "feat: add flock and finance domain rules"
```

---

### Task 3: Create the encrypted Drift schema and repositories

**Files:**
- Create: `lib/core/database/tables.dart`
- Create: `lib/core/database/app_database.dart`
- Create: `lib/core/database/database_providers.dart`
- Create: `lib/features/flocks/data/flock_repository.dart`
- Create: `lib/features/daily_logs/data/daily_log_repository.dart`
- Create: `lib/features/finance/data/finance_repository.dart`
- Create: `lib/features/schedules/data/schedule_repository.dart`
- Test: `test/core/database/database_schema_test.dart`
- Test: `test/features/flocks/data/flock_repository_test.dart`
- Test: `test/features/daily_logs/data/daily_log_repository_test.dart`
- Test: `test/features/finance/data/finance_repository_test.dart`

**Interfaces:**
- `abstract interface class FlockRepository { Future<Flock> create(FlockDraft draft); Future<Flock?> active(); Future<List<Flock>> history(); Future<void> complete(FlockCloseout closeout); }`
- `abstract interface class DailyLogRepository { Future<DailyLog?> forDate(FlockId flockId, DateTime date); Future<void> upsert(DailyLogDraft draft); Stream<List<DailyLog>> watch(FlockId flockId); }`
- `abstract interface class FinanceRepository { Future<void> save(FinancialEntryDraft draft); Stream<FinanceSummary> watchSummary(FlockId flockId); }`
- `AppDatabase.open({required String encryptionKey})` opens only the selected encrypted driver and runs migrations.

- [ ] **Step 1: Write failing schema tests**

Test that the database can open with a generated key, close, reopen with the same key, and reject a different key. Test unique `(flock_id, log_date)` behavior and at-most-one active flock behavior inside a transaction.

- [ ] **Step 2: Run schema tests and verify failure**

Run:

```bash
flutter test test/core/database/database_schema_test.dart
```

Expected: FAIL because the Drift tables and encrypted database opener do not exist.

- [ ] **Step 3: Define the Drift tables**

Create tables for `AppProfile`, `Flocks`, `FlockCloseouts`, `DailyFlockLogs`, `FinancialEntries`, `Payments`, `ScheduleItems`, `NotificationRecords`, and `BackupRecords`. Use UUID text columns, integer ریال values, explicit enum serialization, foreign keys, timestamps, and a unique composite index on flock/date.

- [ ] **Step 4: Implement the encrypted database opener and migrations**

Implement `AppDatabase.open` using the `EncryptedDatabaseDriver` selected in Task 1. Apply the key before reading application tables, enable foreign keys, and ensure the driver is closed on app shutdown. Add a migration test for the first schema version and any subsequent migration created during implementation.

- [ ] **Step 5: Implement repositories and transaction boundaries**

`create` must reject a second active flock. `DailyLogRepository.upsert` must update the existing flock/date row and `last_edited_at`; it must not create a duplicate. Flock completion must write closeout and status changes in one transaction. Finance summary queries must return canonical ریال and nullable cost metrics.

- [ ] **Step 6: Run database and repository tests**

Run:

```bash
dart run build_runner build --delete-conflicting-outputs
flutter test test/core/database test/features/flocks/data test/features/daily_logs/data test/features/finance/data
```

Expected: generated Drift code is current and all database tests pass.

- [ ] **Step 7: Commit the local persistence layer**

```bash
git add lib/core/database lib/features/flocks/data lib/features/daily_logs/data lib/features/finance/data lib/features/schedules/data test/core/database test/features/flocks/data test/features/daily_logs/data test/features/finance/data
 git commit -m "feat: add encrypted local Drift persistence"
```

---

### Task 4: Implement local security, onboarding, and transferable license verification

**Files:**
- Create: `lib/core/security/key_store.dart`
- Create: `lib/core/security/pin_service.dart`
- Create: `lib/core/security/biometric_service.dart`
- Create: `lib/core/licensing/license_models.dart`
- Create: `lib/core/licensing/license_verifier.dart`
- Create: `lib/core/licensing/license_repository.dart`
- Create: `lib/features/onboarding/domain/onboarding_models.dart`
- Create: `lib/features/onboarding/application/onboarding_controller.dart`
- Create: `lib/features/authentication/application/auth_controller.dart`
- Create: `lib/features/licensing/presentation/license_activation_screen.dart`
- Create: `lib/features/onboarding/presentation/onboarding_screen.dart`
- Create: `lib/features/authentication/presentation/pin_screen.dart`
- Create: `tool/license_issuer/bin/license_issuer.dart`
- Test: `test/core/security/pin_service_test.dart`
- Test: `test/core/licensing/license_verifier_test.dart`
- Test: `test/features/onboarding/onboarding_controller_test.dart`
- Test: `tool/license_issuer/test/license_issuer_test.dart`

**Interfaces:**
- `abstract interface class SecureKeyStore { Future<void> write(String key, List<int> value); Future<List<int>?> read(String key); Future<void> delete(String key); }`
- `abstract interface class PinService { Future<PinHash> hash(String pin); Future<bool> verify(String pin, PinHash stored); }`
- `abstract interface class BiometricService { Future<bool> canAuthenticate(); Future<bool> authenticate(); }`
- `LicenseVerificationResult verifyLicense({required SignedLicense license, required String installationId, required DateTime now});`
- `Future<SignedLicense> issueLicense(LicensePayload payload, SigningKey key);`
- `Future<SignedTransferToken> issueTransferToken(TransferPayload payload, SigningKey key);`

- [ ] **Step 1: Write failing PIN and license tests**

Test that the same PIN verifies, a wrong PIN fails, the stored value is not plaintext, a valid signed license verifies offline, a modified payload fails signature verification, an unsupported entitlement fails, and a valid transfer token permits a replacement installation. Use test-only keys; never commit a production private key.

- [ ] **Step 2: Run focused security tests and verify failure**

Run:

```bash
flutter test test/core/security/pin_service_test.dart test/core/licensing/license_verifier_test.dart
 dart test tool/license_issuer/test/license_issuer_test.dart
```

Expected: FAIL because security and license interfaces are not implemented.

- [ ] **Step 3: Implement PIN and secure-key adapters**

Use a salted, slow password hash for PINs. Generate the database key randomly once, store it through `SecureKeyStore`, and never place it in Drift. The biometric adapter may release access through the platform API but must retain PIN fallback.

- [ ] **Step 4: Define the signed license format**

Use a versioned JSON payload containing `licenseId`, `productId`, `customerReference`, `entitlement`, `issuedAt`, `activationAllowance`, and optional `expiresAt`. Sign the canonical serialized payload. The APK contains only the public verification key. Transfer tokens contain `licenseId`, source installation identifier when available, destination installation allowance, issue time, and a unique token ID.

- [ ] **Step 5: Implement the admin-side issuer as a separate CLI**

`tool/license_issuer` signs licenses and transfer tokens using a private key supplied at runtime from an operator-controlled file or environment variable. The private key is never bundled with Flutter assets and never checked into source control. The mobile app only verifies signatures.

- [ ] **Step 6: Implement onboarding and activation state**

On first launch, create the local profile, set the PIN, optionally enable biometrics, choose تومان/ریال, initialize the encrypted database key, and require a valid paid license before entering the main app. On activation failure, preserve the profile and all local data and show Persian recovery instructions.

- [ ] **Step 7: Run security tests and commit**

Run:

```bash
flutter test test/core/security test/core/licensing test/features/onboarding tool/license_issuer/test
flutter analyze
```

Expected: PASS with no secrets in the repository. Commit:

```bash
git add lib/core/security lib/core/licensing lib/features/onboarding lib/features/authentication lib/features/licensing tool/license_issuer test/core/security test/core/licensing test/features/onboarding
 git commit -m "feat: add local authentication and offline license verification"
```

---

### Task 5: Implement flock lifecycle, daily logging, and derived metrics

**Files:**
- Modify: `lib/features/flocks/application/flock_controller.dart`
- Create: `lib/features/daily_logs/application/daily_log_controller.dart`
- Create: `lib/features/flocks/presentation/flock_create_screen.dart`
- Create: `lib/features/flocks/presentation/flock_history_screen.dart`
- Create: `lib/features/daily_logs/presentation/daily_log_screen.dart`
- Test: `test/features/flocks/application/flock_controller_test.dart`
- Test: `test/features/daily_logs/application/daily_log_controller_test.dart`
- Test: `test/features/daily_logs/presentation/daily_log_screen_test.dart`

**Interfaces:**
- `Future<Flock> createActiveFlock(FlockDraft draft)`.
- `Future<void> completeActiveFlock(FlockCloseout closeout)`.
- `Future<void> saveDailyLog(DailyLogDraft draft)`.
- `Stream<FlockMetrics> watchMetrics(FlockId flockId)`.

- [ ] **Step 1: Write failing controller tests**

Test create-flock success, second-active-flock rejection, completion retaining history, daily upsert for the current date, mortality validation, and metrics refresh after a save. Test a draft surviving a simulated repository failure.

- [ ] **Step 2: Run controller tests and verify failure**

Run:

```bash
flutter test test/features/flocks/application test/features/daily_logs/application
```

Expected: FAIL because controllers and providers are not implemented.

- [ ] **Step 3: Implement lifecycle controllers**

Use Riverpod providers to inject repositories, `Clock`, and validation services. Keep source records in repositories and calculate summaries from persisted records. Do not persist derived metrics as authoritative values.

- [ ] **Step 4: Implement large-touch flock and daily screens**

Create Persian RTL forms with one metric per card, 56–64dp minimum primary controls, numeric inputs/steppers, visible units, draft restoration, and a review card before `ذخیره`. Show `اطلاعات کافی نیست` whenever FCR or cost metrics lack required data.

- [ ] **Step 5: Add widget tests for the daily flow**

Pump the screen with fake repositories, enter mortality/feed/water/temperature, tap `ذخیره`, assert the repository receives the draft, and assert the widget reports local success. Assert that the primary button meets the configured minimum size and that RTL direction is active.

- [ ] **Step 6: Run feature tests and commit**

Run:

```bash
flutter test test/features/flocks test/features/daily_logs
flutter analyze
```

Expected: PASS. Commit:

```bash
git add lib/features/flocks lib/features/daily_logs test/features/flocks test/features/daily_logs
 git commit -m "feat: add flock lifecycle and daily logging"
```

---

### Task 6: Implement Persian RTL navigation and dashboard

**Files:**
- Modify: `lib/app/app.dart`
- Modify: `lib/app/app_theme.dart`
- Modify: `lib/app/app_strings.dart`
- Create: `lib/features/dashboard/application/dashboard_controller.dart`
- Create: `lib/features/dashboard/presentation/dashboard_screen.dart`
- Create: `lib/features/settings/presentation/settings_screen.dart`
- Create: `lib/core/date/jalali_date_service.dart`
- Test: `test/core/date/jalali_date_service_test.dart`
- Test: `test/features/dashboard/dashboard_controller_test.dart`
- Test: `test/features/dashboard/dashboard_screen_test.dart`

**Interfaces:**
- `String formatJalali(DateTime date)`.
- `class DashboardState { final Flock? activeFlock; final FlockMetrics? metrics; final List<ScheduleSummary> urgentSchedules; final PaymentSummary paymentSummary; final bool backupRecommended; }`.
- `Stream<DashboardState> watchDashboard()`.

- [ ] **Step 1: Write failing Jalali and dashboard tests**

Test known Gregorian-to-Jalali conversions, Persian display formatting, active flock/live-bird display, overdue payment priority, upcoming reminder display, and no-active-flock onboarding state.

- [ ] **Step 2: Run tests and verify failure**

Run:

```bash
flutter test test/core/date test/features/dashboard
```

Expected: FAIL because the date service and dashboard providers are absent.

- [ ] **Step 3: Implement Jalali rendering and app navigation**

Keep storage and calculations on stable machine dates. Render Persian calendar dates only through `JalaliDateService`. Build the four Persian areas: `داشبورد`, `ثبت روزانه`, `مالی`, and `گله و برنامه‌ها`, with large labeled navigation controls rather than icon-only navigation.

- [ ] **Step 4: Implement dashboard priority rules**

Order dashboard cards as: today’s missing log, overdue health/medication item, overdue payment, upcoming reminder, active flock metrics, and backup recommendation. Keep all cards usable when notifications are denied.

- [ ] **Step 5: Run widget tests and commit**

Run:

```bash
flutter test test/core/date test/features/dashboard
flutter analyze
```

Expected: PASS. Commit:

```bash
git add lib/app lib/core/date lib/features/dashboard lib/features/settings test/core/date test/features/dashboard
 git commit -m "feat: add Persian dashboard and navigation"
```

---

### Task 7: Implement bookkeeping, payments, and profitability UI

**Files:**
- Modify: `lib/features/finance/domain/finance_models.dart`
- Modify: `lib/features/finance/domain/finance_calculations.dart`
- Modify: `lib/features/finance/data/finance_repository.dart`
- Create: `lib/features/finance/application/finance_controller.dart`
- Create: `lib/features/finance/presentation/finance_screen.dart`
- Create: `lib/features/finance/presentation/finance_entry_form.dart`
- Test: `test/features/finance/application/finance_controller_test.dart`
- Test: `test/features/finance/presentation/finance_screen_test.dart`

**Interfaces:**
- `Future<void> saveFinancialEntry(FinancialEntryDraft draft)`.
- `Future<void> updatePayment(PaymentUpdate update)`.
- `Stream<FinanceSummary> watchFinanceSummary(FlockId flockId)`.
- `String formatMoney(MoneyRial amount, CurrencyUnit unit)`.

- [ ] **Step 1: Write failing finance tests**

Test expense/income persistence, cash/check/credit fields, due-date status transitions, canonical ریال storage from تومان input, profit, and insufficient-data cost metrics. Test that changing display currency does not mutate stored values.

- [ ] **Step 2: Run tests and verify failure**

Run:

```bash
flutter test test/features/finance/application test/features/finance/presentation
```

Expected: FAIL because the controller and finance form are incomplete.

- [ ] **Step 3: Implement finance controller and summary queries**

Use the existing repository interfaces. Store amount as `MoneyRial`; render the selected unit beside every input and result. Transition pending due items to overdue based on injected `Clock`; do not silently mark paid entries overdue.

- [ ] **Step 4: Implement the Persian finance form**

Use large category cards for chicks, feed, vaccines/medication, labor, utilities, transport, and other. Show payment method fields conditionally. Require explicit due dates for check/credit entries and show the dashboard warning source in the saved result.

- [ ] **Step 5: Run tests and commit**

Run:

```bash
flutter test test/features/finance
flutter analyze
```

Expected: PASS. Commit:

```bash
git add lib/features/finance test/features/finance
 git commit -m "feat: add local bookkeeping and profitability"
```

---

### Task 8: Implement schedule generation and local notifications

**Files:**
- Create: `lib/features/schedules/domain/schedule_models.dart`
- Create: `lib/features/schedules/domain/schedule_generator.dart`
- Modify: `lib/features/schedules/data/schedule_repository.dart`
- Create: `lib/features/schedules/application/schedule_controller.dart`
- Create: `lib/features/schedules/presentation/schedule_screen.dart`
- Create: `lib/core/notifications/notification_service.dart`
- Create: `lib/core/notifications/notification_scheduler.dart`
- Test: `test/features/schedules/domain/schedule_generator_test.dart`
- Test: `test/features/schedules/application/schedule_controller_test.dart`
- Test: `test/core/notifications/notification_scheduler_test.dart`
- Test: `integration_test/notifications_test.dart`

**Interfaces:**
- `List<ScheduleDraft> generateDefaultSchedule({required DateTime arrivalDate, required ScheduleTemplate template})`.
- `Future<void> completeScheduleItem(ScheduleItemId id)`.
- `Future<void> rescheduleScheduleItem(ScheduleItem item)`.
- `Future<void> cancelScheduleItem(ScheduleItemId id)`.
- `Future<void> scheduleReminder(ScheduleItem item)`.
- `Future<void> rescheduleAll()`.

- [ ] **Step 1: Write failing schedule tests**

Test deterministic arrival-date offsets, Persian titles, edit/complete/skip states, overdue classification, and payment/custom reminder types. Test notification scheduling with a fake notification service and cancellation on edit.

- [ ] **Step 2: Run tests and verify failure**

Run:

```bash
flutter test test/features/schedules test/core/notifications
```

Expected: FAIL because schedule generation and notification adapters are absent.

- [ ] **Step 3: Implement schedule generation and persistence**

Create a versioned default broiler health template in code, generate items when a flock is created, and persist explicit dates/times. Allow the farmer to edit, complete, skip, or add custom/payment items. Keep overdue state derived from status and `Clock` rather than deleting old items.

- [ ] **Step 4: Implement timezone-aware notification scheduling**

Initialize `timezone` before scheduling, map business UUIDs to stable platform notification IDs, record every scheduled/cancelled operation, and reschedule all active items after app startup and Android boot. Notification failure must leave the schedule item saved and visible in-app.

- [ ] **Step 5: Implement permission-aware notification UX**

Request notification permission when the farmer enables reminders. Explain Android notification/exact-alarm limitations in Persian. Use inexact scheduling when exact-alarm access is unavailable and keep in-app reminder cards regardless.

- [ ] **Step 6: Run unit and integration tests and commit**

Run:

```bash
flutter test test/features/schedules test/core/notifications
flutter test integration_test/notifications_test.dart
flutter analyze
```

Expected: deterministic unit tests pass; integration tests pass on an Android emulator/device with notification permissions controlled by the test. Commit:

```bash
git add lib/features/schedules lib/core/notifications test/features/schedules test/core/notifications integration_test/notifications_test.dart android
 git commit -m "feat: add local health and payment reminders"
```

---

### Task 9: Implement versioned encrypted backup and restore

**Files:**
- Create: `lib/core/backup/backup_format.dart`
- Create: `lib/core/backup/backup_crypto.dart`
- Create: `lib/core/backup/backup_service.dart`
- Create: `lib/features/backup/presentation/backup_screen.dart`
- Modify: `lib/core/database/app_database.dart`
- Test: `test/core/backup/backup_format_test.dart`
- Test: `test/core/backup/backup_crypto_test.dart`
- Test: `test/core/backup/backup_service_test.dart`
- Test: `integration_test/backup_restore_test.dart`

**Interfaces:**
- `Future<Uint8List> exportBackup({required String password})`.
- `Future<BackupSummary> inspectBackup(Uint8List bytes, String password)`.
- `Future<void> restoreBackup(Uint8List bytes, {required String password, required String currentPin})`.
- `class BackupEnvelope { final int formatVersion; final Uint8List salt; final Uint8List nonce; final Uint8List ciphertext; final Uint8List authTag; }`.
- `class BackupSummary { final int flockCount; final int activeFlockCount; final DateTime exportedAt; final int formatVersion; }`.

- [ ] **Step 1: Write failing backup format and cryptography tests**

Test export/import round trip, wrong password rejection, tampered ciphertext rejection, unsupported version rejection, invalid UUID/relationship rejection, one-active-flock validation, and preservation of current data after a failed restore. Assert that the plaintext backup password is absent from the serialized envelope.

- [ ] **Step 2: Run backup tests and verify failure**

Run:

```bash
flutter test test/core/backup
```

Expected: FAIL because the envelope, crypto, and service are absent.

- [ ] **Step 3: Define the portable backup DTOs**

Serialize profile/settings, all flock history, closeouts, daily logs, financial entries, payments, schedules, notification-independent schedule state, and format metadata. Use canonical JSON or another documented deterministic representation. Never export raw SQLCipher files as the public format.

- [ ] **Step 4: Implement password-derived authenticated encryption**

Generate a fresh random salt and nonce for every export. Derive the encryption key with a password-based KDF, encrypt with authenticated encryption, and reject any authentication failure before parsing domain data. Keep cryptographic implementation behind `BackupCrypto` so a future iPhone implementation can consume the same envelope.

- [ ] **Step 5: Implement transactional replace-on-restore**

`inspectBackup` decrypts and validates in memory/temporary storage. `restoreBackup` requires the current app PIN, displays `BackupSummary`, pauses writes, replaces all local records in one transaction, then rebuilds derived state and calls `NotificationScheduler.rescheduleAll()`. On any error, rollback and leave current data unchanged.

- [ ] **Step 6: Implement Android file/share UI**

Use `file_picker`/system file APIs to save and select files. Ask for the separate backup password on export/import. Explain in Persian that shared files are outside app control and that losing the password prevents recovery.

- [ ] **Step 7: Run tests and commit**

Run:

```bash
flutter test test/core/backup
flutter test integration_test/backup_restore_test.dart
flutter analyze
```

Expected: all backup tests pass and an Android integration test restores a fixture on a second app database without cloud access. Commit:

```bash
git add lib/core/backup lib/features/backup lib/core/database test/core/backup integration_test/backup_restore_test.dart
 git commit -m "feat: add encrypted portable backup and restore"
```

---

### Task 10: Complete licensing UX, settings, and release-safe paid distribution

**Files:**
- Modify: `lib/features/licensing/presentation/license_activation_screen.dart`
- Modify: `lib/features/settings/presentation/settings_screen.dart`
- Modify: `lib/app/app.dart`
- Create: `test/features/licensing/license_activation_screen_test.dart`
- Create: `test/features/settings/settings_screen_test.dart`
- Create: `docs/license-operations.md`
- Create: `docs/release-checklist.md`

**Interfaces:**
- `Future<LicenseVerificationResult> activateLicense(String signedLicenseText)`.
- `Future<LicenseVerificationResult> transferLicense(String signedTransferToken)`.
- `Future<void> exportTransferRequest()`.
- `LicenseStatus watchLicenseStatus()`.

- [ ] **Step 1: Write failing activation/settings widget tests**

Test Persian license-entry validation, valid activation unlocking the shell, invalid activation preserving farm data, transfer-token entry, currency setting persistence, biometric toggle persistence, and backup controls being reachable without network access.

- [ ] **Step 2: Run tests and verify failure**

Run:

```bash
flutter test test/features/licensing/license_activation_screen_test.dart test/features/settings/settings_screen_test.dart
```

Expected: FAIL because the complete activation/settings UI is not wired to providers.

- [ ] **Step 3: Implement activation and transfer flows**

Show license status, activation instructions, transfer request export, and recovery instructions in Persian. Never make license checks call a farm-data backend. When a license is invalid or missing, keep backup/export/recovery paths available and show the app’s support workflow.

- [ ] **Step 4: Implement settings**

Expose currency unit selection, biometric preference, notification preference, PIN change, encrypted backup export/import, and license management. Make every setting save locally and update dependent providers.

- [ ] **Step 5: Write operational documentation**

Document how an operator stores the signing private key outside the APK/repository, issues a license, verifies a purchase, handles a lost phone, issues a transfer/recovery token, and tells a farmer to restore an encrypted backup. Document that farm data is never uploaded.

- [ ] **Step 6: Run tests and commit**

Run:

```bash
flutter test test/features/licensing test/features/settings
flutter analyze
```

Expected: PASS. Commit:

```bash
git add lib/features/licensing lib/features/settings lib/app docs/license-operations.md docs/release-checklist.md test/features/licensing test/features/settings
 git commit -m "feat: finish paid activation and local settings"
```

---

### Task 11: Harden the Android release and verify the v1 acceptance criteria

**Files:**
- Modify: `android/app/build.gradle` or `android/app/build.gradle.kts`
- Modify: `android/app/src/main/AndroidManifest.xml`
- Modify: `android/app/proguard-rules.pro` if SQLCipher/native crypto requires keep rules
- Modify: `docs/release-checklist.md`
- Create: `integration_test/full_v1_flow_test.dart`
- Create: `test/golden/rtl_dashboard_test.dart` if golden testing is supported by the build environment

**Interfaces:**
- Release artifact: signed Android APK/AAB produced without farm-data network dependency.
- Full-flow test: onboarding → activation → flock creation → daily log → finance entry → schedule completion → backup export/import.

- [ ] **Step 1: Write the full v1 acceptance test**

Create an integration test that uses fakes for license signing and file selection but real Drift persistence. Assert:

```text
setup without internet
create flock in onboarding
save daily mortality/feed/water/temperature in under one flow
record a feed expense and a check due date
see dashboard live birds and overdue/upcoming state
export encrypted backup
clear fixture database
restore backup with password and PIN
recover the same flock and finance records
```

- [ ] **Step 2: Run the acceptance test and record initial failures**

Run:

```bash
flutter test integration_test/full_v1_flow_test.dart
```

Expected: any failure identifies an integration defect to fix before release; do not mark the task complete with skipped assertions.

- [ ] **Step 3: Configure release security and native packaging**

Enable release signing from environment/CI-provided secrets, keep private license signing keys out of the APK and repository, add required native keep rules for SQLCipher/crypto libraries, and verify that release builds contain no debugging logs or test keys.

- [ ] **Step 4: Test Android permission and lifecycle cases**

On Android 13+, test notification permission granted and denied. Test exact-alarm access granted and denied. Reboot the device and confirm active notifications are rescheduled. Lock/unlock with biometric and PIN. Kill/reopen the app during a daily-log draft and confirm the draft remains.

- [ ] **Step 5: Run the complete verification suite**

Run:

```bash
flutter analyze
flutter test
flutter test integration_test/full_v1_flow_test.dart
flutter build apk --release
```

Expected: analysis passes, all unit/widget tests pass, the full integration flow passes, and a release APK is produced. Manually test the APK on two Android phones, including one low-end device, glove use, outdoor brightness, Persian RTL text, Jalali dates, تومان/ریال display, backup restore, and transferable-license activation.

- [ ] **Step 6: Update the release checklist and commit**

Record actual device/API-level results, permission behavior, backup restore result, and license transfer result in `docs/release-checklist.md`. Commit:

```bash
git add android integration_test docs/release-checklist.md test/golden
 git commit -m "chore: harden and verify Android v1 release"
```

---

## Coverage and self-review

### Spec coverage

- MVP MoSCoW scope: Tasks 4–10 cover all v1 Must-have items; deferred work is explicitly excluded from implementation tasks.
- Encrypted local database and schema: Tasks 1 and 3.
- UUIDs, timestamps, one-active-flock, and no sync queue: Tasks 2 and 3.
- Flutter/Riverpod/Drift/platform boundaries: Tasks 1 and 3.
- Persian RTL, Jalali dates, currency choice, and glove-friendly workflow: Tasks 1, 5, 6, and 7.
- Daily flock logging and calculations: Tasks 2 and 5.
- Finance, payments, profit, and cost metrics: Tasks 2 and 7.
- Vaccination/medication schedules and closed-app notifications: Task 8.
- PIN, biometrics, key storage, and backup password: Task 4 and Task 9.
- Versioned portable encrypted backup and replace-on-restore: Task 9.
- Paid direct APK and transferable offline-verifiable licensing: Tasks 4 and 10.
- Error handling and preservation of farm data: Tasks 3, 4, 5, 8, 9, and 10.
- Testing and rollout acceptance criteria: Task 11.

### Placeholder scan

The plan contains no unresolved placeholders or unspecified test-only steps. Package compatibility is handled by an explicit compile-and-test spike in Task 1 rather than by assuming an unverified encryption package.

### Type and interface consistency

- `FlockId`, `FlockDraft`, `FlockCloseout`, `DailyLogDraft`, `MoneyRial`, `CurrencyUnit`, `FlockMetrics`, `ScheduleItem`, `ScheduleSummary`, `PaymentSummary`, `SignedLicense`, `LicensePayload`, `SignedTransferToken`, `TransferPayload`, `BackupSummary`, and `BackupEnvelope` are introduced before later tasks consume them.
- Repository method names used by controllers match the interfaces defined in Task 3.
- `NotificationScheduler.rescheduleAll()` is defined in Task 8 and consumed by backup restore in Task 9.
- `LicenseVerificationResult` is defined in Task 4 and consumed by the licensing UI in Task 10.
- All public money calculations use canonical `MoneyRial` and nullable denominators for insufficient data.

### Current environment note

This repository currently has no Git metadata and no Flutter/Dart executable. The plan includes standard commit checkpoints for use after the project is initialized in a Flutter-capable, Git-managed workspace; no commit or implementation command is being run as part of plan creation.
