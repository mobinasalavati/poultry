# Plan 016: Make vaccination reminders real

> phased-delivery: stage=phase-plan planning_baseline=ce60ec4ff9fad134141cbaa408abb377c26c6d9c roadmap=unknown status=complete

> **Executor instructions**: Follow this plan step by step. Run every
> verification command and confirm the expected result before moving to the
> next step. If anything in the "STOP conditions" section occurs, stop and
> report — do not improvise. When done, update the status row for this plan
> in `plans/README.md`.
>
> **Drift check (run first)**: `git diff --stat <baseline SHA from plans/README.md>..HEAD -- lib/core/notifications lib/features/schedules lib/app/app.dart`
> If any file changed since the baseline, compare the "Current state" excerpts
> against the live code before proceeding; on a mismatch, treat it as a STOP
> condition.

## Status

- **Priority**: P3
- **Effort**: L (multi-day)
- **Risk**: MED — platform integration that cannot be fully verified by
  `flutter test`
- **Depends on**: `plans/010-design-system.md`
- **Category**: gap
- **Planned at**: commit `bceae8d`, 2026-08-26

## Why this matters

"Vaccination and medication reminders" is one of the three things this product
is (`README.md`, spec §1). Everything for it exists except the two pieces that
make it work:

- `ScheduleItems` table, `DriftScheduleRepository` with save/watch/complete/
  cancel — built and tested.
- `generateDefaultSchedule` + `ScheduleTemplate.defaultBroiler()` (health check
  day 1, vaccine check day 7, weight check day 14) — built and tested, **called
  from nowhere**.
- `NotificationScheduler` with a stable FNV-1a notification id derived from the
  schedule item id — built and tested, **called from nowhere**.
- `NotificationService` — **an interface with no implementation anywhere in the
  repo**, despite `flutter_local_notifications` and `timezone` being declared
  dependencies and the Android manifest already requesting `POST_NOTIFICATIONS`,
  `SCHEDULE_EXACT_ALARM` and `RECEIVE_BOOT_COMPLETED`.

And there is no schedule UI at all — the dashboard renders pending items
read-only (`dashboard_screen.dart:151-157`), so a farmer can neither create,
complete, nor skip a reminder.

So: permissions requested, dependencies shipped, scheduler written, generator
written, and not one notification can ever fire.

## Current state

**The interface with no implementation** —
`lib/core/notifications/notification_service.dart` in full:

```dart
abstract interface class NotificationService {
  Future<void> schedule({
    required int id,
    required String title,
    required DateTime scheduledAt,
  });

  Future<void> cancel(int id);
}
```

**The scheduler that would use it** —
`lib/core/notifications/notification_scheduler.dart:8-41`:

```dart
final class NotificationScheduler {
  const NotificationScheduler(this.service);

  final NotificationService service;

  Future<void> scheduleReminder(ScheduleItem item) {
    return service.schedule(
      id: stableNotificationId(item.id),
      title: item.title,
      scheduledAt: item.scheduledAt,
    );
  }

  Future<void> cancelReminder(ScheduleItem item) {
    return service.cancel(stableNotificationId(item.id));
  }

  Future<void> rescheduleAll(Iterable<ScheduleItem> items) async {
    for (final item in items) {
      if (item.status == ScheduleStatus.pending) {
        await scheduleReminder(item);
      }
    }
  }
}

int stableNotificationId(ScheduleItemId id) {
  var hash = 2166136261;
  for (final byte in utf8.encode(id.value)) {
    hash ^= byte;
    hash = (hash * 16777619) & 0x7fffffff;
  }
  return hash == 0 ? 1 : hash;
}
```

**The generator with no caller** —
`lib/features/schedules/domain/schedule_generator.dart:41-59`:

```dart
List<ScheduleDraft> generateDefaultSchedule({
  required DateTime arrivalDate,
  required ScheduleTemplate template,
}) {
  final normalizedArrival = DateTime.utc(
    arrivalDate.year, arrivalDate.month, arrivalDate.day,
  );
  return template.entries
      .map((entry) => ScheduleDraft(
            kind: entry.kind,
            title: entry.title,
            scheduledAt: normalizedArrival.add(Duration(days: entry.offsetDays)),
          ))
      .toList(growable: false);
}
```

