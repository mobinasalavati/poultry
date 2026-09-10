# Known issues

## Real Drift `.watch()` streams + `testWidgets` can hang the test runner (toolchain, not a product bug)

**Symptom:** pumping any widget that holds an open, real (non-fake) Drift
`.watch()` stream subscription — over `NativeDatabase.memory()`/`sqlite3mc` —
inside a `testWidgets` binding can hang the test process for the full internal
10-minute timeout, then fail with `TimeoutException` (stack ending in
`dart:isolate _RawReceivePort._handleMessage`, i.e. a blocked isolate/port
wait) or a follow-on `'!timersPending'` / `'!inTest'` assertion in the next
test.

**Scope:** confirmed to reproduce with zero user interaction — just
`pumpWidget` + a couple of bounded `pump()`s over `AppShell`, and separately
over `DashboardScreen` alone, each wired to real `Drift*Repository` instances.
`DailyLogScreen` (which never subscribes to a stream — it only issues one-shot
writes) is unaffected. No existing test in the suite combines real Drift
streams with a pumped widget tree: `test/app/app_shell_test.dart` uses
hand-written fakes returning `Stream.value(...)` (single emission, completes
immediately); real-Drift-stream tests (`dashboard_controller_test.dart`,
`integration_full_v1_flow_test.dart`) are plain `test()`, never `testWidgets`.

**Mitigation tried:** wrapping the pump/settle sequence in
`tester.runAsync(() async { ... })` (Flutter's documented mechanism for real
async I/O inside a `testWidgets` binding) reduces but does not eliminate the
hang — it is a genuine race, not a deterministic bug fixable by editing the
test: an otherwise-unchanged file passed 3 consecutive runs (~8s each), then
hung for the full 10 minutes twice in a row with no code change in between.

**Consequence for this codebase:**
- `test/app/wiring/money_round_trip_test.dart` (plan
  `plans/018-wiring-and-acceptance-tests.md`, Step 4 — a money-round-trip
  wiring test through `FinanceScreen` → `DashboardScreen`/`ReportsScreen` over
  real repos) exists but is marked `@Skip(...)` at the file level, so it never
  runs as part of routine `flutter test`. Run it manually and in isolation
  with `flutter test --run-skipped test/app/wiring/money_round_trip_test.dart`
  if you want to try it — it may still hang; that is this known issue, not a
  new one.
- Plan 018's Step 6 (converting `test/features/dashboard/dashboard_screen_test.dart`'s
  5 hand-written fakes to real Drift repositories) was not attempted for the
  same reason: it pumps `DashboardScreen` wired to a real, open-subscription
  repository, the exact pattern shown to hang. That file's fakes remain
  as-is.

**Root cause:** not confirmed. The app uses `sqlite3mc` (a custom
SQLCipher-family build, see `pubspec.yaml`'s `hooks.user_defines.sqlite3:
source: sqlite3mc`) rather than vanilla `sqlite3`, which is plausibly relevant
to the isolate/port signature in the timeout stack, but this has not been
verified against drift's or sqlite3mc's issue trackers.

Full investigation log:
`.superpowers/sdd/018-wiring-and-acceptance-tests/progress.md` (git-ignored;
present only in the branch/session where this was investigated).
