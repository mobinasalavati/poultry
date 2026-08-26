# Plan 004: Key daily logs by calendar day, not by timestamp

> **Executor instructions**: Follow this plan step by step. Run every
> verification command and confirm the expected result before moving to the
> next step. If anything in the "STOP conditions" section occurs, stop and
> report — do not improvise. When done, update the status row for this plan
> in `plans/README.md`.
>
> **Drift check (run first)**: `git diff --stat <baseline SHA from plans/README.md>..HEAD -- lib/features/daily_logs lib/features/dashboard/presentation`
> If any listed file changed since the baseline, compare the "Current state"
> excerpts against the live code before proceeding; on a mismatch, treat it as
> a STOP condition.

## Status

- **Priority**: P1
- **Effort**: M
- **Risk**: MED — this is the app's primary write path
- **Depends on**: `plans/001-git-baseline.md`
- **Category**: bug
- **Planned at**: commit `bceae8d`, 2026-08-26

## Why this matters

`DailyFlockLogs` is declared with a unique key on `(flockId, logDate)`, and
`CLAUDE.md` records "one `DailyFlockLogs` row per `(flockId, logDate)`" as a
core invariant. In practice the invariant never holds, because `logDate` stores
a full timestamp and the app writes `DateTime.now()` into it.

Concretely: a farmer logs 5 deaths at 09:00, remembers 3 more at 14:00 and logs
again. `upsert` looks for a row whose `logDate` **equals** 09:00, finds nothing,
and inserts a second row. The unique key does not fire, because 09:00 ≠ 14:00.
Now:

- cumulative mortality double-counts, so **live birds is wrong**,
- total feed and water double-count, so **feed-per-bird and FCR are wrong**,
- `forDate` can never find an existing log to edit,
- and `DailyLogController.saveDailyLog` validates the new entry against a
  `currentLiveBirds` computed from the already-double-counted history.

These are the numbers the entire product exists to produce.

There is a second defect in the same code path: the insert stores `logDate`
without `.toUtc()`, while the range query filters with `.toUtc()` bounds. Every
other repository in the codebase normalises to UTC on write. In Iran (UTC+3:30)
that offset silently shifts logs across day boundaries in report filtering.

## Current state

**The caller** — `lib/features/dashboard/presentation/dashboard_screen.dart:219-232`:

```dart
  Future<void> _openDailyLog(FlockId flockId, int currentLiveBirds) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => DailyLogScreen(
          controller: widget.controller.dailyLogController,
          flockId: flockId,
          currentLiveBirds: currentLiveBirds,
          date: DateTime.now(),          // ← full timestamp, local zone
          onSaved: _refreshDashboard,
        ),
      ),
    );
    _refreshDashboard();
  }
```

**The repository** — `lib/features/daily_logs/data/daily_log_repository.dart:22-67`:

```dart
  @override
  Future<DailyLog?> forDate(FlockId flockId, DateTime date) async {
    final row = await (database.select(database.dailyFlockLogs)
          ..where(
            (log) =>
                log.flockId.equals(flockId.value) & log.logDate.equals(date),
          ))
        .getSingleOrNull();
    return row == null ? null : _toDomain(row);
  }

  @override
  Future<void> upsert(DailyLogDraft draft) async {
    final flockId = draft.flockId;
    final date = draft.date;
    if (flockId == null || date == null) {
      throw ArgumentError('Daily logs require a flock and date');
    }

    final existing = await (database.select(database.dailyFlockLogs)
          ..where(
            (log) =>
                log.flockId.equals(flockId.value) & log.logDate.equals(date),
          ))
        .getSingleOrNull();
    final values = DailyFlockLogsCompanion(
      flockId: Value(flockId.value),
      logDate: Value(date),               // ← no .toUtc(), no day truncation
      mortalityCount: Value(draft.mortalityCount),
      feedKg: Value(draft.feedKg),
      waterLiters: Value(draft.waterLiters),
      temperatureCelsius: Value(draft.temperatureCelsius),
      liveWeightGainKg: Value(draft.liveWeightGainKg),
      lastEditedAt: Value(DateTime.now().toUtc()),
    );

    if (existing == null) {
      await database.into(database.dailyFlockLogs).insert(
            values.copyWith(id: Value(_uuid.v4())),
          );
    } else {
      await (database.update(database.dailyFlockLogs)
            ..where((log) => log.id.equals(existing.id)))
          .write(values);
    }
  }
```

The range query in the same file (lines 70-82) **does** normalise:

```dart
          ..where((log) {
            if (start != null && end != null) {
              return log.logDate.isBetweenValues(start.toUtc(), end.toUtc());
            }
            return const Constant(true);
          })
```

**The schema** — `lib/core/database/tables.dart:59-85`, unchanged by this plan:

```dart
class DailyFlockLogs extends Table {
  TextColumn get id => text()();
  TextColumn get flockId => text().references(Flocks, #id)();
  DateTimeColumn get logDate => dateTime()();
  // ...
  @override
  List<Set<Column<Object>>> get uniqueKeys => [
        {flockId, logDate},
      ];
}
```

