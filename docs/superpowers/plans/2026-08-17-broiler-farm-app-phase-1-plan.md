# Phase 1 — Foundation and Secure Local App Shell Implementation Plan

> phased-delivery: stage=phase-plan phase=1 roadmap=docs/superpowers/plans/2026-08-17-broiler-farm-app-roadmap.md planning_baseline=unknown

> **For agentic workers:** Execute this phase task-by-task with a fresh implementation/review cycle per task. Do not begin Phase 2 until this phase is complete and its marker is updated to `status=complete`.

**Goal:** Replace the generated Flutter counter app with a Persian RTL Android-first foundation that has explicit package boundaries, secure local-account primitives, and an encrypted Drift database boundary.

**Architecture:** Keep `main.dart` limited to bootstrapping `ProviderScope` and `App`. The app shell depends on feature/application interfaces, while security and persistence are behind `SecureKeyStore`, `PinService`, `BiometricService`, and `EncryptedDatabaseDriver` abstractions. Use SQLite3MultipleCiphers through Drift’s native executor; never expose package-specific encryption APIs outside the database adapter.

**Tech Stack:** Flutter 3.47.0 / Dart 3.13.0; Riverpod; Drift; `sqlite3` with the `sqlite3mc` build-hook source; `flutter_secure_storage`; `local_auth`; `flutter_local_notifications`; `timezone`; `file_picker`; `shamsi_date`; `cryptography`; `uuid`; `intl`; `build_runner`; `drift_dev`; `mocktail`.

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
- Store all monetary amounts as integer ریال and convert only for display.
- Never claim FCR without valid live-weight-gain data.
- No widget may issue raw database queries; feature code uses application services and repositories.
- Preserve the exact user-facing Persian phrases `اطلاعات کافی نیست`, `ثبت امروز`, and `ذخیره`.
- Do not add the Android `INTERNET` permission for farm data.

---

### Task 1: Package boundary, encrypted SQLite hook, Persian app shell, and smoke test

**Files:**
- Modify: `pubspec.yaml`
- Modify: `analysis_options.yaml`
- Modify: `lib/main.dart`
- Create: `lib/app/app.dart`
- Create: `lib/app/app_theme.dart`
- Create: `lib/app/app_strings.dart`
- Create: `test/smoke_test.dart`
- Delete or replace: `test/widget_test.dart`
- Create: `assets/fonts/Vazirmatn-Regular.ttf`
- Create: `assets/fonts/Vazirmatn-Bold.ttf`
- Modify: `android/app/src/main/AndroidManifest.xml`

**Interfaces:**
- Produces `AppTheme.build()` returning `ThemeData` with Vazirmatn typography, RTL-safe text styles, and primary controls with a minimum height of 56 logical pixels.
- Produces `AppStrings.insufficientData == 'اطلاعات کافی نیست'`, `AppStrings.logToday == 'ثبت امروز'`, and `AppStrings.save == 'ذخیره'`.
- Produces `App`, a const `StatelessWidget` that owns `MaterialApp` configuration but no feature state.
- Produces a `ProviderScope` root from `main()` so later Riverpod providers can be added without changing the entrypoint contract.
- Declares SQLite3MultipleCiphers through the `sqlite3` build hook and keeps the public database adapter name `EncryptedDatabaseDriver` available for Task 3.

- [ ] **Step 1: Replace starter dependencies with the foundation package set**

Update `pubspec.yaml` with these dependency names:

```yaml
dependencies:
  flutter:
    sdk: flutter
  flutter_riverpod:
  drift:
  sqlite3:
  flutter_secure_storage:
  local_auth:
  flutter_local_notifications:
  timezone:
  file_picker:
  shamsi_date:
  cryptography:
  uuid:
  intl:

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints:
  drift_dev:
  build_runner:
  mocktail:
```

Keep `publish_to: none`, retain the existing Dart SDK floor `^3.13.0`, and remove the unused starter `cupertino_icons` dependency. Run `flutter pub get` from `C:\Users\Mobina\Desktop\Projects\Flutter\Poultryfarm`; the command must complete without dependency resolution errors.

