# Plan 007: Make the settings screen actually change something

> phased-delivery: stage=phase-plan planning_baseline=38bc6d89044e9376ec59ef86cadfdc5dadb699e0 roadmap=unknown status=complete

> **Executor instructions**: Follow this plan step by step. Run every
> verification command and confirm the expected result before moving to the
> next step. If anything in the "STOP conditions" section occurs, stop and
> report — do not improvise. When done, update the status row for this plan
> in `plans/README.md`.
>
> **Drift check (run first)**: `git diff --stat <baseline SHA from plans/README.md>..HEAD -- lib/app lib/features/settings lib/features/dashboard/presentation`
> If any listed file changed since the baseline, compare the "Current state"
> excerpts against the live code before proceeding; on a mismatch, treat it as
> a STOP condition.

## Status

- **Priority**: P1
- **Effort**: M
- **Risk**: LOW
- **Depends on**: `plans/001-git-baseline.md`
- **Category**: bug
- **Planned at**: commit `bceae8d`, 2026-08-26

## Why this matters

The settings screen has two controls. Neither does anything.

- **Currency unit.** `DashboardScreen._openSettings` passes
  `onCurrencyChanged: (_) {}`. The farmer picks ریال, the callback discards it,
  nothing is written to the profile, and the next launch still shows تومان.
- **Biometric toggle.** `_AppSession` has a working `updateBiometric` method
  that persists to `AppProfiles` — with no caller anywhere. `AppShell` is never
  given the callback, so `DashboardScreen` falls back to its default
  `onBiometricChanged: null`, and the switch flips back on the next rebuild.

The plumbing is half-built: `_AppSession` already reads `currencyUnit` and
`biometricEnabled` off the profile at startup and stores them in fields — and
then never passes them down. `AppShell` accepts only three parameters. So the
values are loaded, held, and dropped.

This is also a prerequisite for plan 008 (money formatting), which needs to
know which unit to render in, and plan 011 (onboarding), which needs the same
persistence path.

## Current state

**Values loaded and dropped** — `lib/app/app.dart:117-141`:

```dart
  final AppDatabase database;
  final SecureKeyStore keyStore;
  final OnboardingController onboardingController;
  final DashboardController dashboardController;
  final ReportController reportController;
  final bool hasProfile;
  final String farmName;
  final CurrencyUnit currencyUnit;        // ← read at startup, never passed on
  final bool biometricEnabled;            // ← read at startup, never passed on
  final BiometricService biometricService;

  Future<bool> updateBiometric(bool enabled) async {   // ← no caller anywhere
    if (enabled && !await biometricService.isAvailable()) {
      return false;
    }
    final profile = await (database.select(database.appProfiles)..limit(1))
        .getSingleOrNull();
    if (profile == null) return false;
    await (database.update(database.appProfiles)
          ..where((row) => row.id.equals(profile.id)))
        .write(
      AppProfilesCompanion(biometricEnabled: Value(enabled)),
    );
    return true;
  }
```

They are populated correctly at `lib/app/app.dart:196-203`:

```dart
      currencyUnit: profile == null
          ? CurrencyUnit.toman
          : switch (AppProfileCurrency.parse(profile.currencyUnit)) {
              AppProfileCurrency.toman => CurrencyUnit.toman,
              AppProfileCurrency.rial => CurrencyUnit.rial,
            },
      biometricEnabled: profile?.biometricEnabled ?? false,
```

**Where the chain breaks** — `lib/app/app.dart:88-100`:

```dart
  Widget build(BuildContext context) {
    if (_initialized || widget.session.hasProfile) {
      return AppShell(
        dashboardController: widget.session.dashboardController,
        reportController: widget.session.reportController,
        farmName: widget.session.farmName,
        // ← currencyUnit, biometricEnabled, updateBiometric all missing
      );
    }
```

**`AppShell`'s parameter list** — `lib/app/app_shell.dart:8-38`:

```dart
final class AppShell extends StatefulWidget {
  const AppShell({
    required this.dashboardController,
    required this.reportController,
    this.farmName = 'مزرعه',
    super.key,
  });

  final DashboardController dashboardController;
  final ReportController reportController;
  final String farmName;
  // ...
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          DashboardScreen(
            controller: widget.dashboardController,
            farmName: widget.farmName,
          ),
```

**The discarding callback** — `lib/features/dashboard/presentation/dashboard_screen.dart:183-196`:

