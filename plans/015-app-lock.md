# Plan 015: Actually lock the app with the PIN it already collects

> phased-delivery: stage=phase-plan planning_baseline=a0de03982858d131a7adf56da3d03043e0b77d00 roadmap=unknown status=complete

> **Executor instructions**: Follow this plan step by step. Run every
> verification command and confirm the expected result before moving to the
> next step. If anything in the "STOP conditions" section occurs, stop and
> report — do not improvise. When done, update the status row for this plan
> in `plans/README.md`.
>
> **Drift check (run first)**: `git diff --stat <baseline SHA from plans/README.md>..HEAD -- lib/app/app.dart lib/features/authentication lib/core/security`
> If any file changed since the baseline, compare the "Current state" excerpts
> against the live code before proceeding; on a mismatch, treat it as a STOP
> condition.

## Status

- **Priority**: P2
- **Effort**: M
- **Risk**: MED — a bug here locks the farmer out of their own records
- **Depends on**: `plans/007-settings-wiring.md` (the biometric preference must
  be readable), `plans/010-design-system.md`
- **Category**: security / gap
- **Planned at**: commit `bceae8d`, 2026-08-26

## Why this matters

Onboarding asks the farmer to set a PIN. `PinService` hashes it properly
(PBKDF2-HMAC-SHA256, 100,000 iterations, per-PIN salt, constant-time compare)
and stores it in Android Keystore-backed secure storage. `AuthController`
implements `unlockWithPin` and `unlockWithBiometrics`, and both are tested.

**Nothing ever asks for the PIN again.** `AuthController` is constructed
nowhere in `lib/` — its only appearance outside its own file is
`onboarding_controller.dart:50` borrowing its `pinStorageKey` constant. Anyone
who picks up the phone opens the app straight into the dashboard with the
farm's full financial history.

The database is encrypted at rest, which protects the file if the storage is
read directly. It does not protect anything while the phone is unlocked and in
someone else's hands — which, for a phone used in a shared poultry house, is
the realistic case. Right now the PIN is a setup ritual with no effect.

The spec (§2, must-have): "Set and change a local PIN. Offer optional
fingerprint/face unlock with PIN fallback."

## Current state

**The controller with no production caller** —
`lib/features/authentication/application/auth_controller.dart:1-45`:

```dart
final class AuthController {
  AuthController({
    required this.keyStore,
    required this.pinService,
    required this.biometricService,
  });

  static const pinStorageKey = 'auth.pin';
  static const biometricEnabledStorageKey = 'auth.biometric_enabled';

  final SecureKeyStore keyStore;
  final PinService pinService;
  final BiometricService biometricService;

  Future<void> configurePin(String pin) async {
    final storedPin = await pinService.create(pin);
    await keyStore.write(pinStorageKey, storedPin.serialized);
  }

  Future<bool> unlockWithPin(String pin) async {
    final serializedPin = await keyStore.read(pinStorageKey);
    if (serializedPin == null) {
      return false;
    }

    try {
      final storedPin = StoredPin.fromSerialized(serializedPin);
      return await pinService.verify(pin, storedPin);
    } on FormatException {
      return false;
    }
  }

  Future<bool> unlockWithBiometrics() async {
    if (!await biometricService.isAvailable()) {
      return false;
    }

    return biometricService.authenticate('برای ورود به برنامه احراز هویت کنید');
  }
}
```

Note `unlockWithPin` returns `false` (never throws) when no PIN is stored or
the stored value is malformed. Step 3 depends on that.

**Where the PIN is written** —
`lib/features/onboarding/application/onboarding_controller.dart:50`:

```dart
    await keyStore.write(AuthController.pinStorageKey, storedPin.serialized);
```

Onboarding writes the hash directly rather than calling
`AuthController.configurePin`, which does the same thing. Not a bug; noted so
you know both paths exist.

**The startup flow with no lock** — `lib/app/app.dart:84-101`:

```dart
final class _StartupContentState extends State<_StartupContent> {
  var _initialized = false;

  @override
  Widget build(BuildContext context) {
    if (_initialized || widget.session.hasProfile) {
      return AppShell(...);          // ← straight in, no unlock
    }
    return OnboardingScreen(
      controller: widget.session.onboardingController,
      onCompleted: () => setState(() => _initialized = true),
    );
  }
}
```