Note it returns drafts with `flockId: null` — `ScheduleDraft.flockId` is
nullable (`schedule_models.dart:28`) but
`DriftScheduleRepository.save` throws `ArgumentError` when it is null
(`schedule_repository.dart:26-29`). The caller must fill it in.

**`isOverdue` exists and is unused** — `schedule_generator.dart:61-64`.

**The read-only dashboard rendering** —
`lib/features/dashboard/presentation/dashboard_screen.dart:151-157`:

```dart
        ...state.urgentSchedules.map(
          (item) => _card(
            context,
            title: 'یادآوری',
            child: Text(item.title),
          ),
        ),
```

**Manifest permissions already present** —
`android/app/src/main/AndroidManifest.xml:3-5`: `POST_NOTIFICATIONS`,
`RECEIVE_BOOT_COMPLETED`, `SCHEDULE_EXACT_ALARM`.

**Dependencies already present** — `pubspec.yaml:20-21`:
`flutter_local_notifications` (22.3.0) and `timezone` (0.11.1).

`main.dart` currently does no initialisation at all:

```dart
void main() {
  runApp(const ProviderScope(child: App()));
}
```

`timezone` requires `tz.initializeTimeZones()` before any zoned scheduling.

**Repo conventions to match**: platform code sits behind an interface in
`lib/core/` with the concrete implementation in the same file (see
`lib/core/security/key_store.dart` — `SecureKeyStore` interface plus
`FlutterSecureKeyStore`, and `biometric_service.dart` — `BiometricService` plus
`LocalBiometricService`, both wrapping every platform call in try/catch and
degrading to a safe value). Follow that exactly.

## Commands you will need

| Purpose      | Command                                                | Expected on success |
|--------------|--------------------------------------------------------|---------------------|
| Install      | `flutter pub get`                                      | `Got dependencies!` |
| Analyze      | `flutter analyze`                                      | `No issues found!`  |
| Tests        | `flutter test`                                         | `All tests passed!` |
| Focused      | `flutter test test/core/notifications test/features/schedules` | all pass    |

**Toolchain note**: if `flutter` fails with
`shared.sh: line 5: $'\r': command not found`, use the Windows toolchain:
`cmd.exe /c "cd /d C:\Users\Mobina\Desktop\Projects\Flutter\Poultryfarm && flutter test"`.

**You cannot verify notifications with `flutter test`.** Host tests cover the
scheduler's logic against a fake; actual delivery, permissions, exact alarms
and reboot rescheduling are device-only. `docs/release-checklist.md:22-26`
lists them; step 8 updates that checklist rather than pretending they are
covered.

## Scope

**In scope**:
- `lib/core/notifications/notification_service.dart` (add the implementation)
- `lib/core/notifications/notification_permissions.dart` (create)
- `lib/features/schedules/application/schedule_controller.dart` (create)
- `lib/features/schedules/presentation/schedules_screen.dart` (create)
- `lib/features/flocks/application/flock_controller.dart` (generate on create)
- `lib/features/dashboard/presentation/dashboard_screen.dart` (reminder actions)
- `lib/main.dart` (timezone + notification init)
- `lib/app/app.dart` (wiring)
- `android/app/src/main/AndroidManifest.xml` (receivers, if the plugin needs them)
- `docs/release-checklist.md`
- Tests for all of the above

**Out of scope** (do NOT touch, even though they look related):
- `lib/core/notifications/notification_scheduler.dart` and
  `stableNotificationId`. Both are correct and tested. In particular **do not
  change the id hash** — changing it orphans every notification already
  scheduled on a device, leaving reminders that can never be cancelled.
- `lib/features/schedules/data/schedule_repository.dart` — save/watch/complete/
  cancel are implemented and tested.
