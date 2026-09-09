# Plan 018: Test the app as it is assembled, not just its parts

> phased-delivery: stage=phase-plan planning_baseline=4bcb6c3f9198fb42cfd7b2b40ae4a8027d26752d roadmap=unknown

> **Executor instructions**: Follow this plan step by step. Run every
> verification command and confirm the expected result before moving to the
> next step. If anything in the "STOP conditions" section occurs, stop and
> report — do not improvise. When done, update the status row for this plan
> in `plans/README.md`.
>
> **Drift check (run first)**: `git diff --stat <baseline SHA from plans/README.md>..HEAD -- test lib/app`
> Compare the "Current state" excerpts against the live code before
> proceeding; on a mismatch, treat it as a STOP condition.

## Status

- **Priority**: P2
- **Effort**: M
- **Risk**: LOW
- **Depends on**: `plans/007-settings-wiring.md`,
  `plans/012-finance-income-and-entries.md`, `plans/014-backup-restore-ui.md`
  — this plan tests what those wire up, so run it after them
- **Category**: tests
- **Planned at**: commit `bceae8d`, 2026-08-26

## Why this matters

The suite is green — 84 tests, `flutter analyze` clean — and it did not catch a
single one of these:

- the settings screen's currency callback being `(_) {}` in the real app
- income being impossible to record, so every profit figure was wrong
- daily logs keyed by timestamp, producing two rows per day
- the report's finance card ignoring the selected period
- backup being unreachable from any screen

The reason is structural: the widget tests supply their own collaborators and
assert those collaborators were called. `settings_screen_test.dart` passes
`onCurrencyChanged: (value) => selectedCurrency = value` and asserts
`selectedCurrency` changed — which proves the widget invokes its callback, and
says nothing about what the app passes in. Every one of the bugs above lives in
the gap between a component and its wiring.

This plan adds the missing layer: tests that assemble the app the way
`_AppSession` does and assert end-to-end outcomes. It is not about coverage
percentage; it is about the specific class of bug the current suite is blind
to.

There is also a stale claim to fix. `docs/release-checklist.md:41` refers to
`integration_test/full_v1_flow_test.dart` — the `integration_test/` directory
exists and is **empty**.

## Current state

**The test that proves a callback, not a wiring** —
`test/features/settings/settings_screen_test.dart:7-36`:

```dart
  testWidgets('updates currency and biometric preferences locally', (tester) async {
    CurrencyUnit? selectedCurrency;
    bool? selectedBiometric;
    await tester.pumpWidget(
      MaterialApp(
        home: SettingsScreen(
          farmName: 'مزرعه نمونه',
          currencyUnit: CurrencyUnit.rial,
          biometricEnabled: false,
          onCurrencyChanged: (value) => selectedCurrency = value,
          onBiometricChanged: (value) async {
            selectedBiometric = value;
            return true;
          },
        ),
      ),
    );
    ...
    expect(selectedCurrency, CurrencyUnit.toman);
    expect(selectedBiometric, isTrue);
  });
```

Meanwhile the app passed `onCurrencyChanged: (_) {}`
(`dashboard_screen.dart:190` before plan 007).

**The test whose fixture hid a bug** —
`test/features/daily_logs/data/daily_log_repository_test.dart:31`:

```dart
    final date = DateTime.utc(2026, 1, 2);
```

Already-normalised midnight, so the timestamp-keying bug could not appear.

**Hand-written fakes where the repo prefers real collaborators** —
`test/features/dashboard/dashboard_screen_test.dart:95-177` defines
`_FakeFlockRepository`, `_FakeDailyLogRepository`, `_FakeFinanceRepository` and
`_FakeScheduleRepository`. `CLAUDE.md` says: "The suite favors real
collaborators over mocks … prefer exercising real Drift repositories (e.g.
against an in-memory/temp database) over hand-written fakes."
`test/features/dashboard/dashboard_controller_test.dart:24` does use a real
`DriftScheduleRepository(database)` — that is the pattern to follow.

