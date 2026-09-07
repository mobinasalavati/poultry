# Plan 013: Close out a flock, and show FCR and cost-per-unit honestly

> phased-delivery: stage=phase-plan planning_baseline=74a7f449d02930f6bd33233bc51104c4b41e893f roadmap=unknown status=complete

> **Executor instructions**: Follow this plan step by step. Run every
> verification command and confirm the expected result before moving to the
> next step. If anything in the "STOP conditions" section occurs, stop and
> report — do not improvise. When done, update the status row for this plan
> in `plans/README.md`.
>
> **Drift check (run first)**: `git diff --stat <baseline SHA from plans/README.md>..HEAD -- lib/features/flocks lib/features/reports`
> If any file changed since the baseline, compare the "Current state" excerpts
> against the live code before proceeding; on a mismatch, treat it as a STOP
> condition.

## Status

- **Priority**: P2
- **Effort**: M
- **Risk**: MED — introduces the app's first state-transition write
- **Depends on**: `plans/012-finance-income-and-entries.md` (income must be
  recordable for cost-per-unit to mean anything), `plans/010-design-system.md`
- **Category**: gap
- **Planned at**: commit `bceae8d`, 2026-08-26

## Why this matters

A broiler cycle ends when the birds are sold. That moment is what makes the
whole record worth keeping: sold birds and sold kilograms are the denominators
for FCR, cost-per-kilogram and cost-per-bird — the numbers that tell a farmer
whether the cycle made money.

`FlockRepository.complete(FlockCloseout)` is fully implemented, transactional,
and tested. **Nothing calls it.** There is no way to end a flock, so:

- a farmer can never start a second cycle (the one-active-flock invariant
  blocks creation while the first is still `active`),
- `FlockCloseouts` is never written, so `soldBirds` / `soldKg` are never known,
- and `FlockMetrics.fcr` is always `null`, because `liveWeightGainKg` is never
  recorded anywhere.

Meanwhile `AppStrings.insufficientData` (`اطلاعات کافی نیست`) exists, is
asserted by `test/smoke_test.dart:18`, and is displayed by no screen — even
though `CLAUDE.md` and the spec (§6) both require it: "If the denominator is
missing or zero, show `اطلاعات کافی نیست` rather than zero."

This plan closes the cycle and makes the app tell the truth about what it does
and does not know.

## Current state

**The repository method that has no caller** —
`lib/features/flocks/data/flock_repository.dart:71-103`:

```dart
  @override
  Future<void> complete(domain.FlockCloseout closeout) {
    return database.transaction(() async {
      final row = await (database.select(database.flocks)
            ..where((flock) => flock.id.equals(closeout.flockId.value)))
          .getSingleOrNull();
      if (row == null) {
        throw StateError('Flock does not exist');
      }
      if (row.status != domain.FlockStatus.active.name) {
        throw StateError('Only an active flock can be completed');
      }

      final now = DateTime.now().toUtc();
      await (database.update(database.flocks)
            ..where((flock) => flock.id.equals(closeout.flockId.value)))
          .write(
        db.FlocksCompanion(
          status: const Value('completed'),
          updatedAt: Value(now),
        ),
      );
      await database.into(database.flockCloseouts).insert(
            db.FlockCloseoutsCompanion.insert(
              id: _uuid.v4(),
              flockId: closeout.flockId.value,
              closedAt: closeout.closedAt.toUtc(),
              soldBirds: closeout.soldBirds,
              soldKg: Value(closeout.soldKg),
            ),
          );
    });
  }
```

**The domain model** — `lib/features/flocks/domain/flock_models.dart:30-42`:

```dart
final class FlockCloseout {
  const FlockCloseout({
    required this.flockId,
    required this.closedAt,
    required this.soldBirds,
    this.soldKg,
  });

  final FlockId flockId;
  final DateTime closedAt;
  final int soldBirds;
  final double? soldKg;
}
```

**The table has a column the model does not** —
`lib/core/database/tables.dart:87-102`:

```dart
class FlockCloseouts extends Table {
  TextColumn get id => text()();
  TextColumn get flockId => text().references(Flocks, #id)();
  DateTimeColumn get closedAt => dateTime()();
  IntColumn get soldBirds => integer()();
  RealColumn get soldKg => real().nullable()();
  IntColumn get incomeRial => integer().nullable()();   // ← unused
  ...
```

`incomeRial` is never written. **Do not write it either** — income belongs in
`FinancialEntries` where plan 012 puts it, and having two sources for the same
number is how they diverge. Step 6's maintenance note records this.

**FCR is computed correctly and never has data** —
`lib/features/flocks/domain/flock_calculations.dart:16-24`:

```dart
double? fcr({
  required double totalFeedKg,
  required double? liveWeightGainKg,
}) {
  if (totalFeedKg < 0 || liveWeightGainKg == null || liveWeightGainKg <= 0) {
    return null;
  }
  return totalFeedKg / liveWeightGainKg;
}
```