- `NotificationRecords` (`tables.dart:168-182`). The spec (§4) wants
  notification bookkeeping so rescheduling is safe; `stableNotificationId`
  makes it unnecessary for the simple case, and adding a second bookkeeping
  mechanism now would compete with it. Deferred; noted at the end.
- Payment and custom reminders beyond what `ScheduleKind` already models.

## Git workflow

- Branch: `advisor/016-schedules-and-notifications`
- Commit per step; e.g. `feat(notifications): implement the Android notification service`
- Do NOT push or open a PR.

## Steps

### Step 1: Implement `NotificationService`

Add `LocalNotificationService` to
`lib/core/notifications/notification_service.dart`, alongside the existing
interface — matching how `key_store.dart` and `biometric_service.dart` pair an
interface with its platform implementation in one file.

```dart
final class LocalNotificationService implements NotificationService {
  LocalNotificationService({FlutterLocalNotificationsPlugin? plugin});

  /// Must be awaited once before any scheduling. Safe to call twice.
  Future<void> initialize();

  @override
  Future<void> schedule({required int id, required String title, required DateTime scheduledAt});

  @override
  Future<void> cancel(int id);
}
```

Requirements:

- **Consult the plugin's current API before writing this.** `flutter_local_notifications`
  is at 22.3.0 in `pubspec.lock`; its initialisation and `zonedSchedule`
  signatures have changed across major versions. If a documentation lookup tool
  is available in your environment, use it; otherwise read the installed
  package's source in the pub cache. Do not write this from memory.
- Convert `scheduledAt` to a `TZDateTime` in the device's local zone.
- Use an exact-alarm mode where permitted, falling back to inexact when the
  permission is denied — the spec (§7) requires the app to keep working with
  in-app reminders when exact alarms are unavailable.
- **Wrap every platform call in try/catch and swallow failures**, exactly as
  `LocalBiometricService` does (`biometric_service.dart:16-35`). Spec §9: "Do
  not block data saves when notification scheduling fails; show the reminder
  in-app." A failed notification must never propagate into a save path.
- Persian channel name and description, since the notification shade shows them.

**Verify**: `flutter analyze` → `No issues found!`. There is no host test for
this class; its logic is thin and its correctness is device-verified in step 8.

### Step 2: Permission handling

Create `lib/core/notifications/notification_permissions.dart` exposing:

```dart
/// Requests the POST_NOTIFICATIONS permission (Android 13+). Returns whether
/// notifications may be posted. Never throws.
Future<bool> requestNotificationPermission();

/// Whether exact alarms may be scheduled (Android 12+). Never throws.
Future<bool> canScheduleExactAlarms();
```

Both return `false` on any error rather than throwing — an app that crashes at
startup because a permission query failed is far worse than one without
reminders.

**Verify**: `flutter analyze` → clean.

### Step 3: Initialise at startup

In `lib/main.dart`:

```dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  tz.initializeTimeZones();
  runApp(const ProviderScope(child: App()));
}
```

`tz.initializeTimeZones()` must run before any zoned scheduling. Call
`LocalNotificationService.initialize()` from `_AppSession.open()` in
`app.dart`, where the rest of the app's services are constructed — and wrap it
so a failure there does not prevent the app from opening.

**Verify**: `flutter test test/app` → passes; the app still starts in tests.

### Step 4: The schedule controller

Create `lib/features/schedules/application/schedule_controller.dart`:

```dart
final class ScheduleController {
  ScheduleController({required this.repository, required this.scheduler});

  final ScheduleRepository repository;
  final NotificationScheduler scheduler;

  /// Saves the item and schedules its notification. A notification failure is
  /// logged and swallowed: the item is still saved and shown in-app.
  Future<ScheduleItem> add(ScheduleDraft draft);

  Future<void> complete(ScheduleItemId id);   // also cancels the notification
  Future<void> cancel(ScheduleItemId id);     // also cancels the notification
  Stream<List<ScheduleItem>> watchActive(FlockId flockId);

  /// Re-schedules every pending item. Call after restore and on cold start.
  Future<void> rescheduleAll(FlockId flockId);
}
```