**Why the existing test misses this** —
`test/features/daily_logs/data/daily_log_repository_test.dart:31`:

```dart
    final date = DateTime.utc(2026, 1, 2);   // already midnight UTC
```

The test passes the same already-normalised value twice, so the upsert path it
exercises is the one that works.

**Repo conventions to match**: every other repository normalises on write with
`.toUtc()` — see `lib/features/finance/data/finance_repository.dart:41`
(`entryDate: draft.entryDate.toUtc()`) and
`lib/features/flocks/data/flock_repository.dart:32`
(`final arrivalDate = (draft.arrivalDate ?? DateTime.now()).toUtc();`). Match
that. `CLAUDE.md`: "Internally store real `DateTime`s in UTC".

## Commands you will need

| Purpose      | Command                                                        | Expected on success |
|--------------|----------------------------------------------------------------|---------------------|
| Install      | `flutter pub get`                                              | `Got dependencies!` |
| Analyze      | `flutter analyze`                                              | `No issues found!`  |
| Tests        | `flutter test`                                                 | `All tests passed!` |
| Focused test | `flutter test test/features/daily_logs/data/daily_log_repository_test.dart` | all pass |
| Acceptance   | `flutter test test/integration_full_v1_flow_test.dart`         | passes              |

**Toolchain note**: if `flutter` fails with
`shared.sh: line 5: $'\r': command not found`, use the Windows toolchain:
`cmd.exe /c "cd /d C:\Users\Mobina\Desktop\Projects\Flutter\Poultryfarm && flutter test"`.

**Do NOT run `dart run build_runner build`** — this plan does not change any
Drift table, so `app_database.g.dart` must not change.

## Scope

**In scope**:
- `lib/core/date/day_key.dart` (create)
- `test/core/date/day_key_test.dart` (create)
- `lib/features/daily_logs/data/daily_log_repository.dart`
- `test/features/daily_logs/data/daily_log_repository_test.dart`

**Out of scope** (do NOT touch, even though they look related):
- `lib/core/database/tables.dart` and `app_database.g.dart`. The schema is
  already correct — `(flockId, logDate)` unique is exactly the right key once
  `logDate` holds a day. Changing the schema would force a migration on an app
  whose `schemaVersion` is still 1, for no benefit.
- `lib/features/dashboard/presentation/dashboard_screen.dart:226`. It may keep
  passing `DateTime.now()`; normalisation belongs in the repository so that
  **every** caller is covered, not just this one. Do not "fix" it at the call
  site as well — one owner for the rule.
- `lib/features/daily_logs/domain/daily_log_validators.dart` — validation logic
  is unrelated and correct.
- The date **display** problem (raw timestamps shown to users) — plan 008.

## Git workflow

- Branch: `advisor/004-daily-log-day-key`
- Commit per step or one commit total; message style Conventional Commits, e.g.
  `fix(daily-logs): key logs by UTC calendar day`
- Do NOT push or open a PR.

## Steps

### Step 1: Write the failing test first

Add a test to `test/features/daily_logs/data/daily_log_repository_test.dart`
that reproduces the real caller's behaviour. Keep the existing test; add:

```
test('two saves on the same calendar day update one row', () async {
  // morning and afternoon of the SAME local day, with real times of day
  final morning = DateTime(2026, 1, 2, 9, 15);
  final afternoon = DateTime(2026, 1, 2, 14, 40);
  ... upsert(mortalityCount: 1, ... date: morning)
  ... upsert(mortalityCount: 3, ... date: afternoon)

  final rows = await database.select(database.dailyFlockLogs).get();
  expect(rows, hasLength(1));                    // ← fails today: returns 2
  expect(rows.single.mortalityCount, 3);
  expect(await repository.forDate(flockId, afternoon), isNotNull);
  expect(await repository.forDate(flockId, morning), isNotNull);  // same day
});
```

Follow the existing file's structure exactly: `AppDatabase(NativeDatabase.memory())`
in `setUp`, `database.createActiveFlock(...)` with `id: 'flock-1'`,
`tearDown(() => database.close())`. This repo tests against real Drift
databases rather than mocks (`CLAUDE.md`); do not introduce a fake.

**Verify**: `flutter test test/features/daily_logs/data/daily_log_repository_test.dart`
→ the **new test fails** with `Expected: an object with length of <1> Actual: ... length of <2>`.
If it passes, STOP — the bug is not what this plan describes.

### Step 2: Add the day-key helper

Create `lib/core/date/day_key.dart`, plain Dart, no Flutter imports:

```dart
/// Truncates [moment] to the start of its calendar day in UTC.
///
/// Daily flock logs are one-per-calendar-day, so the stored `logDate` must be
/// a day, not an instant. Callers pass `DateTime.now()`; this is the single
/// place that turns it into the storage key.
DateTime utcDayKey(DateTime moment) {
  final utc = moment.toUtc();
  return DateTime.utc(utc.year, utc.month, utc.day);
}
```

Note the deliberate choice: truncate **after** converting to UTC, so the key is
stable regardless of the device's zone and matches the `.toUtc()` bounds used
by the range query at `daily_log_repository.dart:75`.

