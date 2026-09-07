# Plan 014: Give the farmer a way to actually back up and restore

> phased-delivery: stage=phase-plan planning_baseline=dd04165d1432f96f95022eb41475a5daed64fb87 roadmap=unknown status=complete

> **Executor instructions**: Follow this plan step by step. Run every
> verification command and confirm the expected result before moving to the
> next step. If anything in the "STOP conditions" section occurs, stop and
> report — do not improvise. When done, update the status row for this plan
> in `plans/README.md`.
>
> **Drift check (run first)**: `git diff --stat <baseline SHA from plans/README.md>..HEAD -- lib/core/backup lib/features/settings lib/app/app.dart`
> If any file changed since the baseline, compare the "Current state" excerpts
> against the live code before proceeding; on a mismatch, treat it as a STOP
> condition.

## Status

- **Priority**: P2
- **Effort**: M
- **Risk**: HIGH — restore replaces all farm data
- **Depends on**: `plans/010-design-system.md`
- **Category**: gap
- **Planned at**: commit `bceae8d`, 2026-08-26

## Why this matters

This app holds a farmer's entire business record in one encrypted database on
one phone, with no cloud copy by design. If the phone is lost, the record is
gone. Backup is not a nice-to-have here; it is the only recovery path that
exists.

`BackupService` is fully implemented and well tested: versioned JSON document,
AES-GCM with a PBKDF2-derived key from a separate backup password, validation
before replacement, PIN confirmation on restore, and the one-active-flock
invariant checked on import. `BackupCrypto`, `BackupEnvelope`, export, inspect
and restore all work — `test/core/backup/` covers them and
`test/integration_full_v1_flow_test.dart:142` exercises the round trip.

**No code in `lib/` ever constructs a `BackupService`.** The only trace of the
feature in the UI is an inert list tile:

```dart
// lib/features/settings/presentation/settings_screen.dart:81-84
          const ListTile(
            title: Text('پشتیبان‌گیری رمزگذاری‌شده'),
            subtitle: Text('اطلاعات مزرعه فقط روی دستگاه شما نگهداری می‌شود'),
          ),
```

It has no `onTap`. A farmer reading it would reasonably believe backups are
happening.

`file_picker` is already a declared dependency (`pubspec.yaml:22`) with zero
usages, which is what it was added for.

## Current state

**The service, and what it needs supplied** —
`lib/core/backup/backup_service.dart:30-47`:

```dart
typedef BackupDataReader = Future<Map<String, Object?>> Function();
typedef BackupDataReplacer = Future<void> Function(Map<String, dynamic> data);
typedef PinVerifier = Future<bool> Function(String pin);

final class BackupService {
  BackupService({
    required this.crypto,
    required this.exportData,
    required this.replaceData,
    required this.verifyPin,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;
```

So wiring it needs three functions: read all data as a map, replace all data
from a map, and verify a PIN. **`AuthController.unlockWithPin`
(`lib/features/authentication/application/auth_controller.dart:24-36`) is
exactly the `PinVerifier`.** The two data functions do not exist anywhere in
`lib/` — see step 2.

**The public API**:

```dart
  Future<Uint8List> exportBackup({required String password});
  Future<BackupSummary> inspectBackup(Uint8List bytes, String password);
  Future<void> restoreBackup(Uint8List bytes, {required String password, required String currentPin});
```

`BackupSummary` (`backup_service.dart:7-19`) carries `flockCount`,
`activeFlockCount`, `exportedAt`, `formatVersion` — everything the confirmation
screen needs to show.

**Restore already guards correctly** (`backup_service.dart:86-109`): PIN
verified first, document decoded and validated, more-than-one-active-flock
rejected, and `replaceData` called only after all of that. Failures throw
`BackupRestoreException` with an English message.

**Password rule** — `backup_crypto.dart:64-68`:

```dart
  void _validatePassword(String password) {
    if (password.length < 8) {
      throw ArgumentError('Backup password must contain at least 8 characters');
    }
  }
```

Eight characters minimum, English message.

**How the test wires it** — read
`test/integration_full_v1_flow_test.dart` around line 142 before writing step 2;
it constructs a working `BackupService` with real export/replace functions and
is the closest thing to a reference implementation that exists.

**Repo conventions to match**: `_AppSession.open()` in `lib/app/app.dart`
constructs everything by hand and passes it down as constructor parameters —
no Riverpod. Persian user-facing messages from `AppStrings` (plan 009).

## Commands you will need