- [ ] **Step 2: Configure SQLite3MultipleCiphers without an unencrypted release fallback**

Add this exact root-level build-hook configuration to `pubspec.yaml`:

```yaml
hooks:
  user_defines:
    sqlite3:
      source: sqlite3mc
```

The database adapter implemented in Task 3 must check `PRAGMA cipher` at runtime and fail closed if the cipher extension is unavailable. Do not add `sqlcipher_flutter_libs`, `encrypted_drift`, or an unencrypted fallback unless dependency resolution on Flutter 3.47.0 proves that the `sqlite3mc` hook is unavailable; if that occurs, stop the task and report the incompatibility instead of silently weakening encryption.

- [ ] **Step 3: Enable strict Dart analysis and declare Persian resources**

Set these analyzer options in `analysis_options.yaml`:

```yaml
analyzer:
  strict-casts: true
  strict-inference: true
  strict-raw-types: true
  exclude:
    - build/**
    - '**/*.g.dart'
```

Keep generated platform folders excluded from Dart analysis. Declare Vazirmatn Regular and Bold under the `flutter.fonts` section with family name `Vazirmatn`. Obtain the two font files from the official Vazirmatn distribution and place them at the exact asset paths listed above; the application must not depend on a network request to render Persian text.

- [ ] **Step 4: Implement the shell and exact Persian constants**

Replace the generated counter app with these contracts:

```dart
void main() {
  runApp(const ProviderScope(child: App()));
}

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

Configure Persian RTL through `Directionality` or Flutter’s Persian localization delegates so `Directionality.of(context)` returns `TextDirection.rtl`. Keep the placeholder home screen intentionally empty; feature screens belong to later phases.

- [ ] **Step 5: Write the failing shell test, then make it pass**

Create `test/smoke_test.dart` with assertions for the actual contract:

```dart
testWidgets('App is Persian RTL and exposes the required shell', (tester) async {
  await tester.pumpWidget(const ProviderScope(child: App()));

  expect(find.byType(MaterialApp), findsOneWidget);
  expect(Directionality.of(tester.element(find.byType(Scaffold))), TextDirection.rtl);
  expect(AppStrings.insufficientData, 'اطلاعات کافی نیست');
  expect(AppStrings.logToday, 'ثبت امروز');
  expect(AppStrings.save, 'ذخیره');
});
```

Run `flutter test test/smoke_test.dart` and `flutter analyze`. The test must pass without retaining the generated counter test.

---

### Task 2: Secure key-store, PIN, biometric contracts, and unit tests

**Files:**
- Create: `lib/core/security/key_store.dart`
- Create: `lib/core/security/pin_service.dart`
- Create: `lib/core/security/biometric_service.dart`
- Create: `lib/features/authentication/application/auth_controller.dart`
- Create: `test/core/security/pin_service_test.dart`
- Create: `test/core/security/fake_key_store_test.dart`
- Modify: `pubspec.yaml` only if Task 1 dependency resolution requires an API-compatible version constraint

**Interfaces:**
- `SecureKeyStore` exposes `Future<void> write(String key, String value)`, `Future<String?> read(String key)`, and `Future<void> delete(String key)`.
- `FlutterSecureKeyStore` implements `SecureKeyStore` using `flutter_secure_storage`; it stores database keys, PIN salt/hash, and biometric preference, never farm records or backup passwords.
- `PinService` exposes `Future<StoredPin> create(String pin)` and `Future<bool> verify(String pin, StoredPin stored)`; `StoredPin` contains only a base64 salt and derived hash.
- `BiometricService` exposes `Future<bool> isAvailable()` and `Future<bool> authenticate(String localizedReason)` and never becomes the only unlock path.
- `AuthController` exposes `Future<void> configurePin(String pin)`, `Future<bool> unlockWithPin(String pin)`, and `Future<bool> unlockWithBiometrics()`; a PIN remains the fallback.

- [ ] **Step 1: Write PIN and key-store tests before implementation**

Cover these cases in `pin_service_test.dart`:

```dart
test('same PIN verifies with its stored salt and hash', () async {
  final stored = await service.create('۱۲۳۴');
  expect(await service.verify('۱۲۳۴', stored), isTrue);
});

