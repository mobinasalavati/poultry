# Multi-Farm Management Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** One user manages several farms (owned/rented) in the same offline app, each with its own single active flock, with data, reports and reminders never mixed.

**Architecture:** A new `farms` feature owns the `Farm` entity, its repository and the *current-farm selection*. `Flocks` gain a `farmId`; daily logs, finance entries and schedules stay linked to flocks (farm derived through the flock). `_AppSession` builds the selection controller by hand (no new Riverpod providers) and `AppShell` keys Home/Reports by the selected farm, so a change of farm re-subscribes every stream. Schema v3 migrates all existing flocks into one default farm; backup document v2 adds farms and upgrades v1 documents on read.

**Tech Stack:** Flutter, Drift (+ `drift_dev` schema snapshots for migration tests), sqlite3mc, existing design system (`lib/app/design/`), `AppStrings`/`CoreMessages`.

**Spec:** `docs/superpowers/specs/2026-12-02-multi-farm-design.md` (stage 1). Stage 2 (`2026-12-02-sales-credit-settlement-reports-design.md`) is out of scope here.

## Global Constraints

- Money is integer rial; times stored UTC; Jalali only via `lib/core/date/jalali_date_service.dart`; money display unsigned via `formatMoney`/`MoneyValue`.
- Every Persian string under `lib/features/*/presentation/` and `lib/app/` widgets is a constant in `lib/app/app_strings.dart`; data-layer error messages live in `lib/core/messages.dart` (`CoreMessages`) and `AppStrings` re-exports them by reference. The grep rule in CLAUDE.md (`'[^']*[\x{0600}-\x{06FF}][^']*'` over `lib/features/*/presentation/`) must stay empty.
- Dependencies are wired by hand in `_AppSession.open()`; no new Riverpod providers.
- After any change to `lib/core/database/tables.dart` run `dart run build_runner build`; never hand-edit `*.g.dart`.
- Tests: real in-memory Drift (`newTestDatabase()` from `test/support/database.dart`) with plain `test()`. Never combine `testWidgets` with a real Drift `.watch()` stream (KNOWN_ISSUES.md); widget tests use hand-written fakes returning `Stream.value(...)`.
- Run only the tests named in each task; the full suite only when the user asks — with two sanctioned exceptions that the plan itself names: Task 1 (proves the transitional shims keep every existing test green) and Task 6 (the contract step). `test/integration_full_v1_flow_test.dart` is included for cross-feature changes (Task 6, Task 11).
- Keep the design-system rule: no new hex colours, spacing values or font sizes outside `lib/app/design/tokens.dart`; a component may gain a backward-compatible optional parameter.
- Conventional Commits, one focused commit per task. Preserve the untracked `AGENTS.md`.
- Existing single-farm users must see no extra step: one farm → no chevron, no chooser.
- **Compile state (expand → contract):** every task from 1 to 11 must leave `flutter analyze` green (it also analyses `test/`) so each commit is bisectable and any subagent can run it. To make that possible, Tasks 1, 4 and 5 are *additive*: they add the farm-scoped API next to the old one and keep the old call shapes working through the **transitional shims** listed below. Task 6 is the *contract* step: it switches every caller to the new API, makes the transitional parameters required and deletes the shims. Do not use `@Deprecated` on shims (analyzer infos also fail the gate); mark them with a `// TRANSITIONAL(multi-farm): removed in Task 6` comment instead so `grep -rn "TRANSITIONAL(multi-farm)" lib test` is the checklist.
- **Migrations:** Drift 2.35 runs `onUpgrade` from `beforeOpen` **without** a transaction and writes `user_version` only afterwards, so a half-finished upgrade would leave new tables behind and the next launch would fail with "table already exists". The whole `onUpgrade` body is therefore wrapped in `transaction(() async { ... })`, and migration code uses raw SQL (`customSelect`/`customStatement`) for reads and writes of existing tables, never typed queries against the *current* table definitions (those break the moment a later schema version changes a table).
- **Analyzer:** `test/generated_migrations/**` is added to `analyzer.exclude` in `analysis_options.yaml` (Task 1).

## Transitional shims (created in Tasks 1/4/5, deleted in Task 6)

| Shim | Added in | Behaviour while it exists |
|---|---|---|
| `FlockRepository.active()/watchActive()/history()` | Task 1 | Same as before but across all farms: the *oldest active farm's* active flock / all flocks. Interface members, kept so existing callers and fakes compile. |
| `FlockDraft.farmId` is `FarmId?` | Task 1 | `null` → `DriftFlockRepository.create` uses the oldest active farm (throws `StateError(CoreMessages.errorFarmNotFound)` if none). |
| `DashboardController.watchDashboard({FarmId? farmId, ...})` | Task 4 | `null` → old `watchActive()` behaviour. |
| `ReportController({..., FarmRepository? farmRepository, AllFarmsReportSource? allFarmsSource})` and `watchReport({ReportScope? scope, ...})` | Task 5 | `scope == null` → old behaviour (active flock, `farmName == null`). |

Task 6 turns each `?` into a required value, deletes the old methods and removes the `TRANSITIONAL` comments.

## Review Focus

Failure modes the spec implies that no single task's happy path covers; each has its test in the owning task.

1. Switching farm while a form for the previous farm is open, then saving → record lands in the original farm (Task 6).
2. The persisted selected farm is archived/deleted before next launch, or all farms are archived → falls back to the next active farm / shows management instead of crashing (Task 3, Task 7).
3. Upgrading a database with zero flocks, no profile row, or a profile with a blank name → exactly one default farm, selection valid (Task 1).
4. Restoring a v1 backup containing two active flocks, or a v2 backup with a dangling `farmId`, fails before any current data is touched (Task 9).
5. "All farms" report where one farm has no active flock or only closed flocks → totals still render, no per-cycle ratios shown (Task 5, Task 10).

---

### Task 1: Schema v3, migration and farm-scoped flock data layer