| Purpose      | Command                                                | Expected on success |
|--------------|--------------------------------------------------------|---------------------|
| Analyze      | `flutter analyze`                                      | `No issues found!`  |
| Tests        | `flutter test`                                         | `All tests passed!` |
| Focused      | `flutter test test/core/backup test/features/backup`   | all pass            |
| Acceptance   | `flutter test test/integration_full_v1_flow_test.dart` | passes              |

**Toolchain note**: if `flutter` fails with
`shared.sh: line 5: $'\r': command not found`, use the Windows toolchain:
`cmd.exe /c "cd /d C:\Users\Mobina\Desktop\Projects\Flutter\Poultryfarm && flutter test"`.

## Scope

**In scope**:
- `lib/core/backup/database_backup_data.dart` (create — the export/replace functions)
- `lib/features/backup/application/backup_controller.dart` (create)
- `lib/features/backup/presentation/backup_screen.dart` (create)
- `lib/features/settings/presentation/settings_screen.dart` (make the tile work)
- `lib/app/app.dart` (`_AppSession` wiring)
- `lib/app/app_strings.dart`
- `test/core/backup/database_backup_data_test.dart` (create)
- `test/features/backup/**` (create)

**Out of scope** (do NOT touch, even though they look related):
- `lib/core/backup/backup_service.dart`, `backup_crypto.dart`,
  `backup_format.dart`. All three are implemented, tested and correct. This
  plan **wires** them; it does not modify them. If you believe one needs
  changing, that is a STOP condition.
- The backup *format* version. It is 1 and stays 1.
- Automatic or scheduled backups, and backup reminders (spec §2 lists reminders
  as should-have v1.x). This plan is manual export and manual restore only.
- Cloud storage of any kind. The product is explicitly offline-only (spec §1).

## Git workflow

- Branch: `advisor/014-backup-restore-ui`
- Commit per step; e.g. `feat(backup): export and restore encrypted farm backups`
- Do NOT push or open a PR.

## Steps

### Step 1: Read the reference implementation

Open `test/integration_full_v1_flow_test.dart` and read how it constructs
`BackupService` — particularly what its `exportData` and `replaceData`
functions do and which tables they cover. That test is the specification for
step 2; the production functions must cover **at least** the same tables.

Write down the table list you find. Every table in
`lib/core/database/app_database.dart:8-18` that holds farm data must be
covered:
`AppProfiles, Flocks, DailyFlockLogs, FlockCloseouts, FinancialEntries,
Payments, ScheduleItems, NotificationRecords, BackupRecords`.

**Verify**: you can state which of those nine the existing test covers, and
which it does not.

### Step 2: Export and replace, against the real database

Create `lib/core/backup/database_backup_data.dart` with two top-level functions:

```dart
/// Serialises every farm-data table into the backup document's `data` map.
/// Keys are table names; values are lists of row maps with primitive values.
Future<Map<String, Object?>> exportDatabaseData(AppDatabase database);

/// Replaces all farm data with [data], inside a single transaction.
/// On any failure the transaction rolls back and existing data is untouched.
Future<void> replaceDatabaseData(AppDatabase database, Map<String, dynamic> data);
```

Requirements, each of which matters:

- **`replaceDatabaseData` runs entirely inside `database.transaction(...)`.**
  The spec (§5, §9) requires that a failed restore leaves current data
  untouched. A partial replacement is the worst possible outcome for this app.
- Delete-then-insert **in foreign-key-safe order**: delete children before
  parents (`NotificationRecords`, `Payments`, `DailyFlockLogs`,
  `FlockCloseouts`, `FinancialEntries`, `ScheduleItems`, then `Flocks`, then
  `AppProfiles`, `BackupRecords`), and insert in the reverse order.
- `DateTime` values serialise as ISO-8601 UTC strings and parse back with
  `DateTime.parse(...).toUtc()`. Do **not** serialise them as integers — the
  format must stay portable to a future iPhone client (spec §5).
- **Never include secrets.** The database encryption key, the PIN hash and the
  backup password live in secure storage, not in any table — verify by reading
  `tables.dart` that no column holds one, and state that you checked. If you
  find one, STOP.
- Unknown keys in `data` are ignored rather than throwing, so a backup from a
  future version with an extra table can still restore the tables this version
  knows.

**Verify**: `flutter test test/core/backup/database_backup_data_test.dart`
(write it) → covers: a full round trip through a real in-memory database
preserves every row; a `replaceDatabaseData` that throws part-way leaves the
original data intact (inject a bad row to force it); dates survive the round
trip as UTC.

The rollback test is the important one. Write it first.

### Step 3: The controller

Create `lib/features/backup/application/backup_controller.dart` — a plain Dart
class matching the repo's controller style:

```dart
final class BackupController {
  BackupController({required this.service});

  final BackupService service;

  Future<Uint8List> export({required String password});
  Future<BackupSummary> inspect(Uint8List bytes, {required String password});
  Future<void> restore(Uint8List bytes, {required String password, required String pin});
}
```

Thin pass-throughs. The value it adds is being a testable seam and keeping
`file_picker` out of the service layer.

**Verify**: `flutter analyze` → clean.

### Step 4: Wire it in `_AppSession`

In `lib/app/app.dart`'s `_AppSession.open()`, construct:

```dart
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
```

`pinService` already exists at `app.dart:165` and is currently passed only to
the onboarding controller. `AuthController` currently has no production
construction anywhere — this is its first one.

Expose `backupController` as an `_AppSession` field and pass it down through
`AppShell` → `DashboardScreen` → `SettingsScreen`, the same way plan 007
threaded `settingsController`.

**Verify**: `grep -n "BackupService(" lib/app/app.dart` → one match;
`flutter analyze` → clean.

### Step 5: The backup screen

Create `lib/features/backup/presentation/backup_screen.dart`, built from plan
010's components. Two clearly separated halves:

```
┌──────────────────────────────────────────┐
│ پشتیبان‌گیری                               │
├──────────────────────────────────────────┤
│ تهیه نسخه پشتیبان                         │  ← Section
│  رمز پشتیبان (حداقل ۸ نویسه)  [      ]   │
│  تکرار رمز پشتیبان            [      ]   │
│  ⓘ این رمز جدا از رمز ورود برنامه است.    │
│    اگر آن را فراموش کنید، نسخه پشتیبان    │
│    قابل بازیابی نیست.                     │
│  [ ذخیره نسخه پشتیبان ]                   │
├──────────────────────────────────────────┤
│ بازیابی از نسخه پشتیبان                    │  ← Section
│  ⚠ اطلاعات فعلی جایگزین می‌شود.            │
│  [ انتخاب فایل ]                          │
└──────────────────────────────────────────┘
```

**Export flow:**
1. Two password fields (entry + confirmation) — an export whose password was
   mistyped is unrecoverable, so confirm it.
2. The warning that this password is separate from the app PIN and cannot be
   recovered. This is the single most important sentence on the screen.
3. `export(password:)` → `Uint8List`, then hand it to
   `FilePicker.platform.saveFile(...)` with a default filename like
   `poultryfarm-backup-<jalali-date>.pfbackup`.
4. On success show a confirmation **and** the spec-required warning that a
   shared copy is outside the app's control (spec §5, step 6).

**Restore flow — three stages, never one tap:**
1. Pick a file (`FilePicker.platform.pickFiles`).
2. Ask for the backup password, call `inspect(...)`, and show a **summary
   screen**: `BackupSummary.exportedAt` in Jalali, `flockCount`,
   `activeFlockCount`, and an explicit statement that current data will be
   replaced. Spec §5 requires this summary and explicit confirmation.
3. Ask for the **current app PIN**, then call `restore(...)`. Only now is
   anything written.

Handle `BackupRestoreException` and `ArgumentError` by showing a Persian
message from `AppStrings` — never the exception's English text. Add constants
for: wrong backup password, corrupt or unreadable file, unsupported version,
more than one active flock, wrong PIN.

**A wrong password and a corrupt file must produce distinguishable messages**
where the service distinguishes them, and an identical one where it does not —
do not guess which failure occurred.