Its only input source — `lib/features/daily_logs/application/daily_log_controller.dart:31-41`:

```dart
      final liveWeightGainKg = logs.fold<double>(
        0,
        (total, log) => total + (log.liveWeightGainKg ?? 0),
      );
      return calculateFlockMetrics(
        ...
        liveWeightGainKg: liveWeightGainKg > 0 ? liveWeightGainKg : null,
      );
```

`DailyLog.liveWeightGainKg` is a real, nullable column
(`tables.dart:74`) — but `DailyLogScreen` has no field for it, so it is always
null and `fcr` always returns `null`.

**The history screen shows status but offers no action** —
`lib/features/flocks/presentation/flock_history_screen.dart:32-42`:

```dart
              return Card(
                child: ListTile(
                  title: Text(flock.name),
                  subtitle: Text('${flock.initialBirds} قطعه'),
                  trailing: Text(
                    flock.status == FlockStatus.active ? 'فعال' : 'تکمیل‌شده',
                  ),
                ),
              );
```

**The unused string** — `lib/app/app_strings.dart:2`:

```dart
  static const insufficientData = 'اطلاعات کافی نیست';
```

**Repo conventions to match**: domain calculations are pure Dart returning
nullable values rather than sentinel zeros (see `fcr` above — follow that);
repository writes are transactional; `ArgumentError`/`StateError` with Persian
messages from `AppStrings` (plan 009).

## Commands you will need

| Purpose      | Command                                                     | Expected on success |
|--------------|-------------------------------------------------------------|---------------------|
| Analyze      | `flutter analyze`                                           | `No issues found!`  |
| Tests        | `flutter test`                                              | `All tests passed!` |
| Focused      | `flutter test test/features/flocks test/features/reports`   | all pass            |
| Acceptance   | `flutter test test/integration_full_v1_flow_test.dart`      | passes              |

**Toolchain note**: if `flutter` fails with
`shared.sh: line 5: $'\r': command not found`, use the Windows toolchain:
`cmd.exe /c "cd /d C:\Users\Mobina\Desktop\Projects\Flutter\Poultryfarm && flutter test"`.

**Do NOT run `dart run build_runner build`** — no table changes.

## Scope

**In scope**:
- `lib/features/flocks/domain/flock_calculations.dart` (add cost-per-unit)
- `lib/features/flocks/application/flock_controller.dart` (add `completeFlock`)
- `lib/features/flocks/presentation/flock_closeout_screen.dart` (create)
- `lib/features/flocks/presentation/flock_history_screen.dart` (add the action)
- `lib/features/daily_logs/presentation/daily_log_screen.dart` (one optional field)
- `lib/features/reports/presentation/reports_screen.dart` (FCR + insufficient-data display)
- `lib/app/app_strings.dart`
- The matching tests

**Out of scope** (do NOT touch, even though they look related):
- `lib/features/flocks/data/flock_repository.dart`'s `complete` method. It is
  already correct and tested; this plan calls it, it does not change it.
- `lib/core/database/tables.dart` — no schema change. In particular do not
  start writing `FlockCloseouts.incomeRial`.
- Cancelling a flock. `FlockStatus` has only `active` and `completed`
  (`flock_models.dart:1`), while the spec (§4) lists `cancelled` as a third
  state. Adding it means touching the enum, the `_toDomain` switch
  (`flock_repository.dart:111-115`, which throws on unknown status) and the
  schema's stored strings — a bigger change than this plan.
- Reports across multiple completed flocks ("historical comparisons") — spec
  §2 lists it as should-have v1.x.

## Git workflow

- Branch: `advisor/013-flock-closeout-and-fcr`
- Commit per step; e.g. `feat(flocks): close out a flock with sold birds and weight`
- Do NOT push or open a PR.

## Steps

### Step 1: Cost-per-unit calculations that return null, not zero

Add to `lib/features/flocks/domain/flock_calculations.dart`, matching `fcr`'s
shape exactly — nullable return, guard clauses, no sentinel zeros:

```dart
/// Cost per sold kilogram, or null when [soldKg] is missing or not positive.
double? costPerKg({required int totalExpensesRial, required double? soldKg});

/// Cost per sold bird, or null when [soldBirds] is not positive.
double? costPerBird({required int totalExpensesRial, required int soldBirds});
```

Both must return `null` rather than `0` or `infinity` when the denominator is
missing or zero — that null is what drives the `اطلاعات کافی نیست` display in
step 6, and it is the spec's explicit rule (§6).

Add cases to `test/features/flocks/domain/flock_calculations_test.dart`:
positive denominator, zero denominator → null, null `soldKg` → null, negative
denominator → null.

**Verify**: `flutter test test/features/flocks/domain` → all pass.

