# Plan 011: Collect the first-run settings the app already stores

> phased-delivery: stage=phase-plan planning_baseline=681f4b3ed7b63c76509a68c0d251f5290e47387d roadmap=unknown status=complete

> **Executor instructions**: Follow this plan step by step. Run every
> verification command and confirm the expected result before moving to the
> next step. If anything in the "STOP conditions" section occurs, stop and
> report — do not improvise. When done, update the status row for this plan
> in `plans/README.md`.
>
> **Drift check (run first)**: `git diff --stat <baseline SHA from plans/README.md>..HEAD -- lib/features/onboarding test/app/app_startup_test.dart`
> If either changed since the baseline, compare the "Current state" excerpts
> against the live code before proceeding; on a mismatch, treat it as a STOP
> condition.

## Status

- **Priority**: P2
- **Effort**: M
- **Risk**: LOW
- **Depends on**: `plans/007-settings-wiring.md` (the persistence path),
  `plans/010-design-system.md` (the components the new steps are built from)
- **Category**: gap
- **Planned at**: commit `bceae8d`, 2026-08-26

## Why this matters

`OnboardingController.initialize` accepts a full `OnboardingDraft` —
display name, PIN, currency unit, biometric preference — and writes all four to
the profile. The onboarding screen collects two of them and **hardcodes the
other two**: `currencyUnit: CurrencyUnit.toman, enableBiometric: false`.

So the farmer never chooses their display unit, and biometric unlock is off by
default with no prompt. The profile row is written with values nobody picked.

There is a second problem, and it is the reason this plan exists rather than
being a one-line fix: `test/app/app_startup_test.dart` **asserts the fields are
absent**:

```dart
    expect(find.text('واحد نمایش مبلغ'), findsNothing);
    expect(find.text('فعال‌سازی اثر انگشت'), findsNothing);
```

That directly contradicts the design doc this screen was built from
(`docs/superpowers/plans/2026-08-23-app-startup-design.md:16`): "The
first-launch setup must collect farm name and PIN, **with currency and
biometric options**." A test is currently defending the drift. Somebody has to
decide which is right; this plan says the doc is right and updates the test
accordingly — deliberately, in one place, with the reasoning recorded.

## Current state

**The screen hardcodes two of four values** —
`lib/features/onboarding/presentation/onboarding_screen.dart:83-107`:

```dart
  Future<void> _save() async {
    setState(() {
      _isSaving = true;
      _error = null;
    });
    try {
      await widget.controller.initialize(
        OnboardingDraft(
          displayName: _farmNameController.text,
          pin: _pinController.text,
          currencyUnit: CurrencyUnit.toman,      // ← never chosen
          enableBiometric: false,                // ← never offered
        ),
      );
      if (mounted) widget.onCompleted();
    } on ArgumentError catch (error) {
      if (mounted) setState(() => _error = error.message?.toString());
    } on PinValidationException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'راه‌اندازی انجام نشد');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }
```

Its form today is a farm-name field, a PIN field, an error slot, and a save
button with a busy state (`onboarding_screen.dart:36-81`). The busy-state
handling is correct — keep it.

**The controller already handles all four** —
`lib/features/onboarding/application/onboarding_controller.dart:30-69`:

```dart
  Future<OnboardingResult> initialize(OnboardingDraft draft) async {
    final displayName = draft.displayName.trim();
    if (displayName.isEmpty) {
      throw ArgumentError('نام مزرعه الزامی است');
    }

    final storedPin = await pinService.create(draft.pin);
    final databaseKey = await keyStore.read(databaseKeyStorageKey) ?? ...;
    final biometricEnabled =
        draft.enableBiometric && await biometricService.isAvailable();
    ...
    await database.into(database.appProfiles).insert(
          AppProfile(
            id: profileId,
            displayName: displayName,
            currencyUnit: draft.currencyUnit.name,
            locale: 'fa',
            biometricEnabled: biometricEnabled,
            ...
```

Note `enableBiometric` is already `&&`-ed with device availability, so
requesting it on a device without biometrics degrades safely.

**The test that blocks the fix** — `test/app/app_startup_test.dart:31-36`:

```dart
    expect(find.text('راه‌اندازی مزرعه'), findsOneWidget);
    expect(find.text('نام مزرعه'), findsOneWidget);
    expect(find.text('ذخیره و شروع'), findsOneWidget);
    expect(find.text('واحد نمایش مبلغ'), findsNothing);
    expect(find.text('فعال‌سازی اثر انگشت'), findsNothing);
```