After a successful restore the in-memory app state is stale (repositories hold
the same database, but every screen's cached data is wrong). Show a Persian
message instructing the farmer to close and reopen the app, and disable further
interaction on the screen. **Do not attempt to hot-reload the app's state** —
that is a much larger change and getting it half-right is worse than an honest
restart prompt.

**Verify**: `flutter test test/features/backup` → written in step 7.

### Step 6: Make the settings tile work

Replace the inert `const ListTile` at `settings_screen.dart:81-84` with a
tappable row at `targetMin` height that pushes `BackupScreen`. Keep the
existing title; change the subtitle to something true, e.g.
`تهیه و بازیابی نسخه پشتیبان رمزگذاری‌شده`.

**Verify**: `grep -n "const ListTile" lib/features/settings/presentation/settings_screen.dart`
→ no match for the backup tile.

### Step 7: Widget tests for the guard rails

Create `test/features/backup/presentation/backup_screen_test.dart`. The cases
that matter are the ones protecting the farmer's data:

- export is blocked when the two password fields differ
- export is blocked when the password is shorter than 8 characters, with the
  Persian message (not `ArgumentError`'s English text)
- restore shows the summary before asking for the PIN
- restore does **not** call `restore(...)` if the summary is dismissed
- a wrong PIN shows a Persian message and writes nothing
- a `BackupRestoreException` renders a Persian message, never English

Use a fake `BackupController` for these — this is one of the few places where a
fake is right, because the point is asserting the screen's control flow, not
the crypto. The crypto already has real tests in `test/core/backup/`.

**Verify**: `flutter test test/features/backup` → all pass.

### Step 8: Full suite

```bash
flutter analyze
flutter test
flutter test test/integration_full_v1_flow_test.dart
```

**Verify**: `No issues found!`, `All tests passed!`.

## Test plan

- `test/core/backup/database_backup_data_test.dart` — round trip preserves all
  rows; **failed replace rolls back**; dates survive as UTC; unknown keys
  ignored.
- `test/features/backup/presentation/backup_screen_test.dart` — the six
  guard-rail cases in step 7.
- Structural patterns: `test/core/backup/backup_service_test.dart` for the
  data-layer tests; `test/features/settings/settings_screen_test.dart` for the
  widget test shape.
- The existing `test/integration_full_v1_flow_test.dart` must keep passing
  unedited.
- Verification: `flutter test` → all pass.

## Done criteria

ALL must hold:

- [x] `flutter analyze` exits 0 with `No issues found!`
- [x] `flutter test` exits 0 with `All tests passed!` (244 tests)
- [x] `grep -rn "BackupService(" lib/` shows a production construction in
      `app.dart`
- [x] A farmer can reach backup from settings — verify the navigation path in a
      widget test (`test/features/settings/settings_screen_test.dart`, added
      in the final-review fix wave)
- [x] The rollback test exists and passes: a failing `replaceDatabaseData`
      leaves the original rows intact
- [x] `grep -rn "Backup password must contain\|Unable to read backup\|Current PIN verification failed" lib/features/`
      returns no matches — no English exception text reaches the UI —
      **with one documented exception**: this grep literally matches two
      internal string-literal comparisons inside `backup_screen.dart`'s
      `_mapRestoreError` (classification only, never rendered — every branch
      returns an `AppStrings` constant). Verified non-rendering twice
      independently: Task 3's line-by-line review, and a dedicated widget
      test asserting none of the five English fragments ever appear in the
      rendered tree. See the SDD ledger for the full ruling.
- [x] `git diff --stat -- lib/core/backup/backup_service.dart lib/core/backup/backup_crypto.dart lib/core/backup/backup_format.dart`
      is empty — the tested service is unmodified
- [x] `flutter test test/integration_full_v1_flow_test.dart` passes unedited
- [x] `plans/README.md` status row updated

## STOP conditions

Stop and report back (do not improvise) if:

- Any "Current state" excerpt does not match the live code.
- You find a database column holding the encryption key, a PIN hash, or a
  backup password. Report the column (not the value) and stop — it must not be
  exported.
- The rollback test cannot be made to pass, i.e. a failed restore leaves
  partial data. **Do not ship the restore flow.** Report it; a restore that can
  corrupt data is worse than no restore at all.
- You conclude `BackupService`, `BackupCrypto` or `BackupEnvelope` needs
  modification.
- `file_picker` does not work on the target platform in tests. Widget tests
  should never call the real picker — inject the file bytes through the fake
  controller instead; if the screen's structure makes that impossible,
  restructure the screen, not the test.
- Restoring leaves the app in a state where farm data is visibly wrong and a
  restart does not fix it. Report immediately.

## Maintenance notes

- **`replaceDatabaseData` is the single most dangerous function in this
  codebase.** Any change to it needs the rollback test re-run and a manual
  device check. Say so in a comment at the top of the file.
- The restore flow ends with "close and reopen the app". That is an honest
  compromise, not a finished experience. Making the app rebuild its state after
  restore means re-running `_AppSession.open()` and rebuilding every controller
  — worth doing once the app has a proper state owner, deliberately deferred.
- Backup reminders (spec §2, should-have) are not implemented.
  `DashboardState.backupRecommended` (`dashboard_controller.dart:22`) already
  exists as a field, is always `false`, and is displayed nowhere — it is the
  natural hook when reminders are built.
- `BackupRecords` (`tables.dart:184-195`) is exported and restored by this plan
  but never *written* — nothing records that a backup happened. That is what
  would drive `backupRecommended`.
- A reviewer should scrutinise: the transaction wrapping, the delete/insert
  ordering, that no secret is in the export, and that the three-stage restore
  cannot be collapsed into one tap.