```dart
  Future<void> _openSettings() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => SettingsScreen(
          farmName: widget.farmName,
          currencyUnit: widget.currencyUnit,
          biometricEnabled: widget.biometricEnabled,
          onCurrencyChanged: (_) {},                      // ← the bug
          onBiometricChanged:
              widget.onBiometricChanged ?? (_) async => false,
        ),
      ),
    );
  }
```

`DashboardScreen` already declares the right parameters
(`dashboard_screen.dart:14-28`) — `currencyUnit`, `biometricEnabled`,
`onBiometricChanged` — with defaults. Nothing supplies them.

**The settings screen itself** (`lib/features/settings/presentation/settings_screen.dart`)
is well-behaved: it holds local state, awaits the callback, only commits the
switch when the callback returns `true`, and shows a Persian snackbar on
failure (lines 90-104). It needs no change beyond an equivalent handling for
currency.

**The database column** — `lib/core/database/tables.dart:23`:

```dart
  TextColumn get currencyUnit => text().withDefault(const Constant('rial'))();
```

and the parser at `tables.dart:3-16` (`AppProfileCurrency.parse`, throws
`FormatException` on an unknown value, `storageValue` getter returns `name`).

**Repo conventions to match**: dependency wiring is manual in
`_AppSession.open()` and passed down as constructor parameters — **do not add
Riverpod providers** (`CLAUDE.md` is explicit). `_AppSession.updateBiometric` is
the existing pattern for a profile write; mirror it.

## Commands you will need

| Purpose      | Command                                                     | Expected on success |
|--------------|-------------------------------------------------------------|---------------------|
| Analyze      | `flutter analyze`                                           | `No issues found!`  |
| Tests        | `flutter test`                                              | `All tests passed!` |
| Focused      | `flutter test test/features/settings test/app`              | all pass            |

**Toolchain note**: if `flutter` fails with
`shared.sh: line 5: $'\r': command not found`, use the Windows toolchain:
`cmd.exe /c "cd /d C:\Users\Mobina\Desktop\Projects\Flutter\Poultryfarm && flutter test"`.

## Scope

**In scope**:
- `lib/app/app.dart` (`_AppSession`, `_StartupContent`)
- `lib/app/app_shell.dart`
- `lib/features/dashboard/presentation/dashboard_screen.dart` (settings wiring only)
- `lib/features/settings/presentation/settings_screen.dart` (currency handling only)
- `test/app/app_shell_test.dart`
- `test/features/settings/settings_screen_test.dart`
- New: `test/app/settings_persistence_test.dart`

**Out of scope** (do NOT touch, even though they look related):
- Actually *rendering* money in the selected unit. This plan makes the setting
  persist and reach the screens; plan 008 makes the screens use it. Splitting
  them keeps each diff reviewable.
- Actually *using* biometrics to unlock anything — the app has no lock screen
  at all; that is plan 015. This plan only persists the preference.
- `lib/features/onboarding/` — plan 011 owns first-run collection of these same
  two settings.
- Introducing Riverpod providers for settings state.

## Git workflow

- Branch: `advisor/007-settings-wiring`
- One or two commits, e.g. `fix(settings): persist currency unit and biometric preference`
- Do NOT push or open a PR.

## Steps

### Step 1: Write the failing test first

Create `test/app/settings_persistence_test.dart`. This is the test the current
suite is missing — `settings_screen_test.dart` passes its own callbacks and
asserts they fire, which is why the real app's `(_) {}` went unnoticed.

Build a real `AppDatabase(NativeDatabase.memory())`, insert an `AppProfiles`
row with `currencyUnit: 'toman'`, and assert that invoking the session's
currency-update path writes `'rial'` to the row and that reading it back
returns `CurrencyUnit.rial`.

`_AppSession` is currently private to `app.dart`. Step 2 addresses that; write
the test against the API you are about to create (a `SettingsController` — see
step 2) so this test compiles once step 2 lands.

**Verify**: the test does not compile yet (the class does not exist). That is
the expected starting point — note it and continue to step 2. Do **not** write
a test that passes against the current broken code.

### Step 2: Extract a settings controller

`_AppSession` is private and lives in `app.dart`, so nothing can test it. Move
profile-preference writes into a real, testable class following the repo's
layering (`application/` holds plain-Dart controllers).

Create `lib/features/settings/application/settings_controller.dart`:

```dart
final class SettingsController {
  SettingsController({required this.database, required this.biometricService});

  final AppDatabase database;
  final BiometricService biometricService;

  /// Persists the display currency. Returns false when no profile exists.
  Future<bool> updateCurrency(CurrencyUnit unit) async { ... }

  /// Persists the biometric preference. Returns false when biometrics are
  /// unavailable on this device or no profile exists.
  Future<bool> updateBiometric(bool enabled) async { ... }
}
```

Move the body of `_AppSession.updateBiometric` (`app.dart:128-141`) into
`updateBiometric` verbatim — it is already correct, including the
availability check and the `return false` when no profile exists. Write
`updateCurrency` to mirror it, using
`AppProfilesCompanion(currencyUnit: Value(unit.name), updatedAt: Value(DateTime.now().toUtc()))`.

Note that `updateBiometric` today does **not** set `updatedAt`. Set it in both
methods — every other write in this codebase does (see
`lib/features/flocks/data/flock_repository.dart:84-92`).

Delete `_AppSession.updateBiometric` and construct a `SettingsController` in
`_AppSession.open()` instead, exposing it as a field.

**Verify**: `flutter analyze` → `No issues found!`; step 1's test now compiles
and passes.

### Step 3: Pass the values down the tree

`lib/app/app.dart`, `_StartupContent.build`: pass the missing values to
`AppShell`:

```dart
      return AppShell(
        dashboardController: widget.session.dashboardController,
        reportController: widget.session.reportController,
        farmName: widget.session.farmName,
        settingsController: widget.session.settingsController,
        currencyUnit: widget.session.currencyUnit,
        biometricEnabled: widget.session.biometricEnabled,
      );
```

`lib/app/app_shell.dart`: add the three parameters. Because the currency
setting must update the UI immediately when changed, `AppShell` is where the
current value lives as mutable state:

- Add `final SettingsController settingsController;`,
  `final CurrencyUnit currencyUnit;` (default `CurrencyUnit.toman`),
  `final bool biometricEnabled;` (default `false`).
- In `_AppShellState`, hold `late CurrencyUnit _currencyUnit;` and
  `late bool _biometricEnabled;`, initialised from the widget in `initState`.
- Pass `_currencyUnit`, `_biometricEnabled`, and two callbacks down to
  `DashboardScreen`:
  - `onCurrencyChanged: (unit) async { final ok = await widget.settingsController.updateCurrency(unit); if (ok && mounted) setState(() => _currencyUnit = unit); return ok; }`
  - `onBiometricChanged: widget.settingsController.updateBiometric`

`DashboardScreen` needs one new parameter: change its existing
`onCurrencyChanged`-shaped hole. It currently has no such parameter — add
`final Future<bool> Function(CurrencyUnit unit)? onCurrencyChanged;` next to
the existing `onBiometricChanged`, defaulting to `null`.

**Verify**: `flutter analyze` → `No issues found!`

### Step 4: Stop discarding the currency callback

In `dashboard_screen.dart`, `_openSettings()`: replace `onCurrencyChanged: (_) {}`
with the passed-through callback, mirroring how `onBiometricChanged` already
handles a null default:

```dart
          onCurrencyChanged:
              widget.onCurrencyChanged ?? (_) async => false,
```

`SettingsScreen.onCurrencyChanged` is currently typed
`ValueChanged<CurrencyUnit>` (`settings_screen.dart:18`). Change it to
`Future<bool> Function(CurrencyUnit unit)` to match `onBiometricChanged`'s
shape, and mirror the biometric handling in `_SettingsScreenState`:

- hold `late CurrencyUnit _currencyUnit;` initialised in `initState`
- the dropdown's `value:` reads `_currencyUnit`
- `onChanged` awaits the callback and only commits `_currencyUnit` when it
  returns `true`, showing a Persian snackbar on failure — copy the shape of
  `_updateBiometric` (`settings_screen.dart:90-104`), including the
  `_isUpdating` guard so a double-tap cannot fire two writes.

Note: the dropdown currently uses `initialValue:` (`settings_screen.dart:60`).
For a controlled widget it must be `value:`.

> **Correction (applied during execution):** `DropdownButtonFormField.value` is
> `@Deprecated` after Flutter v3.33 (this toolchain is 3.47.1) and using it
> breaks the `flutter analyze` pristine requirement. Keep `initialValue:` bound
> to the local `_currencyUnit` state — `_DropdownButtonFormFieldState.didUpdateWidget`
> re-syncs the field whenever `initialValue` changes, so it is genuinely
> controlled for every reachable transition.