### Step 2: Controller method

Add to `lib/features/flocks/application/flock_controller.dart`:

```dart
  Future<void> completeFlock(FlockCloseout closeout) =>
      repository.complete(closeout);
```

Read the existing `createActiveFlock` in that file first and match its style
(it is a thin pass-through with validation living in the repository).

**Verify**: `flutter analyze` → clean.

### Step 3: The closeout screen

Create `lib/features/flocks/presentation/flock_closeout_screen.dart`, built from
plan 010's components:

```
┌──────────────────────────────────────────┐
│ تکمیل گله                                 │
├──────────────────────────────────────────┤
│ گله: گله بهار                             │
│ پرندگان زنده: ۹٬۴۲۰                       │
│                                           │
│ تعداد پرنده فروخته‌شده        [    ] قطعه │  ← NumberField, required
│ وزن کل فروش                [    ] کیلوگرم │  ← NumberField, optional
│                                           │
│ ⓘ بدون وزن فروش، ضریب تبدیل و هزینه هر    │
│   کیلوگرم محاسبه نمی‌شود.                  │  ← why the optional field matters
│                                           │
│ [ تکمیل گله ]                             │  ← PrimaryAction, 64dp
└──────────────────────────────────────────┘
```

Requirements:
- `soldBirds` is required; `soldKg` is optional and its absence is explained
  inline (the hint above), because a farmer who skips it silently loses FCR.
- Validate `soldBirds >= 0` and `soldBirds <= liveBirds`, with a Persian
  message. Selling more birds than are alive is a data-entry error.
- **Confirm before completing** with an `AlertDialog`: this ends the cycle and
  is not reversible in the app (spec §7, "Confirm destructive actions"). The
  dialog names the flock and the sold-bird count.
- Busy state on the action so a double-tap cannot fire two completions — the
  second would throw `StateError` from the repository, which the farmer would
  see as a confusing error.
- On success, pop back to the history screen.
- Catch `StateError` (flock not active / not found) and `ArgumentError` and
  show the Persian message.

**Verify**: `flutter test test/features/flocks/presentation/flock_closeout_screen_test.dart`
(write it) → covers: valid closeout calls the controller; sold birds > live
birds is rejected; the confirmation dialog can be dismissed without completing;
double-tap completes once.

### Step 4: Reach it from the history screen

In `flock_history_screen.dart`, the active flock's row gains a
`تکمیل گله` action at `targetMin` height that pushes the closeout screen.
Completed flocks show their closeout summary instead (sold birds, sold kg) —
which requires reading `FlockCloseouts`.

**The repository has no method to read closeouts.** Add one:

```dart
  /// The closeout record for a completed flock, or null when none exists.
  Future<FlockCloseout?> closeoutFor(FlockId flockId);
```

to the `FlockRepository` interface and its Drift implementation, mapping the
row to the domain model. Note the table's `incomeRial` column has no
counterpart on `FlockCloseout` — leave it unread.