The ordering rule, which the tests must pin down: **persist first, notify
second, and never let a notification failure roll back a save.**

**Verify**: `flutter test test/features/schedules/application/schedule_controller_test.dart`
(write it) → covers: `add` saves then schedules; a throwing notification
service still leaves the item saved; `complete` cancels the notification;
`rescheduleAll` schedules only `pending` items. Use the existing
`_FakeNotificationService` from
`test/core/notifications/notification_scheduler_test.dart:42` as the pattern.

### Step 5: Generate the default schedule on flock creation

In `FlockController.createActiveFlock`, after the flock is created, generate
and save the default broiler schedule:

```dart
    final drafts = generateDefaultSchedule(
      arrivalDate: flock.arrivalDate,
      template: ScheduleTemplate.defaultBroiler(),
    );
    for (final draft in drafts) {
      // generateDefaultSchedule returns drafts with a null flockId; the
      // repository requires one.
      await scheduleController.add(ScheduleDraft(
        flockId: flock.id,
        kind: draft.kind,
        title: draft.title,
        scheduledAt: draft.scheduledAt,
      ));
    }
```

`FlockController` will need the `ScheduleController` injected — add it as a
constructor parameter and wire it in `_AppSession.open()`.

**A schedule-generation failure must not fail flock creation.** The flock is
the important record; wrap the loop so a failure is reported but the flock
survives.

**Verify**: `flutter test test/features/flocks` → add a case asserting that
creating a flock produces three pending schedule items at arrival + 1, 7 and 14
days.

### Step 6: The schedules screen

Create `lib/features/schedules/presentation/schedules_screen.dart` using plan
010's components:

```
┌──────────────────────────────────────────┐
│ برنامه‌ها و یادآوری‌ها                       │
├──────────────────────────────────────────┤
│ [ + افزودن یادآوری ]                      │  ← PrimaryAction, 64dp
├──────────────────────────────────────────┤
│ ● ۱۴۰۵/۰۱/۰۸  بررسی واکسن                │  ← overdue: rust dot
│      [ انجام شد ]  [ لغو ]                │  ← 56dp each, no long-press
│ ────────────────────────────────────────  │
│ ○ ۱۴۰۵/۰۱/۱۵  بررسی وزن‌گیری              │
│      [ انجام شد ]  [ لغو ]                │
└──────────────────────────────────────────┘
```

- Jalali dates via `formatJalali` (plan 008).
- Overdue items (via the existing `isOverdue(item, DateTime.now())`, which this
  finally gives a caller) are marked with the `rust` token and sorted first.
- `انجام شد` and `لغو` are visible buttons at `targetMin`. **No swipe, no
  long-press** (spec §7).
- `لغو` confirms first — it is destructive.
- Adding a reminder: title, kind (`ScheduleKind`), and date.
- If notification permission is denied, show a Persian banner explaining that
  reminders will appear in the app but not as notifications — spec §7 requires
  exactly this, and it is the difference between a farmer trusting the app and
  quietly missing a vaccination.

Reach it from the dashboard's reminders section.

**Verify**: `flutter test test/features/schedules` → all pass.

### Step 7: Make the dashboard reminders actionable

Replace the read-only reminder cards (`dashboard_screen.dart:151-157`) with
rows that show overdue state and offer `انجام شد` inline, plus a link into the
schedules screen. Keep it to the next three items — the dashboard is a summary,
not a list.

**Verify**: `flutter test test/features/dashboard` → passes.

### Step 8: Update the release checklist honestly

`docs/release-checklist.md:22-26` already lists the device checks this plan
cannot verify:

```markdown
- [ ] Android 13+: test notification permission granted.
- [ ] Android 13+: test notification permission denied while in-app reminders remain visible.
- [ ] Test exact-alarm access granted and denied; use inexact scheduling when denied.
- [ ] Reboot a device and verify active reminders are rescheduled.
```