**Verify**: `flutter test test/features/settings` → passes after you update the
existing test's callback signature (see step 5).

### Step 5: Update the two affected tests, and add the wiring test

- `test/features/settings/settings_screen_test.dart`: its
  `onCurrencyChanged: (value) => selectedCurrency = value` must become an
  `async` callback returning `true`. Keep its assertions.
- `test/app/app_shell_test.dart`: read it, and add a case asserting the shell
  renders with the new required parameters.
- The step-1 persistence test now covers the real gap.

Add one more case to `test/app/settings_persistence_test.dart`: calling
`updateCurrency` when **no profile row exists** returns `false` and writes
nothing — the failure path `_AppSession.updateBiometric` already guards.

**Verify**: `flutter test test/app test/features/settings` → all pass.

### Step 6: Full suite

```bash
flutter analyze
flutter test
flutter test test/integration_full_v1_flow_test.dart
```

**Verify**: `No issues found!`, `All tests passed!`.

## Test plan

- New `test/app/settings_persistence_test.dart` (real in-memory Drift):
  - `updateCurrency` writes the new unit to `AppProfiles` and bumps `updatedAt`
  - `updateCurrency` with no profile returns `false`
  - `updateBiometric` returns `false` when the biometric service reports
    unavailable, and writes nothing
  - `updateBiometric(true)` with an available service persists `true`
- Updated `test/features/settings/settings_screen_test.dart` — callback
  signature, assertions preserved
- Updated `test/app/app_shell_test.dart` — new parameters
- Structural pattern: `test/features/dashboard/dashboard_controller_test.dart`
  for real-Drift setup; `test/app/app_startup_test.dart` for the fake
  `SecureKeyStore` / `BiometricService` shapes (copy those fakes rather than
  writing new ones).
- Verification: `flutter test` → all pass.

## Done criteria

ALL must hold:

- [ ] `flutter analyze` exits 0 with `No issues found!`
- [ ] `flutter test` exits 0 with `All tests passed!`
- [ ] `grep -rn "onCurrencyChanged: (_) {}" lib/` returns no matches
- [ ] `grep -n "settingsController\|currencyUnit\|biometricEnabled" lib/app/app_shell.dart`
      shows all three passed into `DashboardScreen`
- [ ] `grep -rn "updateBiometric" lib/app/app.dart` returns no matches (moved
      to the controller)
- [ ] A test exists that fails if `onCurrencyChanged` is reverted to `(_) {}` —
      verify by reverting it temporarily, watching the test fail, then restoring
- [ ] `flutter test test/integration_full_v1_flow_test.dart` passes
- [ ] No files outside the in-scope list are modified (`git status`)
- [ ] `plans/README.md` status row updated

## STOP conditions

Stop and report back (do not improvise) if:

- Any "Current state" excerpt does not match the live code.
- You conclude a Riverpod provider is needed to propagate the setting.
  `CLAUDE.md` forbids it — `AppShell` state plus constructor parameters is the
  established pattern here.
- `AppProfileCurrency.parse` throws at startup after your change — that means
  you wrote a value it does not recognise. It accepts exactly `'toman'` and
  `'rial'` (`tables.dart:7-13`); use `unit.name`.
- Changing `SettingsScreen.onCurrencyChanged`'s type breaks more than the two
  test files listed. Report what else depends on it.
- The existing `settings_screen_test.dart` assertions cannot be preserved.
  Do not delete assertions to make a test pass.

## Maintenance notes

- After this plan, the profile is the single source of truth for both settings,
  and `SettingsController` is the only writer. Plan 011 (onboarding) must write
  through the same controller rather than re-implementing the profile write —
  `OnboardingController.initialize` currently inserts the profile row directly
  (`onboarding_controller.dart:51-62`), which is fine for creation but must not
  become a second update path.
- Plan 008 consumes `currencyUnit` for rendering. It arrives at `DashboardScreen`
  and `SettingsScreen` after this plan; `ReportsScreen` does **not** receive it
  yet — plan 008 will need to thread it through `AppShell` the same way.
- A reviewer should check: no callback is dropped on the floor anywhere in the
  chain, both settings survive an app restart, and the double-tap guard exists
  on both controls.