Refresh the list after a completion returns (the screen currently uses a
`FutureBuilder` with `repository.history()` called inside `build`, which
re-runs on every rebuild — leave that alone here; it is a known smell that
plan 006's pattern would fix, and changing it is out of scope).

**Verify**: `flutter test test/features/flocks` → all pass.

### Step 5: Let the farmer record weight gain

FCR needs `liveWeightGainKg`, which no screen collects. Add **one optional
field** to `daily_log_screen.dart`:

- label `افزایش وزن (کیلوگرم)`, optional, parsed with `tryParsePersianDouble`
- passed as `liveWeightGainKg` in the `DailyLogDraft`
- placed last, after temperature, so it does not slow down the common path

`validateDailyLog` already rejects a negative value
(`daily_log_validators.dart:23-25`), so no validation change is needed.

Keep it optional and unobtrusive: most farmers weigh a sample only occasionally,
and making this required would break the "record a daily log in under one
minute" success criterion (spec §10).

**Verify**: `flutter test test/features/daily_logs` → passes; add a case that a
log saved with a weight value produces a non-null `FlockMetrics.fcr` through
`DailyLogController.watchMetrics`.

### Step 6: Display FCR and cost-per-unit — or say the data is missing

In `reports_screen.dart`, add a `Section` for performance metrics showing:

- ضریب تبدیل غذایی (FCR)
- هزینه هر کیلوگرم
- هزینه هر پرنده

Each renders its number when available, and **`AppStrings.insufficientData`
when the calculation returns null** — never `0`, never `—`, never a blank. This
is the spec's explicit requirement and the reason the constant exists.

`ReportState.metrics` is currently always `null`
(`report_models.dart:63` — the controller never populates it). You need FCR on
this screen, so `ReportController.watchReport` must set `metrics`. It already
has the daily logs in hand; call
`dailyLogController.watchMetrics(...)`-equivalent logic or
`calculateFlockMetrics` directly with the values it already folds. Adding this
one field to an existing state object is in scope; adding new repository
methods is not.

For cost-per-unit you also need the closeout. If the flock is still active
there is no closeout, so both cost figures correctly show
`اطلاعات کافی نیست` — that is the honest answer, not a gap.

**Verify**: `flutter test test/features/reports` → passes, including a case
asserting `اطلاعات کافی نیست` renders when weight data is absent, and a real
number when it is present.

### Step 7: Full suite

```bash
flutter analyze
flutter test
flutter test test/integration_full_v1_flow_test.dart
```

**Verify**: `No issues found!`, `All tests passed!`.

## Test plan

- `test/features/flocks/domain/flock_calculations_test.dart` — `costPerKg` and
  `costPerBird`, including every null-returning path.
- `test/features/flocks/presentation/flock_closeout_screen_test.dart` — the
  four cases in step 3.
- `test/features/flocks/data/flock_repository_test.dart` — `closeoutFor`
  returns the record after `complete`, and null before.
- `test/features/daily_logs/` — weight gain reaches the draft and produces a
  non-null FCR.
- `test/features/reports/presentation/reports_screen_test.dart` —
  `اطلاعات کافی نیست` when data is missing; real values when present.
- Structural patterns: existing files in each of those directories.
- Verification: `flutter test` → all pass.

## Done criteria

ALL must hold:

- [ ] `flutter analyze` exits 0 with `No issues found!`
- [ ] `flutter test` exits 0 with `All tests passed!`
- [ ] `grep -rn "completeFlock\|repository.complete" lib/features/flocks/` shows
      a real call path from the UI
- [ ] `grep -rn "insufficientData" lib/features/` shows it rendered by the
      reports screen
- [ ] A test asserts `اطلاعات کافی نیست` appears when FCR is unavailable
- [ ] `git diff --stat -- lib/core/database/` is empty
- [ ] `grep -n "incomeRial" lib/` returns matches only in `tables.dart` — the
      column is still unwritten
- [ ] `flutter test test/integration_full_v1_flow_test.dart` passes
- [ ] `plans/README.md` status row updated

## STOP conditions

Stop and report back (do not improvise) if:

- Any "Current state" excerpt does not match the live code.
- Plan 012 has not landed — without income entries, cost-per-unit is
  arithmetically fine but the profit context around it is meaningless.
- You conclude `FlockRepository.complete` needs changing. It does not.
- Completing a flock leaves the dashboard showing the completed flock as
  active. That means the dashboard's `flockRepository.active()` result is
  cached somewhere it should not be — report it rather than adding a refresh
  hack; it may be plan 006's stream behaviour.
- You need a `cancelled` flock status to express something. It is out of scope;
  report what you were trying to express.
- Displaying FCR requires a new repository method. It should not — the report
  controller already reads the logs it needs.

## Maintenance notes

- **`FlockCloseouts.incomeRial` stays unwritten deliberately.** Sale income
  belongs in `FinancialEntries` (plan 012) so there is one source of truth for
  money. If the column is still unused when a schema migration next happens, it
  should be dropped.
- After this plan a farmer can complete a cycle and start a new one. That makes
  the app's second flock the first real test of the one-active-flock invariant
  in production — worth checking manually on device.
- `FlockStatus` still lacks `cancelled` (spec §4). A flock that dies out or is
  abandoned currently has to be "completed" with zero sold birds, which
  pollutes the history. Worth a follow-up.
- **`flock_repository.dart` normalises `closedAt` to UTC on read but not
  `arrivalDate`.** `closeoutFor` does `closedAt: row.closedAt.toUtc()` while
  `_toDomain` passes `row.arrivalDate` through as Drift returns it (correct
  instant, but flagged local). Benign today — every current consumer treats
  `arrivalDate` as an instant (`utcDayKey` calls `.toUtc()`, `formatJalali`
  calls `.toLocal()`, Drift's `orderBy` sorts the stored column) — but a
  reader who sees `closeoutFor` normalising will reasonably assume `_toDomain`
  does too, and any new consumer that reads `.year`/`.month`/`.day` off
  `arrivalDate` directly, or compares it to a `DateTime.utc(...)` literal, gets
  a silent off-by-one near midnight. Fix it centrally the next time this file
  is open for unrelated reasons: normalise in `_toDomain` and add a repository
  round-trip test asserting `arrivalDate.isUtc`.
- `flock_history_screen.dart` still calls `repository.history()` inside
  `build()`, re-running the query on every rebuild. Deliberately untouched
  here; the same fix pattern as plan 006 applies.
- A reviewer should scrutinise: every metric that can be unavailable shows
  `اطلاعات کافی نیست` rather than a zero, the closeout confirmation cannot be
  bypassed, and the weight-gain field did not become required.