**The session already holds what a lock screen needs** —
`lib/app/app.dart:117-126`: `keyStore`, `biometricService`,
`biometricEnabled`, `hasProfile`. `pinService` is constructed at `app.dart:165`
but not retained as a field.

**Biometric availability degrades safely** —
`lib/core/security/biometric_service.dart:16-35`: both `authenticate` and
`isAvailable` catch everything and return `false`.

**Repo conventions to match**: manual wiring in `_AppSession.open()`; plain
Dart controllers; Persian strings from `AppStrings`; components from
`lib/app/design/`.

## Commands you will need

| Purpose      | Command                                                | Expected on success |
|--------------|--------------------------------------------------------|---------------------|
| Analyze      | `flutter analyze`                                      | `No issues found!`  |
| Tests        | `flutter test`                                         | `All tests passed!` |
| Focused      | `flutter test test/features/authentication test/app`   | all pass            |

**Toolchain note**: if `flutter` fails with
`shared.sh: line 5: $'\r': command not found`, use the Windows toolchain:
`cmd.exe /c "cd /d C:\Users\Mobina\Desktop\Projects\Flutter\Poultryfarm && flutter test"`.

## Scope

**In scope**:
- `lib/features/authentication/presentation/lock_screen.dart` (create)
- `lib/app/app.dart` (`_AppSession`, `_StartupContent`)
- `lib/features/settings/presentation/settings_screen.dart` (change-PIN entry)
- `lib/features/authentication/presentation/change_pin_screen.dart` (create)
- `lib/app/app_strings.dart`
- `test/features/authentication/**`
- `test/app/app_startup_test.dart`

**Out of scope** (do NOT touch, even though they look related):
- `lib/core/security/pin_service.dart`. Its hashing, normalisation and
  constant-time compare are correct. **Changing PIN normalisation invalidates
  every stored hash and locks existing users out permanently.**
- `lib/features/authentication/application/auth_controller.dart` — already
  correct; this plan constructs and calls it.
- **Deriving the database key from the PIN.** The key is independent by design
  (`CLAUDE.md`, spec §9: "do not derive database keys from biometrics"; the
  same separation applies to the PIN). Do not couple them.
- Locking on app backgrounding / resume. This plan locks on **cold start**
  only. A resume lock needs an app lifecycle observer and a timeout policy —
  a real feature with its own decisions. Deferred, noted at the end.
- PIN recovery / forgot-PIN. There is deliberately no recovery path: the whole
  point is that data is local and unrecoverable without credentials. Do not
  invent one.

## Git workflow

- Branch: `advisor/015-app-lock`
- Commit per step; e.g. `feat(auth): require the PIN on app start`
- Do NOT push or open a PR.

## Steps

### Step 1: The lock screen

Create `lib/features/authentication/presentation/lock_screen.dart`, built from
plan 010's components:

```
┌──────────────────────────────────────────┐
│  ▓▓▓▓▓▓▓▓ AMBER band ▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓  │
│              مرغداری                      │
├──────────────────────────────────────────┤
│                                           │
│   رمز عبور                    [ ● ● ● ● ] │  ← obscured, numeric keypad
│                                           │
│   [ ورود ]                                │  ← PrimaryAction, 64dp
│                                           │
│   [ 👆 ورود با اثر انگشت ]                 │  ← only when enabled+available
│                                           │
└──────────────────────────────────────────┘
```

```dart
final class LockScreen extends StatefulWidget {
  const LockScreen({
    required this.authController,
    required this.biometricEnabled,
    required this.onUnlocked,
    super.key,
  });
```

Requirements:

- Numeric keyboard, obscured input, parsed leniently — `PinService` already
  normalises Persian and Arabic digits (`pin_service.dart:112-120`), so pass
  the raw text straight through and let it normalise.