**Verify**: `flutter analyze` → `No issues found!`

### Step 3: Test the helper

Create `test/core/date/day_key_test.dart`, modelled on
`test/core/date/jalali_date_service_test.dart`. Cases:

- `utcDayKey(DateTime.utc(2026, 1, 2, 9, 15))` → `DateTime.utc(2026, 1, 2)`
- `utcDayKey(DateTime.utc(2026, 1, 2, 23, 59, 59))` → `DateTime.utc(2026, 1, 2)`
- `utcDayKey(DateTime.utc(2026, 1, 2))` → unchanged (idempotent)
- `utcDayKey(utcDayKey(x)) == utcDayKey(x)` for some `x` with a time component
- the result's `isUtc` is `true`

**Verify**: `flutter test test/core/date/day_key_test.dart` → all pass.

### Step 4: Normalise inside the repository

In `lib/features/daily_logs/data/daily_log_repository.dart`:

- `import '../../../core/date/day_key.dart';`
- In `forDate`, compute `final key = utcDayKey(date);` and match on
  `log.logDate.equals(key)`.
- In `upsert`, compute `final key = utcDayKey(date);` once, use it **both** for
  the `existing` lookup and for `logDate: Value(key)` in the companion.

Nothing else in the file changes. The insert/update branch logic is already
correct once the lookup works.

**Verify**:
```bash
flutter test test/features/daily_logs/data/daily_log_repository_test.dart
```
→ both tests pass, including the step-1 test that failed before.

### Step 5: Confirm nothing downstream regressed

The metrics pipeline (`DailyLogController.watchMetrics` →
`calculateFlockMetrics`) and the reports pipeline read these rows. Neither
changes, but both must still pass.

```bash
flutter test test/features/daily_logs
flutter test test/features/dashboard
flutter test test/features/reports
flutter test test/integration_full_v1_flow_test.dart
```

**Verify**: all pass.

### Step 6: Full suite

```bash
flutter analyze
flutter test
git diff --stat -- lib/core/database/
```

**Verify**: `No issues found!`, `All tests passed!`, and the `git diff` on
`lib/core/database/` is **empty** — no schema or generated-code change.

## Test plan

- New `test/core/date/day_key_test.dart` — five cases from step 3.
- New case in `test/features/daily_logs/data/daily_log_repository_test.dart` —
  two same-day saves collapse to one row (step 1). This is the regression test
  for the actual defect; it must be seen failing before the fix.
- Structural patterns: `test/features/daily_logs/data/daily_log_repository_test.dart`
  (real in-memory Drift) and `test/core/date/jalali_date_service_test.dart`
  (pure Dart).
- Verification: `flutter test` → all pass, existing tests unedited apart from
  the one addition.

## Done criteria

ALL must hold:

- [ ] `flutter analyze` exits 0 with `No issues found!`
- [ ] `flutter test` exits 0 with `All tests passed!`
- [ ] The new repository test fails on the pre-fix code and passes after —
      state in your report that you observed both
- [ ] `grep -n "utcDayKey" lib/features/daily_logs/data/daily_log_repository.dart`
      shows it used in both `forDate` and `upsert`
- [ ] `git diff --stat -- lib/core/database/` is empty
- [ ] `flutter test test/integration_full_v1_flow_test.dart` passes
- [ ] No files outside the in-scope list are modified (`git status`)
- [ ] `plans/README.md` status row updated

## STOP conditions

Stop and report back (do not improvise) if:

- The step-1 test **passes** before the fix — the code no longer matches this
  plan's premise.
- Any "Current state" excerpt does not match the live code.
- `test/integration_full_v1_flow_test.dart` fails after step 4. That test
  covers the whole v1 flow including backup/restore; a failure there means the
  change reaches further than intended. Report its output; do not patch the
  test to make it pass.
- You find yourself needing to change `lib/core/database/tables.dart` or
  regenerate `app_database.g.dart`. You do not need to, and a schema migration
  is a much larger decision than this plan authorises.
- You discover existing production databases already contain multiple rows per
  day. This plan does not migrate existing bad rows — report it and stop so a
  data-repair step can be planned separately.

## Maintenance notes

- **Existing bad data is not repaired by this plan.** Any device that already
  saved two logs in one day keeps both rows, and the unique key will now reject
  writes only for the exact stored day key. If this app has shipped to any real
  device, a one-off cleanup migration (merge or drop duplicates per
  `(flockId, day)`) must precede release. It is deferred here because it needs
  a decision — sum the duplicates or keep the latest? — that belongs to the
  product owner.
- Any future writer of `DailyFlockLogs` must go through `utcDayKey`. The rule
  lives in the repository, so new callers get it for free — keep it that way
  rather than normalising at call sites.
- If a "log at a specific time" feature is ever added (e.g. multiple readings
  per day), that is a schema change, not a relaxation of this key.
- A reviewer should check that `logDate` is written **only** via `utcDayKey`
  and that the range query bounds (`.toUtc()`) and the stored key now use the
  same zone.