test('different PIN does not verify', () async {
  final stored = await service.create('۱۲۳۴');
  expect(await service.verify('۱۲۳۵', stored), isFalse);
});

test('two creations use different salts', () async {
  final first = await service.create('۱۲۳۴');
  final second = await service.create('۱۲۳۴');
  expect(first.saltBase64, isNot(second.saltBase64));
});
```

Use an in-memory fake key store in tests and assert that delete removes a value. Reject empty PINs and PINs shorter than four numeric characters with a typed validation error; preserve Persian UI error mapping for the presentation layer.

- [ ] **Step 2: Implement salted PIN derivation with the cryptography package**

Use a cryptographically random 16-byte salt and PBKDF2-HMAC-SHA256 with 100,000 iterations and a 32-byte derived key. Normalize Persian and Latin digits before validation so the farmer can enter either keyboard form, but never store the raw PIN. Compare derived bytes in constant time and return `false` for malformed stored values rather than throwing from normal unlock flow.

- [ ] **Step 3: Implement secure-storage and biometric adapters**

Map `SecureKeyStore` to `FlutterSecureStorage` with Android Keystore-backed storage. Map `BiometricService` to `LocalAuthentication`; return `false` when hardware is unavailable, permission is denied, or the user cancels. Do not request biometric permission during first launch; the settings/onboarding flow will enable it later.

- [ ] **Step 4: Implement the authentication controller and test fallback behavior**

Persist only the PIN salt/hash and biometric preference through the key-store. `unlockWithBiometrics()` must return `false` when biometric authentication is unavailable and leave PIN unlock usable. Add a test using fake adapters proving that a biometric failure does not clear or overwrite the stored PIN.

- [ ] **Step 5: Run focused security checks**

Run:

```powershell
flutter test test/core/security/pin_service_test.dart test/core/security/fake_key_store_test.dart
flutter analyze
```

Expected: all security tests pass and the analyzer reports no warnings in the new files.

---

### Task 3: Encrypted Drift database boundary and profile schema

**Files:**
- Create: `lib/core/database/app_database.dart`
- Create: `lib/core/database/tables.dart`
- Create: `lib/core/database/database_providers.dart`
- Create: `lib/core/database/encrypted_database_driver.dart`
- Create: `test/core/database/encrypted_database_test.dart`
- Create: `test/core/database/app_database_test.dart`
- Generate: `lib/core/database/app_database.g.dart`

**Interfaces:**
- `EncryptedDatabaseDriver.open({required File file, required String key})` returns an initialized Drift executor or a typed `DatabaseOpenFailure`; it owns all SQLite3MultipleCiphers setup.
- `DatabaseOpenFailure` implements `Exception` and carries a safe user-facing category without including the database key or raw SQLite path.
- `AppDatabase` exposes a singleton `appProfiles` table and `schemaVersion` through Drift migrations.
- `AppProfileCurrency` accepts only `toman` and `rial`; `AppProfile` stores UUID, display name, currency unit, locale (`fa`), biometric-enabled flag, created/updated timestamps, and schema version.
- `databaseProvider` exposes the opened database through Riverpod; widgets never access Drift tables directly.

- [ ] **Step 1: Write encryption and schema tests before implementation**

Cover these invariants:

```dart
test('encrypted database opens, writes, reads, and closes', () async {
  final db = await openTestDatabase(key: 'test-key');
  await db.into(db.appProfiles).insert(testProfile);
  expect(await db.select(db.appProfiles).getSingle(), testProfile);
  await db.close();
});

test('wrong key cannot read the encrypted database', () async {
  final file = await createEncryptedFixture(key: 'correct-key');
  await expectLater(openTestDatabaseAt(file, key: 'wrong-key'), throwsA(isA<DatabaseOpenFailure>()));
});