**The existing acceptance test** —
`test/integration_full_v1_flow_test.dart`, one test covering onboarding →
activation → flock/log/finance/schedule → encrypted backup/restore against real
Drift. It is the best test in the repo and the model for this plan's additions.

**The stale reference** — `docs/release-checklist.md:40-42`:

```markdown
- [x] Host acceptance flow passed with real Drift persistence: `flutter test --no-pub test/integration_full_v1_flow_test.dart`.
- [ ] Android device integration runner (`flutter test integration_test/full_v1_flow_test.dart`) requires the SDK `integration_test` package and its uncached `webdriver` dependency in this environment; it was not represented as a passing device check.
```

`ls integration_test/` → empty.

**Repo conventions to match**: tests mirror `lib/`'s structure under `test/`;
real in-memory Drift (`AppDatabase(NativeDatabase.memory())`) with
`tearDown(() => database.close())`; the fakes for platform services
(`_FakeKeyStore`, `_FakeBiometricService`) live in
`test/app/app_startup_test.dart:39-58` and should be reused rather than
duplicated.

## Commands you will need

| Purpose      | Command                                                | Expected on success |
|--------------|--------------------------------------------------------|---------------------|
| Analyze      | `flutter analyze`                                      | `No issues found!`  |
| Tests        | `flutter test`                                         | `All tests passed!` |
| Acceptance   | `flutter test test/integration_full_v1_flow_test.dart` | passes              |
| Wiring       | `flutter test test/app/wiring`                         | all pass            |

**Toolchain note**: if `flutter` fails with
`shared.sh: line 5: $'\r': command not found`, use the Windows toolchain:
`cmd.exe /c "cd /d C:\Users\Mobina\Desktop\Projects\Flutter\Poultryfarm && flutter test"`.

## Scope

**In scope**:
- `test/support/` (create — shared fakes and builders)
- `test/app/wiring/` (create — the new wiring tests)
- `test/integration_full_v1_flow_test.dart` (extend)
- `test/features/dashboard/dashboard_screen_test.dart` (convert fakes → real repos)
- `docs/release-checklist.md` (correct the stale reference)
- `lib/app/app.dart` — **only** if `_AppSession` cannot be constructed from a
  test without a change; see step 2's constraint

**Out of scope** (do NOT touch, even though they look related):
- **Production behaviour.** If a new test fails, that is a finding to report,
  not a licence to change `lib/`. The one exception is step 2's narrow
  testability seam.
- Deleting existing tests. The component-level tests are not wrong; they are
  incomplete. Keep them.
- Chasing a coverage number.
- Device-only concerns — notifications, exact alarms, biometrics, reboot, real
  APK signing. `docs/release-checklist.md` owns those and they stay manual.
- Adding a mocking framework. `mocktail` is a declared dependency and largely
  unused; leave it that way rather than expanding its use.

## Git workflow

- Branch: `advisor/018-wiring-and-acceptance-tests`
- Commit per step; e.g. `test: cover settings persistence end to end`
- Do NOT push or open a PR.

## Steps

### Step 1: Consolidate the test doubles

Create `test/support/fakes.dart` holding the platform fakes currently
duplicated across files — `FakeKeyStore` and `FakeBiometricService` (from
`test/app/app_startup_test.dart:39-58`), with the biometric one taking
constructor flags for availability and authentication result.

Create `test/support/database.dart` with a helper that builds an in-memory
`AppDatabase` plus a seeded active flock, since almost every repository test
repeats that setup (see `daily_log_repository_test.dart:12-26`).

Update the existing tests to import these rather than declaring their own.
**Do not change any assertion while doing so** — this step must be
behaviour-neutral.

**Verify**: `flutter test` → `All tests passed!` with the same test count as
before.

### Step 2: A test-constructible app session

The wiring tests need to build the object graph the way `_AppSession.open()`
does. `_AppSession` is private and `open()` reads real secure storage and the
real documents directory, so it cannot run in a test.