- **Biometric first when enabled.** If `biometricEnabled` is true, attempt
  `unlockWithBiometrics()` once automatically in `initState`. On success call
  `onUnlocked`. On failure or unavailability, fall through to the PIN field —
  never block on it, and always keep the PIN path visible (spec: "with PIN
  fallback").
- **Rate-limit failed attempts.** After 5 consecutive failures, disable the
  submit action for 30 seconds with a Persian message showing the remaining
  time; reset the counter on success. Keep the counter in widget state only —
  persisting it would need a new storage key and a decision about surviving
  restarts, and an in-memory counter still defeats casual repeated guessing.
- **Never reveal whether a PIN exists.** `unlockWithPin` returns `false` both
  for a wrong PIN and for no stored PIN; show the same message for both.
- No "forgot PIN" link. There is no recovery, and offering one that leads
  nowhere is worse than its absence.

**Verify**: `flutter analyze` → clean; tests in step 4.

### Step 2: Gate startup on it

In `lib/app/app.dart`:

- Retain `pinService` on `_AppSession` and construct an `AuthController` in
  `open()` (plan 014 may have already added it — if so, reuse that one rather
  than constructing a second).
- In `_StartupContentState`, add `var _unlocked = false;` and change `build`:

```dart
  Widget build(BuildContext context) {
    if (!widget.session.hasProfile && !_initialized) {
      return OnboardingScreen(
        controller: widget.session.onboardingController,
        onCompleted: () => setState(() {
          _initialized = true;
          _unlocked = true;      // just set the PIN; don't ask for it again
        }),
      );
    }
    if (!_unlocked) {
      return LockScreen(
        authController: widget.session.authController,
        biometricEnabled: widget.session.biometricEnabled,
        onUnlocked: () => setState(() => _unlocked = true),
      );
    }
    return AppShell(...);
  }
```

The `_unlocked = true` on onboarding completion matters: a farmer who has just
typed their new PIN should not immediately be asked for it again.

**Verify**: `flutter test test/app/app_startup_test.dart` → the existing
first-launch test still passes (onboarding path is unchanged).

### Step 3: Handle the no-stored-PIN case explicitly

There is a state this plan must not brick: a profile row exists but no PIN is
stored in secure storage. This can happen if secure storage was cleared (app
data wipe on some devices, or a restore onto a new phone).

`unlockWithPin` returns `false` forever in that state, so the farmer would be
permanently locked out of their own database.

Handle it: in `_AppSession.open()`, read
`keyStore.read(AuthController.pinStorageKey)` and expose `hasStoredPin`. If a
profile exists but `hasStoredPin` is false, show a screen that explains the
situation in Persian and lets the farmer **set a new PIN** — the database key
is independent of the PIN, so the data is still readable and this is safe.

This is not a backdoor: it requires physical possession of an unlocked phone
whose secure storage was already wiped, which is strictly weaker than the
attacker having the device anyway. Say that in a code comment so the next
reader does not "fix" it.

**Verify**: a test asserting that a profile with no stored PIN routes to
set-PIN rather than to a lock screen that can never open.

### Step 4: Tests for the lock

Create `test/features/authentication/presentation/lock_screen_test.dart`:

- correct PIN calls `onUnlocked` exactly once
- wrong PIN shows a Persian message and does not call `onUnlocked`
- Persian-digit PIN entry (`۱۲۳۴`) unlocks when the stored PIN is `1234` —
  `PinService` normalises, so this must work
- with `biometricEnabled: true` and an available fake, biometric success calls
  `onUnlocked` without any PIN entry
- with `biometricEnabled: true` and a **failing** biometric fake, the PIN field
  remains usable and a correct PIN still unlocks
- 5 wrong attempts disable the action; the message names the wait
- the same message is shown for "wrong PIN" and "no PIN stored"

Use the fakes from `test/app/app_startup_test.dart:39-58` (`_FakeKeyStore`,
`_FakeBiometricService`) rather than writing new ones; extend
`_FakeBiometricService` with a constructor flag for availability and success.

**Verify**: `flutter test test/features/authentication` → all pass.

### Step 5: Change PIN from settings

Create `lib/features/authentication/presentation/change_pin_screen.dart`:
current PIN → new PIN → confirm new PIN. Verify the current PIN with
`unlockWithPin` **before** accepting the new one, then call
`AuthController.configurePin` (which already exists and is unused).

Add a row in the settings screen's account section that pushes it.

Spec §2 requires "Set and change a local PIN"; the set half exists, this is
the change half.

**Verify**: `flutter test test/features/authentication` → includes a case that
a wrong current PIN leaves the stored hash unchanged.

### Step 6: Full suite

```bash
flutter analyze
flutter test
flutter test test/integration_full_v1_flow_test.dart
```

**Verify**: `No issues found!`, `All tests passed!`.

## Test plan

- `test/features/authentication/presentation/lock_screen_test.dart` — the seven
  cases in step 4.
- `test/features/authentication/presentation/change_pin_screen_test.dart` —
  correct current PIN changes the hash; wrong one does not; mismatched
  confirmation is rejected.
- `test/app/app_startup_test.dart` — a profile with a stored PIN routes to the
  lock screen; a profile without one routes to set-PIN; onboarding completion
  does not show the lock screen.
- Structural pattern: the fakes and `testWidgets` shape in
  `test/app/app_startup_test.dart`.
- Verification: `flutter test` → all pass.

## Done criteria

ALL must hold:

- [x] `flutter analyze` exits 0 with `No issues found!`
- [x] `flutter test` exits 0 with `All tests passed!`
- [x] `grep -rn "AuthController(" lib/` shows a production construction
- [x] A test proves the dashboard is unreachable without a correct PIN
- [x] A test proves a Persian-digit PIN unlocks
- [x] A test proves biometric failure still permits PIN unlock
- [x] A test proves a profile with no stored PIN is not permanently locked out
- [x] `git diff --stat -- lib/core/security/pin_service.dart` is empty
- [x] `grep -rn "databaseKey\|encryption_key" lib/features/authentication/`
      returns no matches — the PIN and the database key remain independent
- [x] `plans/README.md` status row updated

## STOP conditions

Stop and report back (do not improvise) if:

- Any "Current state" excerpt does not match the live code.
- You conclude `PinService` must change. It must not — every stored hash
  depends on its exact normalisation.
- You are tempted to derive the database encryption key from the PIN, or to
  store the PIN anywhere other than the existing secure-storage key. Both are
  explicitly forbidden by the spec and `CLAUDE.md`.
- The rate limit can lock a farmer out of their own data in a way that
  survives an app restart. It must not — the counter is in-memory only.
- You cannot make the no-stored-PIN recovery path safe. Report it and leave the
  lock **unshipped** rather than shipping one that can permanently deny a
  farmer access to their own records.
- `test/integration_full_v1_flow_test.dart` fails because it now hits a lock
  screen. Report it; the acceptance test may need to unlock, which is a
  legitimate test change — but flag it rather than making it silently.

## Maintenance notes

- **This locks on cold start only.** Backgrounding the app and returning does
  not re-lock. That is the obvious follow-up: a `WidgetsBindingObserver` on
  `AppLifecycleState.paused` plus a timeout (e.g. re-lock after 5 minutes
  backgrounded). It needs a product decision on the timeout, which is why it is
  not here. Before that follow-up sets `_unlocked = false` on a timeout,
  `_AppSession.hasStoredPin` must be promoted from a cold-start snapshot to a
  live flag — set `true` alongside `_unlocked` in `_refreshAfterOnboarding` and
  in `SetNewPinScreen`'s `onPinSet`. Today it stays a stale `false` for a
  just-onboarded or just-recovered session, so a resume-lock that re-runs
  `resolveStartupRoute` against the stale value would route a recovered
  cleared-storage session back to `SetNewPinScreen` with no challenge. Until
  that promotion happens, the `!initialized` clause in `resolveStartupRoute`
  rule 2 is what holds that line — keep it.
- `AuthController.biometricEnabledStorageKey` (`auth_controller.dart:13`) is
  declared and never used — the biometric preference lives in the
  `AppProfiles` row instead. Two homes for one setting is a trap; delete the
  unused constant when someone next touches that file.
- Onboarding writes the PIN hash directly (`onboarding_controller.dart:50`)
  rather than via `AuthController.configurePin`. Both produce the same value
  today. If `configurePin` ever gains behaviour, onboarding must be switched to
  call it.
- A reviewer should scrutinise: that no code path reaches `AppShell` without
  unlocking, that PIN failure messages never distinguish "wrong" from "not
  set", and that the rate limit cannot become a permanent lockout.