Leave them unchecked. Add a line recording that the implementation now exists
and these are the checks that gate it:

```markdown
> Notification delivery implemented in `plans/016-schedules-and-notifications.md`.
> The four checks above are the only verification of it; host tests cover the
> scheduling logic against a fake service, not delivery.
```

**Do not tick any box you have not personally verified on a device.**

**Verify**: `grep -n "plans/016" docs/release-checklist.md` → shows the note,
and the four boxes above it are still `[ ]`.

### Step 9: Full suite

```bash
flutter analyze
flutter test
flutter test test/integration_full_v1_flow_test.dart
```

**Verify**: `No issues found!`, `All tests passed!`.

## Test plan

- `test/features/schedules/application/schedule_controller_test.dart` — the
  four cases in step 4, especially "a failing notification service still saves
  the item".
- `test/features/flocks/` — flock creation generates three schedule items at
  the right offsets; a schedule failure does not fail flock creation.
- `test/features/schedules/presentation/schedules_screen_test.dart` — overdue
  items sort first and are marked; complete and cancel call the controller;
  cancel confirms first; the permission-denied banner renders.
- Structural pattern: `_FakeNotificationService` in
  `test/core/notifications/notification_scheduler_test.dart:42`.
- **Not covered by any test**: actual notification delivery, permission
  prompts, exact-alarm behaviour, reboot rescheduling. Device-only — step 8.
- Verification: `flutter test` → all pass.

## Done criteria

ALL must hold:

- [ ] `flutter analyze` exits 0 with `No issues found!`
- [ ] `flutter test` exits 0 with `All tests passed!`
- [ ] `grep -rn "implements NotificationService" lib/` shows a real
      implementation
- [ ] `grep -rn "generateDefaultSchedule" lib/features/flocks/` shows it called
      on flock creation
- [ ] `grep -rn "isOverdue" lib/features/schedules/presentation/` shows it used
- [ ] `grep -n "initializeTimeZones" lib/main.dart` matches
- [ ] A test proves a throwing notification service does not prevent a schedule
      item from being saved
- [ ] `git diff --stat -- lib/core/notifications/notification_scheduler.dart`
      is empty — `stableNotificationId` unchanged
- [ ] The release checklist's four device boxes are still unticked, with the
      note added
- [ ] `plans/README.md` status row updated

## STOP conditions

Stop and report back (do not improvise) if:

- Any "Current state" excerpt does not match the live code.
- The `flutter_local_notifications` 22.x API differs from what you expected and
  you cannot find authoritative documentation for it. Report it rather than
  guessing at an API — a silently-wrong scheduling call produces reminders that
  never fire, which is worse than an obvious failure.
- You conclude `stableNotificationId` should change. It must not.
- A notification failure can propagate into a save path and lose farm data.
  That is the one outcome this plan must not produce.
- Adding the plugin's Android receivers to the manifest conflicts with existing
  entries.
- You are asked to tick a device-verification box you have not run. Do not.

## Maintenance notes

- **Reboot rescheduling is not implemented by this plan.** `RECEIVE_BOOT_COMPLETED`
  is in the manifest and the plugin can restore scheduled notifications, but
  verifying it requires a device reboot. `ScheduleController.rescheduleAll`
  exists as the hook; calling it on cold start covers most of the gap.
- **`NotificationRecords` remains unwritten.** The spec (§4) designs it so an
  OS notification id is never treated as the business record.
  `stableNotificationId` sidesteps that by deriving the id deterministically,
  which is simpler and works — but if reminders ever need multiple
  notifications per item (e.g. a reminder and a follow-up), that table becomes
  necessary.
- The default template is three items hardcoded in
  `ScheduleTemplate.defaultBroiler()`. Spec §2 lists "configurable vaccination
  templates" as should-have v1.x; the template class is already shaped to
  accept alternatives.
- A reviewer should scrutinise: that no notification failure can roll back a
  database write, that every platform call is wrapped, and that the in-app
  reminder path works with notifications fully denied.