**The strings already exist** in `settings_screen.dart:61` (`واحد نمایش مبلغ`)
and `:77` (`فعال‌سازی اثر انگشت`) — reuse the same wording so the two screens
name the same thing identically (the design system's copy rule).

**Repo conventions to match**: `OnboardingScreen` is a `StatefulWidget`
receiving its controller as a parameter; after plan 010 it is built from
`lib/app/design/` components; strings come from `AppStrings`.

## Commands you will need

| Purpose      | Command                                            | Expected on success |
|--------------|----------------------------------------------------|---------------------|
| Analyze      | `flutter analyze`                                  | `No issues found!`  |
| Tests        | `flutter test`                                     | `All tests passed!` |
| Focused      | `flutter test test/app test/features/onboarding`   | all pass            |

**Toolchain note**: if `flutter` fails with
`shared.sh: line 5: $'\r': command not found`, use the Windows toolchain:
`cmd.exe /c "cd /d C:\Users\Mobina\Desktop\Projects\Flutter\Poultryfarm && flutter test"`.

## Scope

**In scope**:
- `lib/features/onboarding/presentation/onboarding_screen.dart`
- `lib/app/app_strings.dart` (new constants if needed)
- `test/app/app_startup_test.dart`
- `test/features/onboarding/onboarding_controller_test.dart`
- `docs/superpowers/plans/2026-08-23-app-startup-design.md` (one status note)

**Out of scope** (do NOT touch, even though they look related):
- `lib/features/onboarding/application/onboarding_controller.dart` and
  `lib/features/onboarding/domain/onboarding_models.dart`. They already accept
  everything needed. If you think they need changing, that is a STOP condition.
- **Creating the first flock during onboarding.** The spec's first-run flow
  (§7) has seven steps including flock creation and schedule review. This plan
  adds only the two settings the controller already accepts. Flock creation
  during onboarding needs the flock repository wired into the onboarding
  screen, which is a bigger change and a separate decision.
- License activation during first run — plan 017 decides whether licensing
  gates anything at all.
- The PIN's own UX (confirmation field, strength hints) — unchanged here.

## Git workflow

- Branch: `advisor/011-onboarding-completion`
- One commit, e.g. `feat(onboarding): collect currency unit and biometric preference`
- Do NOT push or open a PR.

## Steps

### Step 1: Flip the test that asserts the gap

Change the two `findsNothing` assertions in `test/app/app_startup_test.dart` to
`findsOneWidget`, and add a comment above them recording why:

```dart
    // The first-run flow collects currency and biometric preferences, per
    // docs/superpowers/plans/2026-08-23-app-startup-design.md. These were
    // previously asserted absent, which contradicted that design doc.
    expect(find.text('واحد نمایش مبلغ'), findsOneWidget);
    expect(find.text('فعال‌سازی اثر انگشت'), findsOneWidget);
```

**Verify**: `flutter test test/app/app_startup_test.dart` → **fails** on both
new assertions. That failure is the specification for steps 2 and 3.

### Step 2: Add the currency selector

In `onboarding_screen.dart`, add a currency control between the PIN field and
the error slot. Use the **same label** as the settings screen —
`واحد نمایش مبلغ` — and the same two options (`تومان`, `ریال`).

After plan 010 the settings screen uses a `SegmentedButton` for small choice
sets; match whatever plan 010 left in `settings_screen.dart` so the two screens
present the same choice the same way. Hold the selection in
`_OnboardingScreenState` as `CurrencyUnit _currencyUnit = CurrencyUnit.toman;`
(تومان stays the default — it is what Iranian farmers quote prices in).

Pass `currencyUnit: _currencyUnit` in the `OnboardingDraft`.

**Verify**: `grep -n "CurrencyUnit.toman" lib/features/onboarding/presentation/onboarding_screen.dart`
→ appears as the field's initial value, **not** inside the `OnboardingDraft`
construction.

### Step 3: Add the biometric toggle

Add a `SwitchListTile` (or plan 010's equivalent) labelled
`فعال‌سازی اثر انگشت`, held as `bool _enableBiometric = false;`, passed as
`enableBiometric: _enableBiometric`.

Two behaviours to get right:

- **Offer it only when the device supports it.** Call
  `widget.controller.biometricService.isAvailable()` once in `initState` (it is
  a `Future<bool>`; store the result in state, defaulting to `false` while it
  resolves) and hide the toggle entirely when unavailable. A dead switch is
  worse than no switch.
  `OnboardingController.biometricService` is already a public field
  (`onboarding_controller.dart:27`).
- **The controller re-checks availability anyway**
  (`onboarding_controller.dart:44-45`), so a race cannot enable biometrics on a
  device that lacks them. Do not duplicate that check in the screen's `_save`.

Add a one-line subtitle in `inkMuted` explaining the fallback:
`با رمز عبور هم می‌توانید وارد شوید` — the spec requires PIN fallback always
being available, and the farmer should know before opting in.

**Verify**: `flutter test test/app/app_startup_test.dart` → passes, including
the two assertions flipped in step 1.

Note: the existing test's `_FakeBiometricService` returns
`isAvailable() => false` (`app_startup_test.dart:52-58`), which would hide the
toggle and keep the assertion failing. Add a second fake (or a constructor
flag) returning `true`, and use it for that test — and keep a case with the
unavailable fake asserting the toggle is **absent**.

### Step 4: Test the values actually reach the profile

In `test/features/onboarding/onboarding_controller_test.dart`, add a case
asserting the round trip: `initialize` with `currencyUnit: CurrencyUnit.rial`
and `enableBiometric: true` (with an available fake) writes
`currencyUnit == 'rial'` and `biometricEnabled == true` to the `AppProfiles`
row.

Add the counterpart: `enableBiometric: true` with an **unavailable** service
writes `biometricEnabled == false`.

**Verify**: `flutter test test/features/onboarding` → all pass.

### Step 5: Add a widget test for the full first run

Add a case to `test/app/app_startup_test.dart`: fill the farm name, enter a
valid PIN, select `ریال`, enable biometrics, tap `ذخیره و شروع`, and assert the
profile row written to the in-memory database has `currencyUnit == 'rial'` and
`biometricEnabled == true`.

This is the test that would have caught the hardcoded values in the first
place.

**Verify**: `flutter test test/app` → all pass.

### Step 6: Record the resolution in the design doc

Append a short note under the relevant task in
`docs/superpowers/plans/2026-08-23-app-startup-design.md`:

```markdown
> **Status 2026-…**: Task 3's currency and biometric options were not
> implemented in the original pass, and `test/app/app_startup_test.dart`
> asserted their absence. Implemented and the test corrected in
> `plans/011-onboarding-completion.md`.
```

A doc that a test contradicted for months should say how it was resolved.

**Verify**: `grep -n "Status" docs/superpowers/plans/2026-08-23-app-startup-design.md`
→ shows the note.

### Step 7: Full suite

```bash
flutter analyze
flutter test
flutter test test/integration_full_v1_flow_test.dart
```

**Verify**: `No issues found!`, `All tests passed!`.

## Test plan

- `test/app/app_startup_test.dart`:
  - the two flipped assertions (step 1)
  - toggle hidden when biometrics unavailable
  - full first run persists both chosen values (step 5)
- `test/features/onboarding/onboarding_controller_test.dart`:
  - chosen currency and biometric reach the profile row
  - `enableBiometric: true` on an unsupported device stores `false`
- Structural pattern: the existing fakes in `test/app/app_startup_test.dart`
  (`_FakeKeyStore`, `_FakeBiometricService`) — extend them rather than writing
  new ones.
- Verification: `flutter test` → all pass.

## Done criteria

ALL must hold:

- [ ] `flutter analyze` exits 0 with `No issues found!`
- [ ] `flutter test` exits 0 with `All tests passed!`
- [ ] `grep -n "findsNothing" test/app/app_startup_test.dart` no longer matches
      the currency or biometric lines
- [ ] `grep -n "enableBiometric: false" lib/features/onboarding/presentation/onboarding_screen.dart`
      returns no matches
- [ ] A test asserts the chosen currency reaches the `AppProfiles` row
- [ ] `lib/features/onboarding/application/` and `domain/` are unmodified
      (`git status`)
- [ ] The design doc carries the resolution note
- [ ] `plans/README.md` status row updated

## STOP conditions

Stop and report back (do not improvise) if:

- Any "Current state" excerpt does not match the live code.
- You conclude `OnboardingController` or `OnboardingDraft` needs to change.
  Both already accept all four values.
- Plan 007 has not landed — check
  `ls lib/features/settings/application/settings_controller.dart`. Without it
  the settings screen and onboarding will write the profile through two
  different paths.
- Hiding the biometric toggle when unavailable makes the existing
  `app_startup_test.dart` case unfixable without deleting an assertion. Report
  it; step 3 predicts this and tells you to add a second fake instead.
- You are tempted to add flock creation to the onboarding flow. It is out of
  scope and needs the flock repository threaded into this screen.

## Maintenance notes

- After this plan, first run collects 4 of the spec's 7 steps (profile, PIN,
  biometric, currency). Still missing: create the first flock, review the
  generated health schedule, and license activation. The flock and schedule
  steps become natural once plan 016 exists; licensing waits on plan 017's
  decision.
- Both onboarding (insert) and settings (update) now write the same profile
  columns through different code paths. That is acceptable — creation and
  update genuinely differ — but a third writer would not be. Keep
  `SettingsController` as the only update path.
- A reviewer should check: the biometric toggle is hidden rather than disabled
  on unsupported devices, the PIN-fallback subtitle is present, and the design
  doc note explains the reversed test.