Add a narrow seam — the smallest change that makes the graph testable:

```dart
// lib/app/app.dart
@visibleForTesting
static _AppSession forTesting({
  required AppDatabase database,
  required SecureKeyStore keyStore,
  required BiometricService biometricService,
}) { ... }
```

and make `_AppSession` non-private (`AppSession`) so tests can name its type.

**Constraint**: this seam must contain **no logic that production does not
also run**. It constructs the same controllers from injected dependencies —
nothing more. If you find yourself adding a branch that only tests take, stop:
a seam that diverges from production tests nothing.

If you can build the graph without touching `lib/` at all, prefer that and skip
this step.

**Verify**: `flutter analyze` → clean; `grep -n "forTesting" lib/app/app.dart`
shows one method with no conditional logic.

### Step 3: The settings wiring test

Create `test/app/wiring/settings_wiring_test.dart`. This is the test that would
have caught `onCurrencyChanged: (_) {}`.

Build the real graph (step 2), pump `AppShell`, navigate to settings via the
`حساب مزرعه` action, change the currency to ریال, and assert the
**`AppProfiles` row in the database** now reads `'rial'`. Not a callback — the
row.

Then assert the change is visible: pop back and confirm a money figure renders
with `ریال` rather than `تومان`.

Same for the biometric toggle: flip it, assert the row's `biometricEnabled` is
`true`.

**Verify**: `flutter test test/app/wiring/settings_wiring_test.dart` → passes.
Then temporarily revert the wiring in `dashboard_screen.dart` to `(_) {}`,
re-run, confirm it **fails**, and restore. A wiring test that passes against
broken wiring is worthless.

### Step 4: The money round-trip test

Create `test/app/wiring/money_round_trip_test.dart`. This is the test that
would have caught the تومان-in / ریال-out contradiction.

With the profile set to تومان: enter `۵۰٬۰۰۰` in the finance screen, save, and
assert (a) the stored `amountRial` is `500000`, and (b) the dashboard and
reports screens render `۵۰٬۰۰۰ تومان` — the same number the farmer typed.

Repeat with the profile set to ریال: entering `۵۰۰٬۰۰۰` stores `500000` and
displays `۵۰۰٬۰۰۰ ریال`.

The property being pinned: **what the farmer types is what the farmer sees**,
in whichever unit they chose.

**Verify**: `flutter test test/app/wiring/money_round_trip_test.dart` → passes.

### Step 5: The daily-log day test