test('profile currency is limited to تومان or ریال', () async {
  expect(() => AppProfileCurrency.parse('dollar'), throwsFormatException());
});
```

The tests must use a temporary file and delete it in teardown. They must not inspect or assert a raw plaintext SQLite file.

- [ ] **Step 2: Define the profile table and Drift database**

Create the `app_profiles` table with a singleton primary key, display name, currency enum text, locale text defaulting to `fa`, biometric-enabled boolean, created/updated UTC timestamps, and schema version integer. Add a database check or application validator preventing unsupported currency values. Keep PIN material and database keys out of Drift.

- [ ] **Step 3: Implement SQLite3MultipleCiphers initialization**

Use Drift’s native executor and set the key before any query. In the setup callback, assert that `PRAGMA cipher` returns a row and execute the escaped key pragma. Keep the key supplied by `SecureKeyStore`; never hard-code it, log it, or serialize it into a Dart constant. Surface an explicit `DatabaseOpenFailure` when the cipher extension or key is invalid.

- [ ] **Step 4: Add migration and Riverpod ownership**

Set the initial schema version to `1`. Put schema upgrades in `MigrationStrategy` rather than ad-hoc startup SQL. Provide a Riverpod provider that opens one database instance and closes it through provider disposal. Keep repository/use-case code as the only consumer of `AppDatabase` outside `lib/core/database`.

- [ ] **Step 5: Generate code and run database checks**

Run:

```powershell
dart run build_runner build --delete-conflicting-outputs
flutter test test/core/database/encrypted_database_test.dart test/core/database/app_database_test.dart
flutter analyze
```

The encrypted open/close test must prove the cipher hook is active; a test that passes against ordinary SQLite is insufficient.

---

### Task 4: Android permissions, development setup, and foundation verification

**Files:**
- Modify: `android/app/src/main/AndroidManifest.xml`
- Create or modify: `docs/development/android-toolchain.md`
- Create: `integration_test/foundation_test.dart` if an Android device is available
- Modify: `README.md`

**Interfaces:**
- Android manifest contains exactly these local-application permissions: `POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED`, `SCHEDULE_EXACT_ALARM`, and `USE_BIOMETRIC`.
- No `INTERNET` permission is present for farm-data operation.
- Development documentation records the Windows Flutter SDK path-independent prerequisites: Flutter stable, Android SDK platform/build tools, JDK 17, and a connected Android device or emulator.

- [ ] **Step 1: Add minimal Android permissions with comments**

Add `POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED`, `SCHEDULE_EXACT_ALARM`, and `USE_BIOMETRIC`, with comments explaining that reminders and local authentication are device-local. Do not add storage permissions for backup; Android’s file picker supplies document access.

- [ ] **Step 2: Resolve the Android JDK prerequisite**

The current Flutter doctor reports no JDK. Configure a supported JDK 17 installation for the Windows Flutter toolchain, set `JAVA_HOME`, reopen the terminal, and verify `java --version` reports version 17 before attempting an Android build. Record the prerequisite in `docs/development/android-toolchain.md`; do not weaken Gradle or Android settings to bypass the missing JDK.

- [ ] **Step 3: Run the complete foundation verification**

Run from `C:\Users\Mobina\Desktop\Projects\Flutter\Poultryfarm`:

```powershell
flutter pub get
flutter analyze
flutter test
flutter build apk --debug
```

Expected: dependency resolution, analysis, all unit/widget tests, and a debug APK build succeed. `flutter doctor -v` may continue to report the unrelated missing Visual Studio Windows-desktop toolchain; that warning does not block Android release work.

- [ ] **Step 4: Verify the Android smoke path**

If a physical Android phone or emulator is connected, run `flutter devices`, install the debug APK, launch it, and confirm that the Persian RTL shell opens without requesting network access. If no Android target is connected, retain the successful debug build as the automated substitute and record the missing device as a release-validation prerequisite in the development documentation.

- [ ] **Step 5: Review the phase deliverable**

Confirm that the repository contains no starter counter UI, no raw database query in a widget, no plaintext database fallback, no stored raw PIN, and no Android `INTERNET` permission. After all four tasks pass their checks, update this phase-plan marker to include `status=complete`; do not mark it complete before the encrypted database test and debug APK build pass.