**Files:**
- Modify: `lib/core/database/tables.dart`, `lib/core/database/app_database.dart`, `lib/core/messages.dart`, `analysis_options.yaml`
- Modify: `lib/features/flocks/domain/flock_models.dart`, `lib/features/flocks/data/flock_repository.dart`
- Modify (minimal backup change so the build stays green): `lib/core/backup/database_backup_data.dart` — `exportDatabaseData` adds `'farms'`, `flocks[].farmId`, `appProfiles[].lastSelectedFarmId`; `replaceDatabaseData` deletes `farms` after `flocks`, inserts `farms` before `flocks`, and restores both new fields (the version field, v1 upgrade and validation stay in Task 9).
- Create: `lib/features/farms/domain/farm_models.dart` (only `FarmId` for now)
- Create: `drift_schemas/drift_schema_v2.json`, `drift_schemas/drift_schema_v3.json`, `test/generated_migrations/` (generated)
- Create: `test/core/database/migration_v2_to_v3_test.dart`
- Modify: `test/support/database.dart`.
- Modify (add `farmId` to every direct `FlocksCompanion.insert` and call `seedFarm` first; files that run in this task's gate): `test/core/backup/database_backup_data_test.dart`, `test/core/database/database_schema_test.dart`, `test/features/daily_logs/data/daily_log_repository_test.dart`, `test/features/finance/data/finance_repository_test.dart`, `test/features/flocks/application/flock_controller_test.dart`, `test/features/schedules/application/schedule_controller_test.dart`, `test/features/schedules/data/schedule_repository_test.dart`, `test/integration_full_v1_flow_test.dart`, `test/app/wiring/daily_log_day_test.dart`, `test/app/wiring/money_round_trip_test.dart` (the last two only call `seedActiveFlock`; verify whether they need a change after the helper keeps its old signature).
- Modify (add the five new `FlockRepository` members to each hand-written fake that `implements FlockRepository`, delegating to the fake's existing `active()/watchActive()/history()` and ignoring `farmId`; `TRANSITIONAL` comment): `test/app/app_shell_test.dart`, `test/app/design/scaling_test.dart`, `test/features/dashboard/dashboard_controller_test.dart`, `test/features/dashboard/dashboard_screen_test.dart`, `test/features/flocks/application/flock_controller_test.dart`, `test/features/flocks/flock_create_screen_test.dart`, `test/features/flocks/flock_history_screen_test.dart`, `test/features/flocks/presentation/flock_closeout_screen_test.dart`, `test/features/reports/application/report_controller_test.dart`, `test/features/reports/presentation/reports_screen_test.dart`.
- Test: `test/features/flocks/data/flock_repository_test.dart`

**Interfaces:**
- Produces: `final class FarmId { const FarmId(this.value); final String value; }` (value equality) in `farm_models.dart`.
- Produces tables: `Farms(id, name, kind, status, createdAt, updatedAt)` — `kind` ∈ `'owned'|'rented'|'unspecified'`, `status` ∈ `'active'|'archived'`; `Flocks.farmId` (non-null, references `Farms.id`); `AppProfiles.lastSelectedFarmId` (nullable text). The partial unique index is declared on `Flocks` with `@TableIndex.sql("CREATE UNIQUE INDEX one_active_flock_per_farm ON flocks (farm_id) WHERE status = 'active'")` so it appears in the generated schema, in `schema dump` snapshots and in `createAll()`.
- Produces: `Flock.farmId` (`FarmId`), `FlockDraft.farmId` (`FarmId?` — **transitional**, required from Task 6).
- Produces on `FlockRepository`: `Future<Flock?> activeFor(FarmId)`, `Stream<Flock?> watchActiveFor(FarmId)` (ends with `.distinct()` so unrelated table writes do not re-emit an identical flock), `Future<List<Flock>> historyFor(FarmId)`, `Future<Flock?> byId(FlockId)`, `Stream<Flock?> watchById(FlockId)` (also `.distinct()`). `active()`, `watchActive()`, `history()` **stay as transitional shims** (see table above).
- Produces: `CoreMessages.defaultFarmName = 'مرغداری ۱'`. `CoreMessages.errorFlockAlreadyActive` becomes `'این مرغداری یک گلهٔ فعال دارد'` (it is now per farm; grep tests for the old literal and switch them to the constant).
- `AppDatabase.createActiveFlock(FlocksCompanion)` keeps its signature and now throws `StateError(CoreMessages.errorFlockAlreadyActive)` only when *that companion's farm* already has an active flock.
- Test helpers: `Future<String> seedFarm(AppDatabase, {String id = 'farm-1', String name = 'مرغداری آزمون'})` (idempotent) and `seedActiveFlock(..., {String farmId = 'farm-1'})` which seeds the farm first; existing calls keep working unchanged.

- [ ] **Step 1: Snapshot the v2 schema before touching any table**

Run: `dart run drift_dev schema dump lib/core/database/app_database.dart drift_schemas/` then `dart run drift_dev schema generate drift_schemas/ test/generated_migrations/`
Expected: `drift_schemas/drift_schema_v2.json` and `test/generated_migrations/schema_v2.dart` exist. (If the installed `drift_dev` names the commands or import path differently, follow its `--help`; the contract is a v2 snapshot usable with `SchemaVerifier.schemaAt(2)`.)

- [ ] **Step 2: Write the failing migration tests** in `migration_v2_to_v3_test.dart` using `SchemaVerifier(GeneratedHelper())`, `schemaAt(2)`, inserting legacy rows with `schema.rawDatabase.execute(...)` (v2 DDL: dates are unix-second integers), then opening `AppDatabase(schema.newConnection())` so Drift runs `onUpgrade`. Every successful-upgrade test also calls `await verifier.migrateAndValidate(db, 3)` (or the equivalent `validateDatabaseSchema`) once on a fresh v2 snapshot so Drift compares the migrated schema — including the partial index — with the v3 snapshot; merely opening the database proves nothing about the schema shape.
  - `'legacy flocks and records move into one default farm named after the profile'`: profile `displayName = 'مزرعه شمال'`, one active + one completed flock, one daily log, one finance entry, one schedule item → exactly one farm named `'مزرعه شمال'` with kind `'unspecified'`, status `'active'`; every flock's `farmId` equals its id; `appProfiles.lastSelectedFarmId` equals its id; row counts of every table unchanged; the finance entry's `amountRial`, `entryDate`, `note` unchanged.
  - `'no profile row → default name and no selection write'`: farm named `CoreMessages.defaultFarmName`; no profile to update, no error.
  - `'blank display name → default name'`.
  - `'zero flocks → still exactly one farm'`.
  - `'second active flock in the same farm is rejected by the database itself'`: raw `into(flocks).insert` of two `status='active'` rows with the same `farmId` throws; a second active flock under a different farm succeeds; a completed flock never conflicts.
  - `'createActiveFlock rejects per farm only'`: farm A active + farm B active allowed; second for A throws `StateError` with `CoreMessages.errorFlockAlreadyActive`.
  - `'a failed upgrade rolls back completely'` (decision: a v2 database that already holds two active flocks cannot satisfy the new invariant; the app never produced such data, so the upgrade **fails loudly instead of silently completing one of the flocks**): legacy fixture with two `status='active'` flocks → opening throws `StateError`; afterwards the raw database still reports `PRAGMA user_version = 2`, has **no** `farms` table, no `farm_id` column on `flocks`, and every original row is intact. This is the test that proves the transaction wrapper (the check runs after `farms` was created and the flocks table rebuilt).
  - `'upgrade from v1 straight to v3'` using `schemaAt(1)` if the dumped history contains it; otherwise state in the test file why it is skipped (only v2 is snapshotted) and keep the existing v1→v2 test passing.

- [ ] **Step 3: Run to verify failure**

Run: `flutter test test/core/database/migration_v2_to_v3_test.dart`
Expected: FAIL (`farms` table / `farmId` undefined).

- [ ] **Step 4: Implement the schema and migration**

In `tables.dart` add `class Farms extends Table` with the columns above (UUID text PK, `createdAt`/`updatedAt`), `Flocks.farmId => text().references(Farms, #id)()`, `AppProfiles.lastSelectedFarmId => text().nullable()()`, the `@TableIndex.sql(...)` annotation on `Flocks` shown above; register `Farms` in `@DriftDatabase`; `schemaVersion => 3`; `onCreate` stays `createAll()` (it builds the index too). Then `dart run build_runner build` and look up the generated index getter name in `app_database.g.dart` (expected `oneActiveFlockPerFarm`).

`onUpgrade` becomes `(m, from, to) => transaction(() async { ... })`, keeping the existing `from < 2` block first (so v1→v3 works) and adding this block. **The order matters** — typed `select(appProfiles)` before the column exists would fail with "no such column", so everything that touches existing tables is raw SQL:

```dart
if (from < 3) {
  await m.addColumn(appProfiles, appProfiles.lastSelectedFarmId);
  await m.createTable(farms);
  final p = await customSelect(
    'SELECT display_name FROM app_profiles ORDER BY created_at LIMIT 1',
  ).getSingleOrNull();
  final raw = p?.read<String>('display_name').trim() ?? '';
  final name = raw.isEmpty ? CoreMessages.defaultFarmName : raw;
  final farmId = const Uuid().v4();
  final nowSec = DateTime.now().toUtc().millisecondsSinceEpoch ~/ 1000; // no build.yaml → unix seconds
  await customStatement(
    'INSERT INTO farms (id, name, kind, status, created_at, updated_at) VALUES (?, ?, ?, ?, ?, ?)',
    [farmId, name, 'unspecified', 'active', nowSec, nowSec],
  );
  await m.alterTable(TableMigration(
    flocks,
    newColumns: [flocks.farmId],
    columnTransformer: {flocks.farmId: Constant<String>(farmId)},
  ));
  await customStatement('UPDATE app_profiles SET last_selected_farm_id = ?', [farmId]); // no-op on an empty table
  final dup = await customSelect(
    "SELECT farm_id FROM flocks WHERE status = 'active' GROUP BY farm_id HAVING COUNT(*) > 1 LIMIT 1",
  ).getSingleOrNull();
  if (dup != null) throw StateError(CoreMessages.errorMigrationMultipleActiveFlocks);
  await m.create(oneActiveFlockPerFarm);
}
```

`alterTable` re-creates the indexes that exist on the table; read `drift-2.35.0/lib/src/runtime/api/migration.dart` (around the `alterTable` implementation) and, if it already creates `one_active_flock_per_farm` from the current definition, drop the explicit `m.create(...)`: `migrateAndValidate` in the tests proves which is right. Add `CoreMessages.errorMigrationMultipleActiveFlocks = 'پایگاه داده بیش از یک گلهٔ فعال دارد؛ برای ارتقا ابتدا یکی از آن‌ها را ببندید'` (not user-facing in normal use; it protects data). Do **not** adopt `drift_dev make-migrations`/`stepByStep` now (it needs a `build.yaml` `databases:` section the project does not have); stage 2 must keep the same rule: raw SQL for old tables, new tables via `m.createTable` guarded by `from < N`.
Change `createActiveFlock` to read `flock.farmId.value` and query active flocks of that farm only.

- [ ] **Step 5: Farm-scope the flock data layer** — `Flock` gains `farmId`, `FlockDraft` gains `FarmId? farmId` (transitional); `DriftFlockRepository.create` inserts `draft.farmId` or, when null, the oldest *active* farm's id (`StateError(errorFarmNotFound)` if there is none); implement the five new methods (`watchActiveFor` = former `watchActive` filtered by farm, plus `.distinct()`); keep `active()/watchActive()/history()` as shims returning the oldest active farm's flock / all flocks, each with a `// TRANSITIONAL(multi-farm): removed in Task 6` comment. Add `farmId` to `_toDomain`. Make the minimal backup change listed under Files.

- [ ] **Step 6: Regenerate and fix helpers/tests**

Run: `dart run build_runner build` then `dart run drift_dev schema dump lib/core/database/app_database.dart drift_schemas/` (writes v3) then `dart run drift_dev schema generate drift_schemas/ test/generated_migrations/`. Add `test/generated_migrations/**` to `analyzer.exclude` in `analysis_options.yaml`.
Update the test files listed under Files (`farmId:` on every direct `FlocksCompanion.insert`, `seedFarm` before direct flock inserts, five new members on the ten fakes). Extend `flock_repository_test.dart`: `activeFor` returns only that farm's active flock; two farms each with an active flock coexist; `historyFor` excludes other farms; `watchActiveFor(A)` — collect everything it emits while a log/flock write happens for farm B only and assert it never emits a flock that is not A's (with `.distinct()` it emits nothing new; do **not** rely on `take(1)` after the B write, because Drift invalidates by table and would re-emit the identical A flock without `.distinct()`); the `FlockDraft(farmId: null)` shim picks the oldest active farm.

- [ ] **Step 7: Run to verify pass**

Run: `flutter test test/core test/app test/features test/integration_full_v1_flow_test.dart` (all of `test/` — it is the only way to prove the shims keep every existing test green; this is the one task that runs the whole suite) and `flutter analyze` → "No issues found!".
Expected: PASS / clean. If a pre-existing test fails for a reason unrelated to farms, report it instead of changing it.

- [ ] **Step 8: Commit** — `git add lib/core lib/features/flocks lib/features/farms drift_schemas test analysis_options.yaml && git commit -m "feat(farms): add farm schema v3 with migration and farm-scoped flocks"` (explicit paths; never `-A`, the repo has an untracked `AGENTS.md` that must stay untouched).

---

### Task 2: Farm domain, repository and controller

**Files:**
- Modify: `lib/features/farms/domain/farm_models.dart`, `lib/core/messages.dart`, `lib/app/app_strings.dart`
- Create: `lib/features/farms/data/farm_repository.dart`, `lib/features/farms/application/farm_controller.dart`
- Test: `test/features/farms/data/farm_repository_test.dart`, `test/features/farms/application/farm_controller_test.dart`

**Interfaces:**
- Consumes: `FarmId`, `Flock`, tables from Task 1.
- Produces (`farm_models.dart`): `enum FarmKind { owned, rented, unspecified }`, `enum FarmStatus { active, archived }`, `final class Farm { Farm({required FarmId id, required String name, required FarmKind kind, required FarmStatus status}); }` (value equality), `final class FarmDraft { const FarmDraft({required String name, required FarmKind kind}); }`, and — in its own file `lib/features/farms/domain/farm_overview.dart` so `flock_models.dart` ↔ `farm_models.dart` stay free of an import cycle — `final class FarmOverview { const FarmOverview({required Farm farm, required Flock? activeFlock, required int? liveBirds, required int flockCount}); }` where `liveBirds = activeFlock.initialBirds − sum(mortality)` or null without an active flock, and `String normalizeFarmName(String)` (trim, collapse inner whitespace runs to one space).
- Produces (`FarmRepository`): `Future<Farm> create(FarmDraft)`, `Future<Farm?> byId(FarmId)`, `Future<List<Farm>> all()` (oldest first), `Stream<List<Farm>> watchAll()`, `Stream<List<FarmOverview>> watchOverviews()`, `Future<void> update(FarmId, {String? name, FarmKind? kind})`, `Future<void> archive(FarmId)`, `Future<void> reactivate(FarmId)`, `Future<void> delete(FarmId)`, `Future<String?> notificationLabelForFlock(FlockId)` (farm name iff ≥2 active farms, else null — used in Task 8). `DriftFarmRepository(AppDatabase, {Uuid? uuid})`.
- Produces: `FarmController(FarmRepository)` forwarding the same operations (widgets call it, not the repository).
- `CoreMessages`: `errorFarmNameRequired = 'نام مرغداری الزامی است'`, `errorFarmNameDuplicate = 'مرغداری فعال دیگری با این نام دارید'`, `errorFarmKindRequired = 'نوع مرغداری (ملکی یا اجاره‌ای) را انتخاب کنید'`, `errorFarmNotFound = 'مرغداری مورد نظر یافت نشد'`, `errorFarmArchiveActiveFlock = 'مرغداری دارای دورهٔ فعال را نمی‌توان بایگانی کرد'`, `errorFarmDeleteHasFlocks = 'مرغداری دارای سابقه را نمی‌توان حذف کرد؛ آن را بایگانی کنید'`; re-export each in `AppStrings` by reference.

- [ ] **Step 1: Write failing repository tests** (plain `test()`, `newTestDatabase()`):
  - `create` normalizes the name (`'  شمال   یک '` → `'شمال یک'`), rejects blank (`ArgumentError(errorFarmNameRequired)`), rejects `FarmKind.unspecified` (`errorFarmKindRequired`), rejects a duplicate normalized name among *active* farms (`errorFarmNameDuplicate`) but allows it when the other is archived.
  - `update` renames/changes kind keeping the id and every flock's `farmId`; rename collision rejected for active farms.
  - `archive` throws `StateError(errorFarmArchiveActiveFlock)` with an active flock; succeeds when its flocks are all completed; archived farm keeps flocks/logs readable.
  - `reactivate` rejects when an active farm already has the name.
  - `delete` succeeds only with zero flocks, else `StateError(errorFarmDeleteHasFlocks)`.
  - `watchOverviews` computes `liveBirds` (100 initial, mortality 3+2 → 95), `flockCount`, and re-emits after a daily-log write (`await repo.watchOverviews().skip(1).first` after the write).
  - `notificationLabelForFlock` returns null with one active farm, the farm name with two, and null again after archiving one.

- [ ] **Step 2: Run to verify failure** — `flutter test test/features/farms/data/farm_repository_test.dart` → FAIL (undefined).

- [ ] **Step 3: Implement** the models, `DriftFarmRepository`, messages, strings. `watchOverviews` may use `customSelect(..., readsFrom: {farms, flocks, dailyFlockLogs}).watch()`. Duplicate-name check is case-sensitive on the normalized string.

- [ ] **Step 4: Controller test + implementation** — `farm_controller_test.dart` asserts each method delegates (use the real repository over the in-memory DB; one create + archive round trip).

- [ ] **Step 5: Run to verify pass** — `flutter test test/features/farms` → PASS.

- [ ] **Step 6: Commit** — `feat(farms): add farm repository and controller`

---

### Task 3: Current-farm selection, persistence and onboarding

**Files:**
- Create: `lib/features/farms/data/farm_selection_store.dart`, `lib/features/farms/application/farm_selection_controller.dart`
- Modify: `lib/features/onboarding/application/onboarding_controller.dart`
- Test: `test/features/farms/application/farm_selection_controller_test.dart`, `test/features/onboarding/onboarding_controller_test.dart`

**Interfaces:**
- Consumes: `FarmRepository` (`all`, `watchAll`, `byId`), `AppProfiles.lastSelectedFarmId`.
- Produces: `abstract interface class FarmSelectionStore { Future<FarmId?> read(); Future<void> write(FarmId? id); }` and `DriftFarmSelectionStore(AppDatabase)` (no-op write when no profile row).
- Produces: `FarmSelectionController({required FarmRepository farms, required FarmSelectionStore store})` with `Future<void> start()` (idempotent; resolves the initial selection and subscribes to `farms.watchAll()`), `Farm? get current`, `Stream<Farm?> watchCurrent()` (broadcast; replays the current value to a new listener), `Future<void> select(FarmId id)` (throws `StateError(CoreMessages.errorFarmNotFound)` if missing or archived), `Future<void> dispose()`.
- Rules: stored id valid and active → that farm; otherwise the oldest active farm; none → `null`. When the farm list changes: current archived/deleted → **first re-read `store.read()`** (a backup restore replaces every table, including `lastSelectedFarmId`, and the stored id may be valid again) and use it if it is a valid active farm, otherwise fall back to the oldest active farm; current renamed → emit the updated `Farm`; current is `null` and a farm becomes active (created/reactivated) → select it. Every selection change is written to the store, but a fallback never overwrites a still-valid stored id.
- `OnboardingController.initialize` additionally inserts the first farm (name = trimmed `displayName`, kind `unspecified`, status `active`) and sets `lastSelectedFarmId`, in one transaction with the profile insert.

- [ ] **Step 1: Write failing tests** (real `DriftFarmRepository` + `DriftFarmSelectionStore` over the in-memory DB, plain `test()`):
  - `'starts on the stored farm'`, `'falls back to the oldest active farm when the stored one is archived or missing'`, `'is null when every farm is archived and recovers when one is reactivated'`, `'select persists and a new controller instance resumes it'`, `'select on an archived farm throws errorFarmNotFound'`, `'rename of the current farm re-emits the new name'`, `'archiving the current farm moves selection to the next active farm and persists it'`, `'after a restore replaces every farm the controller adopts the restored lastSelectedFarmId instead of overwriting it with the oldest farm'` (simulate: write a new stored id, delete the current farm and insert the restored farms in one transaction).
  - Onboarding: after `initialize(draft with displayName 'مزرعه شمال')` exactly one farm named `'مزرعه شمال'` exists, status active, and the profile's `lastSelectedFarmId` equals its id; if the farm insert fails nothing (profile included) is written.

- [ ] **Step 2: Run to verify failure** — `flutter test test/features/farms/application/farm_selection_controller_test.dart test/features/onboarding/onboarding_controller_test.dart` → FAIL.

- [ ] **Step 3: Implement** the store, controller and the onboarding change (wrap profile + farm inserts in `database.transaction`).

- [ ] **Step 4: Run to verify pass** — same command → PASS.

- [ ] **Step 5: Commit** — `feat(farms): add persisted current-farm selection and onboarding farm`

---

### Task 4: Farm-scoped dashboard controller

**Files:**
- Modify: `lib/features/dashboard/application/dashboard_controller.dart`
- Test: `test/features/dashboard/dashboard_controller_test.dart`

**Interfaces:**
- Consumes: `FlockRepository.watchActiveFor`.
- Produces: `Stream<DashboardState> watchDashboard({FarmId? farmId, DateTime Function()? now, Stream<DateTime>? dayChanges})` — `farmId` is **transitional**: `null` keeps the old `watchActive()` behaviour (`// TRANSITIONAL(multi-farm)`), Task 6 makes it `required`. `DashboardState` is unchanged. When set, the outer subscription is `flockRepository.watchActiveFor(farmId)`; the generation/disposed idiom stays as is.
- Streams from Drift are invalidated per **table**, so a log written for farm B re-queries A's streams and — `DashboardController` has no `.distinct()` — can emit a repeated, identical `DashboardState` for A. That is acceptable; tests must assert *content*, not emission counts.

- [ ] **Step 1: Update/extend tests** — keep the existing cases (they use `farmId: null`); add `'a farm only sees its own active flock, logs and schedules'` (farms A and B each with an active flock and different mortality; `watchDashboard(farmId: A)` first state shows A's flock and metrics) and `'writes to the other farm never appear'` (collect all emitted states; insert a log for B's flock, then a log for A's; assert **no** state contains B's mortality/feed and that the **last** state reflects A's new log).
- [ ] **Step 2: Run to verify failure** — `flutter test test/features/dashboard/dashboard_controller_test.dart` → FAIL.
- [ ] **Step 3: Implement** the parameter and the one-line subscription change; update the doc comment.
- [ ] **Step 4: Run to verify pass** — same command → PASS.
- [ ] **Step 5: Gate and commit** — `flutter analyze` → clean; `git add lib/features/dashboard test/features/dashboard && git commit -m "refactor(dashboard): scope the dashboard stream to a farm"`

---

### Task 5: Report scope (farm / closed cycle / all farms)

**Files:**
- Modify: `lib/features/reports/application/report_controller.dart`, `lib/features/reports/domain/report_models.dart`
- Create: `lib/features/reports/data/all_farms_report_source.dart` (interface + `DriftAllFarmsReportSource`). The all-farms reads live here, **not** on `FinanceRepository`/`DailyLogRepository`, so those interfaces and their ~15 hand-written fakes stay untouched. If the row→domain mappers of the two repositories are private, make them package-visible top-level functions (a pure move, no behaviour change) and reuse them.
- Test: `test/features/reports/application/report_controller_test.dart`, `test/features/reports/data/all_farms_report_source_test.dart`

**Interfaces:**
- Produces (`report_models.dart`): `sealed class ReportScope`, `final class FarmReportScope(FarmId farmId, {FlockId? flockId})` (null `flockId` = the farm's active flock), `final class AllFarmsReportScope()`.
- Produces: `ReportController({required FlockRepository flockRepository, required DailyLogRepository dailyLogRepository, required FinanceRepository financeRepository, FarmRepository? farmRepository, AllFarmsReportSource? allFarmsSource})` and `Stream<ReportState> watchReport({ReportScope? scope, ReportPeriod period, DateTime? now, DateTime? customStart, DateTime? customEnd})` — `farmRepository`, `allFarmsSource` and `scope` are **transitional**: `scope == null` keeps today's behaviour (active flock via `watchActive()`, `farmName == null`), `AllFarmsReportScope` without a source throws `StateError`; Task 6 makes all three required (`// TRANSITIONAL(multi-farm)`).
- Produces (`all_farms_report_source.dart`): `abstract interface class AllFarmsReportSource { Stream<List<FinancialEntry>> watchEntries(); Stream<List<DailyLog>> watchLogs(); }` (all farms, all flocks, archived farms included, entries newest first) and `DriftAllFarmsReportSource(AppDatabase)` built on `select(...).watch()` of the two tables.
- `ReportState` gains `final String? farmName` and `final bool isAllFarms` (default false); both participate in `==`/`hashCode`. In all-farms mode: `flock == null`, `metrics == null`, `isAllFarms == true`, `farmName == null`, totals/`financeSummary`/`financeEntries`/`dailyLogs` are sums over every flock of every farm (archived farms included) scoped to the range.
- A `FarmReportScope` whose `flockId` belongs to a different farm throws `ArgumentError` on subscription.
- A closed cycle's own range is `flock.arrivalDate .. flock.closedAt`; the controller does **not** change the period itself (the UI does, Task 10), but exposes nothing that assumes "now"-relative ranges for a closed flock.

- [ ] **Step 1: Write failing tests** (plain `test()`, real repositories):
  - source: `watchEntries` returns entries across two farms' flocks newest first (including an archived farm's); `watchLogs` returns logs across flocks.
  - controller: `'farm scope with no flockId reports that farm's active flock only'`; `'farm scope with a closed flockId reports that cycle'` (closed flock logs/entries only, `flock.status == completed`); `'foreign flockId throws ArgumentError'`; `'all-farms totals equal the sum across farms (feed, mortality, income, expense) with flock and metrics null'`; `'all-farms includes a farm that has only closed flocks and a farm with no flocks without error'`; `'farm without an active flock emits the empty state'`; `farmName` is set for farm scope.
- [ ] **Step 2: Run to verify failure** — `flutter test test/features/reports/application/report_controller_test.dart` → FAIL.
- [ ] **Step 3: Implement.** Farm scope reuses the existing generation-guarded pattern with the outer stream `flockRepository.watchActiveFor(farmId)` (or `watchById(flockId)`); all-farms scope subscribes to `allFarmsSource.watchEntries()` and `allFarmsSource.watchLogs()` with the same emit-after-all-ready rule and computes the summary from the in-range entries (income sum, expense sum as `MoneyRial`). Keep the `.distinct()` the controller already applies to its output.
- [ ] **Step 4: Run to verify pass** — the two test files plus `flutter analyze` → PASS / clean.
- [ ] **Step 5: Commit** — `git add lib/features/reports test/features/reports && git commit -m "feat(reports): add farm, cycle and all-farms report scopes"`

---

### Task 6: Screens and app wiring on the selection (the "contract" step: removes every transitional shim)

**Files:**
- Modify: `lib/app/app.dart`, `lib/app/app_shell.dart`, `lib/app/record_entry.dart`
- Modify: `lib/features/dashboard/presentation/dashboard_screen.dart`, `lib/features/reports/presentation/reports_screen.dart`, `lib/features/flocks/presentation/flock_create_screen.dart`, `lib/features/flocks/presentation/flock_history_screen.dart`
- Modify: `lib/features/dashboard/application/dashboard_controller.dart`, `lib/features/reports/application/report_controller.dart`, `lib/features/flocks/data/flock_repository.dart`, `lib/features/flocks/domain/flock_models.dart` (contract step)
- Test: `test/app/app_shell_test.dart`, `test/app/record_entry_test.dart`, `test/app/app_startup_test.dart`, `test/app/app_startup_seam_test.dart`, `test/features/dashboard/dashboard_screen_test.dart`, `test/features/reports/presentation/reports_screen_test.dart`, `test/features/flocks/flock_create_screen_test.dart`, `test/features/flocks/flock_history_screen_test.dart`, plus the other fakes/tests that still use the removed shims (`scaling_test.dart`, `dashboard_controller_test.dart`, `flock_controller_test.dart`, `flock_closeout_screen_test.dart`, `report_controller_test.dart`)

**Interfaces:**
- Consumes: `FarmSelectionController`, `FarmRepository`, `ReportScope`.
- Produces: `AppShell` takes `required FarmSelectionController selection` (replacing `farmName`); it listens to `selection.watchCurrent()` and builds Home and Reports with `key: ValueKey(farm.id.value)` so a farm change recreates their state and subscriptions.
- `DashboardScreen({..., required FarmId farmId, required String farmName})` calls `controller.watchDashboard(farmId: farmId, ...)`. `ReportsScreen({..., required FarmId farmId, required String farmName})` subscribes with `FarmReportScope(farmId)` (the filter UI is Task 10).
- `FlockCreateScreen({required controller, required FarmId farmId})` builds `FlockDraft(farmId: farmId, ...)`. `FlockHistoryScreen({required repository, required FarmId farmId, ...})` uses `historyFor`.
- `openRecordEntry(context, {required RecordEntryKind kind, required FarmId farmId, required DashboardController controller, ...})` resolves `flockRepository.activeFor(farmId)` and passes `farmId` to `FlockCreateScreen`.
- `_AppSession` builds `DriftFarmRepository`, `FarmController`, `DriftFarmSelectionStore`, `FarmSelectionController` and passes `ReportController(farmRepository: ...)`; `open()` awaits `selection.start()` when a profile exists; `_refreshAfterOnboarding` awaits `selection.start()` again so the farm created during onboarding becomes current. `_AppSession.farmName`, `ProfileOverrides.farmName` and `_farmNameOverride` are removed (the farm name now comes from the selection).
- Pushed form routes (`DailyLogScreen`, `FinanceScreen`) already receive an explicit `flockId`; they keep it for their lifetime.
- **Contract step (every item is checked by `grep -rn "TRANSITIONAL(multi-farm)" lib test` returning nothing):** delete `FlockRepository.active()/watchActive()/history()` and their implementations and fake overrides in the ten fakes listed in Task 1; `FlockDraft.farmId` becomes `required FarmId`; `DashboardController.watchDashboard({required FarmId farmId, ...})`; `ReportController` takes required `farmRepository`/`allFarmsSource`, `watchReport({required ReportScope scope, ...})`; `_AppSession` constructs `DriftAllFarmsReportSource(database)`. Update every test that relied on `farmId: null`/`scope: null`.

- [ ] **Step 1: Write/adjust failing tests**
  - `app_shell_test`: with a fake selection exposing farms A then B, the shell shows the dashboard of A; after `select(B)` the dashboard fake receives `watchDashboard(farmId: B)`; the Reports tab likewise. (Fakes return `Stream.value`; no real Drift stream.)
  - `record_entry_test`: `openRecordEntry` for farm B opens the daily log for B's active flock, not A's; with no active flock in B it opens `FlockCreateScreen` whose saved flock has `farmId == B`.
  - **Review-focus 1** `'a form opened for farm A saves into farm A after the selection moves to B'`: open `DailyLogScreen` for A's flock (fake controller recording `flockId`), change selection, submit → recorded flockId is A's.
  - startup tests: onboarding completion makes the first farm current (via a controller over a fake repository).
  - Update the other listed tests for the new constructor parameters.
- [ ] **Step 2: Run to verify failure** — `flutter test test/app test/features/dashboard test/features/reports test/features/flocks` → FAIL (new parameters undefined).
- [ ] **Step 3: Implement the wiring** and the contract step above. Sweep: `grep -rn "\.active()\|watchActive()\|\.history()" lib test`.
- [ ] **Step 4: Verify green** — `flutter analyze` → "No issues found!"; `grep -rn "TRANSITIONAL(multi-farm)" lib test` → no output; then the Step 2 command plus `flutter test test/core test/integration_full_v1_flow_test.dart` → PASS.
- [ ] **Step 5: Commit** — `git add lib test && git commit -m "feat(farms): wire the selected farm through home, reports and recording"` (check `git status` first: `AGENTS.md` must remain untracked).

---

### Task 7: Farm selector, management screen, settings entry and form context labels

**Files:**
- Create: `lib/features/farms/presentation/farm_selector.dart` (button + bottom sheet), `lib/features/farms/presentation/farm_management_screen.dart`
- Modify: `lib/app/design/entry_header.dart`, `lib/app/app_strings.dart`, `lib/app/app_shell.dart`, `lib/features/dashboard/presentation/dashboard_screen.dart`, `lib/features/settings/presentation/settings_screen.dart`, `lib/features/daily_logs/presentation/daily_log_screen.dart`, `lib/features/finance/presentation/finance_screen.dart`, `lib/features/finance/presentation/finance_import_screen.dart`, `lib/features/flocks/presentation/flock_create_screen.dart`, `lib/app/record_entry.dart`
- Test: `test/features/farms/presentation/farm_selector_test.dart`, `test/features/farms/presentation/farm_management_screen_test.dart`, `test/app/design/entry_header_test.dart` (create or extend), `test/features/settings/settings_screen_test.dart`, `test/features/dashboard/dashboard_screen_test.dart`, `test/app/app_shell_test.dart`, and the existing form screen tests (daily log, finance, finance import, flock create)

**Interfaces:**
- Consumes: `FarmController`, `FarmSelectionController`, `FarmOverview`.
- Produces: `FarmSelectorButton({required Farm current, required Stream<List<FarmOverview>> overviews, required ValueChanged<FarmId> onSelect, required VoidCallback onNewFarm, required VoidCallback onManage})` — renders only the farm name (no chevron, not tappable) when `overviews` has ≤1 active farm; otherwise name + chevron opening a bottom sheet with one row per active farm (name, kind label, `activeFlock` name + day of cycle + live birds, or «دورهٔ فعال ندارد») and footer actions «مرغداری جدید» / «مدیریت مرغداری‌ها». It sits in the `DashboardScreen` app-bar title.
- Produces: `FarmManagementScreen({required FarmController controller, required FarmSelectionController selection, bool emptyState = false})` listing all farms with add (name + owned/rented choice), rename/kind edit, archive, reactivate and delete (delete offered only when `flockCount == 0`); errors from `CoreMessages` are shown inline. `emptyState: true` adds the explanatory line for "all farms archived".
- Produces: `EntryHeader({..., String? contextLabel})` (optional; when set, shown under the subtitle in the existing label style, **in `AppColors.paperRaised`** like the subtitle — the header background is the dark pine surface; see `entry_header.dart` ~lines 51–55). Only `DailyLogScreen` and `FinanceScreen` use `EntryHeader`. `FlockCreateScreen` and `FinanceImportScreen` have a plain `AppBar` only, so for those two the label is a single `Text(contextLabel, style: AppTypography.label)` line at the top of the body (muted ink token already used for secondary text on that screen; no new colour/size). `FinanceScreen` receives its own `contextLabel` and passes it to the `FinanceImportScreen` it pushes (`finance_screen.dart` ~line 438). Callers build the label as `'<farm name> · <flock name>'` (flock name omitted for flock creation) via an `AppStrings`-based separator.
- `AppShell`: when `selection.current == null` the body is `FarmManagementScreen(emptyState: true)`. `DashboardScreen` pushes `SettingsScreen` (~line 545), so `AppShell` passes `FarmController` and `FarmSelectionController` to `DashboardScreen`, which passes them on; `SettingsScreen` gains a row «مرغداری‌ها» → `FarmManagementScreen(controller, selection)`. Widget tests construct a **real** `FarmSelectionController` over a fake `FarmRepository` and fake `FarmSelectionStore` (both are interfaces; fakes return `Stream.value`) — no separate selection interface is introduced.
- `AppStrings` (Persian values per spec): selector title «انتخاب مرغداری», «مرغداری جدید», «مدیریت مرغداری‌ها», «مرغداری‌ها», kind labels «ملکی» / «اجاره‌ای» / «تعیین‌نشده», status «فعال» / «بایگانی‌شده», actions «بایگانی» / «فعال‌سازی مجدد» / «حذف», «دورهٔ فعال ندارد», the all-archived message.

- [ ] **Step 1: Write failing widget tests** (fakes with `Stream.value`; no real Drift streams):
  - selector: one active farm → name only, tap does nothing; two active farms → tap opens the sheet listing both with the flock summary; choosing a row calls `onSelect(id)`; archived farms are not listed.
  - management: add with name+kind calls the controller; duplicate-name error from the fake throws and is shown; archive button for a farm shows the `errorFarmArchiveActiveFlock` text when the fake throws; delete visible only when `flockCount == 0`.
  - `EntryHeader` renders `contextLabel` when set and renders exactly as before when null.
  - form screens show the context label text; `FinanceImportScreen` shows the label it received from `FinanceScreen`; `FlockCreateScreen` shows only the farm name.
  - `settings_screen_test`: the «مرغداری‌ها» row exists and opens the management screen.
  - `app_shell_test`: `selection.current == null` renders the management screen with the empty-state line (**Review-focus 2**).
- [ ] **Step 2: Run to verify failure** — `flutter test test/features/farms/presentation test/app/design test/app/app_shell_test.dart` → FAIL.
- [ ] **Step 3: Implement** with existing components (`Section`, `PrimaryAction`, `EmptyState`, tokens); the CLAUDE.md Persian-literal grep must stay empty.
- [ ] **Step 4: Run to verify pass** — the Step 2 command plus `test/features/settings test/features/dashboard/dashboard_screen_test.dart` and the form screen test files → PASS; `flutter analyze` clean.
- [ ] **Step 5: Commit** — `git add lib test && git commit -m "feat(farms): add farm selector, management screen and form context labels"`

---

### Task 8: Notification text carries the farm name when there are several farms

**Files:**
- Modify: `lib/core/notifications/notification_scheduler.dart`, `lib/features/schedules/application/schedule_controller.dart`, `lib/app/app.dart`, `lib/core/messages.dart`
- Test: `test/core/notifications/notification_scheduler_test.dart` (create if absent), `test/features/schedules/application/schedule_controller_test.dart`

**Interfaces:**
- Consumes: `FarmRepository.notificationLabelForFlock`.
- Produces: `NotificationScheduler.scheduleReminder(ScheduleItem item, {String? farmName})` — title is `item.title` when `farmName` is null, otherwise `CoreMessages.notificationFarmPrefix(farmName) + item.title` where `notificationFarmPrefix(String farm) => '$farm: '`.
- Produces: `ScheduleController({required repository, required scheduler, Future<String?> Function(FlockId)? farmLabelFor})`; `add` passes the label to the scheduler. `_AppSession` supplies `farmRepository.notificationLabelForFlock`. `ScheduleDraft.flockId` is **nullable** (`schedule_models.dart` ~line 28): when it is null the label is `null` (no farm known, plain title) and `farmLabelFor` is not called.
- Ids are unchanged (`stableNotificationId(item.id)`), so no reminder is cancelled or duplicated by this change.
- Known limitation (recorded in the spec by Task 11): reminders already scheduled before a second farm exists keep their plain title; only reminders scheduled afterwards get the prefix. No automatic rescheduling is added.

- [ ] **Step 1: Write failing tests** with a recording `NotificationService` fake: with a label, the scheduled title is `'شمال: واکسن'`; with `null`, exactly the item title (single-farm behaviour unchanged); a throwing `farmLabelFor` does not prevent the item from being saved or scheduled with the plain title; a draft with `flockId == null` is scheduled with the plain title and never calls `farmLabelFor`.
- [ ] **Step 2: Run to verify failure** — `flutter test test/core/notifications test/features/schedules/application` → FAIL.
- [ ] **Step 3: Implement.** Do not wire `rescheduleAll` anywhere new: it is not attached to any call site today and this plan keeps it that way.
- [ ] **Step 4: Run to verify pass** — same command plus `flutter analyze` → PASS / clean.
- [ ] **Step 5: Commit** — `git add lib test && git commit -m "feat(schedules): prefix reminders with the farm name when several farms exist"`

---

### Task 9: Backup document v2 and v1 upgrade

**Files:**
- Create: `lib/core/backup/backup_migration.dart`
- Modify: `lib/core/backup/backup_service.dart`, `lib/core/backup/database_backup_data.dart` (the export/restore of `farms`, `farmId` and `lastSelectedFarmId` already landed in Task 1; here only verify and harden)
- Test: `test/core/backup/backup_migration_test.dart`, `test/core/backup/backup_service_test.dart`, `test/core/backup/database_backup_data_test.dart`

**Interfaces:**
- Produces (`backup_migration.dart`, pure Dart):
  - `const currentBackupDocumentVersion = 2;`
  - **Upgrade is a chain**, so stage 2 only adds one step: `typedef _Step = Map<String, dynamic> Function(Map<String, dynamic>)`, `final _steps = <int, _Step>{1: _v1ToV2}` and `upgradeBackupData(data, {required int formatVersion, String Function()? newId})` loops `while (v < currentBackupDocumentVersion) { data = _steps[v]!(data); v++; }`.
  - `_v1ToV2` returns a copy with `farms: [default farm]` (name = first `appProfiles[].displayName` trimmed, else `CoreMessages.defaultFarmName`; kind `unspecified`; status `active`; ISO-UTC timestamps), every flock given that `farmId`, and `appProfiles[0].lastSelectedFarmId` set to it. For a document already at version 2 the data is returned unchanged except that a `lastSelectedFarmId` not present in `farms` becomes `null`.
  - `void validateBackupShape(Map<String, dynamic> data, {required int formatVersion})` runs **before** upgrade and throws `BackupRestoreException` (never a raw `TypeError`/cast error) when `flocks`/`appProfiles` is not a list, or — for version 2 — `farms` is missing or not a list.
  - `void validateBackupData(Map<String, dynamic> data)` runs after upgrade and throws `BackupRestoreException` for: a flock whose `farmId` is missing or not in `farms`; more than one `active` flock in the same farm (message unchanged: `'Backup contains more than one active flock'`).
- `BackupService.exportBackup` writes `formatVersion: 2`; `_decode` accepts document versions `{1, 2}`; `inspectBackup` and `restoreBackup` call shape-validate → upgrade → validate (replacing the inline active-count checks) before `replaceData`. `BackupSummary` is **not** extended (a `farmCount` nobody displays is YAGNI). The **encryption envelope** version (`backup_crypto.dart`, `backup_format.dart`) is a different field and stays `1`.

- [ ] **Step 1: Write failing tests**
  - `backup_migration_test`: v1 → v2 adds exactly one farm named from the profile / default name and links all flocks; v2 passthrough; dangling `lastSelectedFarmId` nulled; each validate rejection above (including **Review-focus 4**: v1 with two active flocks rejected with the existing message; v2 with a dangling `farmId` rejected); two active flocks in *different* farms accepted.
  - `database_backup_data_test`: export→replace round trip over an in-memory DB with two farms and an active flock in each preserves farms, `farmId`s and `lastSelectedFarmId`; `'restore failure leaves current data untouched'`: restoring a document with a duplicate primary key throws and every table's row count and the current farms are unchanged.
  - `backup_service_test`: a real v1-format document (build with the old shape, version 1) restores into a v2 database with one default farm; a v2 document missing `farms`, and one whose `flocks` is not a list, are rejected with `BackupRestoreException` before `replaceData` is called (use a recording `replaceData`); a restored backup whose `lastSelectedFarmId` is valid keeps it (feeds the Task 3 selection rule).
- [ ] **Step 2: Run to verify failure** — `flutter test test/core/backup` → FAIL.
- [ ] **Step 3: Implement.** Keep `replaceDatabaseData` in one transaction as it is.
- [ ] **Step 4: Run to verify pass** — same command plus `flutter analyze` → PASS / clean.
- [ ] **Step 5: Commit** — `git add lib/core/backup test/core/backup && git commit -m "feat(backup): add document v2 with farms and upgrade v1 backups"`

---

### Task 10: Report filter row, all-farms rendering and PDF header

**Files:**
- Modify: `lib/features/reports/presentation/reports_screen.dart`, `lib/features/reports/presentation/report_overview.dart`, `lib/features/reports/application/report_pdf_service.dart`, `lib/app/app_strings.dart`, `lib/app/app_shell.dart`
- Test: `test/features/reports/presentation/reports_screen_test.dart`, `test/features/reports/application/report_pdf_service_test.dart`

**Interfaces:**
- Consumes: `ReportScope`, `ReportState.isAllFarms/farmName`, `FarmRepository.watchAll`, `FlockRepository.historyFor`.
- Produces: `ReportsScreen({required controller, required currencyUnit, required FarmId farmId, required String farmName, required Stream<List<Farm>> farms, required Future<List<Flock>> Function(FarmId) cyclesFor})`. A filter row at the top has two chips: **farm** (the current farm first, then every other farm from `farms` — **archived farms are included and labelled «بایگانی‌شده»**, because their cycles stay reportable per the spec — and «همهٔ مرغداری‌ها») and **cycle** (the farm's active cycle by default, then its closed cycles by arrival date; disabled with the all-farms choice). Choosing re-subscribes with `FarmReportScope(farmId, flockId)` or `AllFarmsReportScope()`; the existing period selector keeps working in every scope. State resets when the shell's farm key changes.
- **Closed cycles and the period:** `ReportRange.forPeriod` is relative to "now", so a cycle closed months ago would show an empty month. Choosing a closed cycle therefore switches the period to `ReportPeriod.custom` with `customStart = flock.arrivalDate` and `customEnd = flock.closedAt` (UTC, via the existing custom-range path); choosing the active cycle or another farm restores the previously selected period. (Stage 2's «کل دوره» option generalises this.)
- All-farms mode: `ReportOverview` shows «همهٔ مرغداری‌ها» instead of a flock name; finance sections (summary, trend chart, category chart) and the mortality trend render from the summed state; the per-cycle sections (flock performance, FCR, cost per kg/bird) are replaced by one note «شاخص‌های هر دوره، مانند هزینهٔ هر کیلو، فقط برای یک دوره نمایش داده می‌شود». The PDF export button is enabled when `report.flock != null || report.isAllFarms`. **Every `report.flock!` in the reports presentation layer must be audited** (`reports_screen.dart` ~line 341 `_cycleCostInputs(report.flock!.id)`, `_exportPdf`): in all-farms mode no cycle-cost lookup happens and `cycleCostInputs` is not passed to the PDF service (it becomes an optional parameter).
- Header text is built by a pure function `List<String> reportPdfHeaderLines(ReportState report, {required DateTime generatedAt})` in `report_pdf_service.dart` (farm name or «همهٔ مرغداری‌ها», flock name when present, period name, date range, generation time rendered through `jalali_date_service`). `buildReportPdf` calls it. PDF bytes are compressed/subset-fonted, so Persian text cannot be asserted from the bytes — tests target this function.
- `buildReportPdf`: null-safe on `report.flock`; in all-farms mode the performance and cost sections are omitted and `cycleCostInputs` may be null.

- [ ] **Step 1: Write failing tests** (fake `ReportController`-shaped stream; `Stream.value`):
  - chip row lists the farms plus «همهٔ مرغداری‌ها»; choosing a closed cycle subscribes with that `flockId`; choosing all farms disables the cycle chip, hides «شاخص‌های عملکرد» and cost lines and shows the note (**Review-focus 5**: state with `isAllFarms` and farm count 3, no flock → no exception, totals shown).
  - archived farm: the chip lists it with «بایگانی‌شده»; choosing it subscribes with its `farmId`.
  - closed cycle: choosing it switches the period to custom with that flock's `arrivalDate..closedAt`, and going back to the active cycle restores the earlier period.
  - all-farms export: tapping the PDF export button with an all-farms state (no flock) completes without an exception and calls the PDF service without `cycleCostInputs`.
  - PDF header (pure function): `reportPdfHeaderLines` for a farm-scoped state contains the farm name, flock name, range and generation time; for all-farms it contains «همهٔ مرغداری‌ها» and no flock line. `buildReportPdf` with an all-farms state and no flock returns bytes starting with `%PDF-` and does not throw (the existing byte-level assertions stay).
- [ ] **Step 2: Run to verify failure** — `flutter test test/features/reports/presentation test/features/reports/application/report_pdf_service_test.dart` → FAIL.
- [ ] **Step 3: Implement** with existing report components; no new colours/sizes.
- [ ] **Step 4: Run to verify pass** — same command → PASS; `flutter analyze` clean.
- [ ] **Step 5: Commit** — `git add lib test && git commit -m "feat(reports): filter by farm or cycle, all-farms totals and PDF header"`

---

### Task 11: Integration test, documentation and release gates

**Files:**
- Modify: `test/integration_full_v1_flow_test.dart`, `CLAUDE.md`, `docs/superpowers/specs/2026-12-02-multi-farm-design.md`

**Interfaces:**
- Consumes: everything above.

- [ ] **Step 1: Extend the integration test** (plain `test()`, real repositories/controllers, no widgets): onboard → first farm exists and is selected → create flock A → create farm B and flock B → daily logs and finance entries for each → dashboard streams per farm show only their own data → all-farms report totals equal the sum → export backup v2 → wipe/restore into a fresh DB → both farms, both active flocks, selection and data intact → a second `createActiveFlock` for farm A is rejected while farm B is unaffected.
- [ ] **Step 2: Run to verify pass** — `flutter test test/integration_full_v1_flow_test.dart` → PASS.
- [ ] **Step 3: Update docs.** `CLAUDE.md`: add the `farms` feature, the selection controller living in `_AppSession`, schema v3, backup document v2 vs envelope v1, and the "Data model" invariant "one active flock **per farm**". Spec: correct the notification bullet (no `rescheduleAll` call site exists today; a future one must cover all active flocks; reminders scheduled before a second farm exists keep their plain title — known limitation), say that a single-farm user adds a second farm from Settings → «مرغداری‌ها», note that all-farms reads use `AllFarmsReportSource` and that migrations use raw SQL for existing tables (stage 2 must follow the same rule), and add a status line "implemented on <date>" only after the user confirms the device check. CLAUDE.md also records the migration lesson: Drift runs `onUpgrade` outside a transaction, so every `onUpgrade` body is wrapped in `transaction(...)`.
- [ ] **Step 4: Run the gates** — `dart format lib test`, `flutter analyze` (expect "No issues found!"), `grep -rn "TRANSITIONAL(multi-farm)" lib test` (expect no output), the CLAUDE.md Persian-literal grep (expect no output), `flutter build apk --debug` (expect a built APK). Report any failure with its output; do not run the whole suite unless asked.
- [ ] **Step 5: Commit** — `git add lib test CLAUDE.md docs && git commit -m "docs(farms): document multi-farm architecture and add two-farm integration test"`

---

## Self-Review notes

- **Spec coverage:** §1 farm entity/flock link/one-active-per-farm/selection/UI/forms/archive/notifications/report filter → Tasks 1–3, 5–8, 10; §2 migration → Task 1 (default farm named from profile, kind `unspecified`), backup v2/v1 upgrade/rejections → Task 9; §3 architecture (farms feature, explicit ids, selection from session, stream cancellation) → Tasks 2–6; acceptance list → Tasks 1, 4, 6, 9, 11. Excel import destination label → Task 7 (`FinanceImportScreen.contextLabel`).
- **Independent review (2026-12-02, Opus, verified against code) applied:** transaction-wrapped raw-SQL `onUpgrade` with rollback test; partial index via `@TableIndex.sql` + `migrateAndValidate`; minimal backup change moved into Task 1; expand→contract shims so `flutter analyze` stays green in every task; complete fake/test file lists; `.distinct()` on `watchActiveFor`/`watchById` and content-based stream tests; all-farms reads moved to `AllFarmsReportSource` (no interface growth); pure PDF-header function; null-safe export in all-farms mode; archived farms in the report filter; closed cycles switch to a custom range; chained backup upgrade with shape validation first; restore-aware selection fallback; context labels for the two `AppBar`-only screens; settings wiring path; `BackupSummary.farmCount` dropped; `FarmOverview` in its own file; explicit-path commits.
- **Deferred knowingly:** no runtime check for a Jalali "day of cycle" beyond the existing `utcDayKey` logic; farm-comparison chart and all event/credit features belong to stage 2.