Create `test/app/wiring/daily_log_day_test.dart`: through the **screen**, not
the repository, save a log in the morning and again in the afternoon of the
same day (inject the date via `DailyLogScreen`'s existing `date` parameter),
and assert one row exists with the second set of values.

Plan 004 tests this at the repository level; this asserts the screen's caller
passes a date the repository can key on — the other half of that bug.

**Verify**: `flutter test test/app/wiring/daily_log_day_test.dart` → passes.

### Step 6: Convert the dashboard tests to real repositories

Replace the four hand-written fakes in
`test/features/dashboard/dashboard_screen_test.dart` with real Drift
repositories over an in-memory database, using
`test/features/dashboard/dashboard_controller_test.dart` as the pattern and
`test/support/database.dart` from step 1.

**Keep every existing assertion.** If one cannot be satisfied by real
repositories, that is a finding — report it rather than dropping the assertion.

**Verify**: `flutter test test/features/dashboard` → all pass;
`grep -c "_Fake" test/features/dashboard/dashboard_screen_test.dart` → 0.

### Step 7: Extend the acceptance test

Add to `test/integration_full_v1_flow_test.dart` the paths the current one does
not cover, in the same style:

- record an **income** entry and assert `FinanceSummary.profit` goes positive
  (plan 012's feature — the current acceptance test predates it)
- **complete a flock** and assert a new flock can then be created (plan 013)
- a **failed restore** (wrong backup password) leaves existing data byte-for-
  byte unchanged — the spec's most important backup guarantee (§5, §9) and
  currently untested end to end

**Verify**: `flutter test test/integration_full_v1_flow_test.dart` → passes.

### Step 8: Fix the stale checklist reference

`docs/release-checklist.md:41` cites `integration_test/full_v1_flow_test.dart`,
which does not exist. Either:

- delete the empty `integration_test/` directory and reword the line to say the
  device runner is not present, or
- keep the directory and state plainly that it is empty and the device runner
  is unwritten.

Prefer the first. A checklist that cites a non-existent file trains readers to
distrust it.

**Verify**: every path named in `docs/release-checklist.md` exists —
check each one.

### Step 9: Full suite

```bash
flutter analyze
flutter test
```

**Verify**: `No issues found!`, `All tests passed!`.

## Test plan

This plan *is* the test plan. The new tests, and the bug each exists to catch:

| Test | Bug it would have caught |
|------|--------------------------|
| `settings_wiring_test.dart` | `onCurrencyChanged: (_) {}` |
| `money_round_trip_test.dart` | تومان in, ریال out |
| `daily_log_day_test.dart` | two log rows for one day |
| acceptance: income | profit always negative |
| acceptance: flock completion | second cycle impossible |
| acceptance: failed restore | data loss on a bad restore |

Every one must be observed **failing** against the pre-fix behaviour where that
is still reproducible (step 3 spells out how). A test never seen red is a test
never verified.

## Done criteria

ALL must hold:

- [ ] `flutter analyze` exits 0 with `No issues found!`
- [ ] `flutter test` exits 0 with `All tests passed!`
- [ ] `test/app/wiring/` contains the three wiring tests
- [ ] Each wiring test was observed failing against reverted wiring — state
      this explicitly in your report
- [ ] `grep -c "_Fake" test/features/dashboard/dashboard_screen_test.dart` → 0
- [ ] No existing assertion was deleted (`git diff -- test/` shows additions
      and fake-replacement only)
- [ ] `lib/` changes are limited to the step-2 seam, if any
- [ ] Every file path named in `docs/release-checklist.md` exists
- [ ] `plans/README.md` status row updated

## STOP conditions

Stop and report back (do not improvise) if:

- A new wiring test fails and the cause is a **production** bug. Report it with
  evidence and stop — fixing production code inside a testing plan hides the
  finding and mixes two diffs.
- The step-2 seam cannot be added without production logic branching on whether
  it is under test. Report it; a divergent seam is worse than no seam.
- Converting the dashboard fakes to real repositories requires changing an
  assertion.
- A wiring test passes against deliberately-reverted wiring. It is not testing
  what it claims; rewrite it before continuing.
- `test/integration_full_v1_flow_test.dart` becomes slow enough to be annoying
  (say, over 30s on its own). Report it rather than splitting it — its value is
  in being one continuous flow.

## Maintenance notes

- **The rule this plan establishes**: a component test proves a widget calls
  its callback; a wiring test proves the app passes the right one. New features
  that add a callback from `_AppSession` down to a screen need the second kind.
  Worth adding to `CLAUDE.md`'s testing section.
- Device-only verification is still entirely manual and lives in
  `docs/release-checklist.md`: notification permission and delivery,
  exact alarms, reboot rescheduling, biometric fallback, file-picker
  export/import, real APK signing, low-end performance, and field usability
  (gloves, sunlight, Persian numerals, Jalali dates). Nothing in this plan
  reduces that list.
- `integration_test/` (the Flutter device runner) remains unwritten. It is the
  right home for the device checks above if they are ever automated; the
  release checklist notes the dependency problem that blocked it.
- `mocktail` remains a declared dependency with almost no usage. Once these
  tests land, consider removing it rather than letting it invite mock-based
  tests that this codebase deliberately avoids.
- A reviewer should check that each new test genuinely fails against the old
  behaviour — ask for the evidence, since it is the only thing that
  distinguishes a wiring test from a tautology.
