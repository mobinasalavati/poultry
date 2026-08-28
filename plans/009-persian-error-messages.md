# Plan 009: Stop showing English exception text to Persian users

> phased-delivery: stage=phase-plan planning_baseline=7d1babad361cb1db8517c27667ee5ddfc3ae1597 roadmap=unknown status=complete

> **Executor instructions**: Follow this plan step by step. Run every
> verification command and confirm the expected result before moving to the
> next step. If anything in the "STOP conditions" section occurs, stop and
> report — do not improvise. When done, update the status row for this plan
> in `plans/README.md`.
>
> **Drift check (run first)**: `git diff --stat <baseline SHA from plans/README.md>..HEAD -- lib/app lib/features/finance lib/features/flocks lib/features/schedules lib/core/database`
> If any listed file changed since the baseline, compare the "Current state"
> excerpts against the live code before proceeding; on a mismatch, treat it as
> a STOP condition.

## Status

- **Priority**: P2
- **Effort**: S
- **Risk**: LOW
- **Depends on**: `plans/001-git-baseline.md`
- **Category**: ui
- **Planned at**: commit `bceae8d`, 2026-08-26

## Why this matters

Several screens catch an exception and render `error.message` straight into the
UI. Some of those messages are Persian (the validators) and some are English
(the repositories and the database). So a farmer who tries to create a second
flock sees `Only one active flock is allowed`, and one who enters a negative
amount sees `Financial amounts cannot be negative`, in an app that is otherwise
entirely Persian.

The startup error screen is worse: it interpolates the raw exception object,
so a database failure shows the farmer a Dart exception with internal paths and
type names — noise to them, and detail that does not belong on screen.

The codebase already knows the right answer. `daily_log_validators.dart` and
`flock_validators.dart` return Persian messages, and `pin_service.dart` throws
`PinValidationException('PIN باید حداقل چهار رقم باشد')`. The English strings
are the ones that were never localised.

## Current state

**English thrown from repositories** —
`lib/features/finance/data/finance_repository.dart:26-32`:

```dart
  Future<void> save(FinancialEntryDraft draft) {
    if (draft.amount.value < 0) {
      throw ArgumentError('Financial amounts cannot be negative');
    }
    if (draft.category.trim().isEmpty) {
      throw ArgumentError('Financial category is required');
    }
```

`lib/features/schedules/data/schedule_repository.dart:25-32`:

```dart
    final flockId = draft.flockId;
    if (flockId == null) {
      throw ArgumentError('Schedule items require a flock');
    }
    if (draft.title.trim().isEmpty) {
      throw ArgumentError('Schedule title is required');
    }
```

`lib/features/daily_logs/data/daily_log_repository.dart:37-39`:

```dart
    if (flockId == null || date == null) {
      throw ArgumentError('Daily logs require a flock and date');
    }
```

`lib/core/database/app_database.dart:36-38`:

```dart
      if (activeFlocks.isNotEmpty) {
        throw StateError('Only one active flock is allowed');
      }
```

`lib/features/flocks/data/flock_repository.dart:77-82`:

```dart
      if (row == null) {
        throw StateError('Flock does not exist');
      }
      if (row.status != domain.FlockStatus.active.name) {
        throw StateError('Only an active flock can be completed');
      }
```

**Where they reach the screen** —
`lib/features/finance/presentation/finance_screen.dart:67-69`:

```dart
    } on ArgumentError catch (error) {
      if (mounted) setState(() => _error = error.message?.toString());
    }
```

`lib/features/flocks/presentation/flock_create_screen.dart:76-80`:

```dart
    } on ArgumentError catch (error) {
      if (mounted) setState(() => _error = error.message?.toString());
    } on StateError catch (error) {
      if (mounted) setState(() => _error = error.message);
    }
```

`lib/features/daily_logs/presentation/daily_log_screen.dart:121-125` — same
`ArgumentError` shape.

**The startup screen** — `lib/app/app.dart:222-239`:

```dart
final class _StartupError extends StatelessWidget {
  const _StartupError({required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'راه‌اندازی برنامه انجام نشد\n$error',   // ← raw exception
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
}
```

**The convention that already works** —
`lib/features/daily_logs/domain/daily_log_validators.dart:12-16`:

```dart
  if (draft.mortalityCount < 0) {
    errors.add('تلفات نمی‌تواند منفی باشد');
  } else if (draft.mortalityCount > currentLiveBirds) {
    errors.add('تلفات نمی‌تواند بیشتر از پرندگان زنده باشد');
  }
```

**The string store** — `lib/app/app_strings.dart`, currently three constants:

```dart
abstract final class AppStrings {
  static const insufficientData = 'اطلاعات کافی نیست';
  static const logToday = 'ثبت امروز';
  static const save = 'ذخیره';
}
```

Note `insufficientData` and `logToday` are asserted by `test/smoke_test.dart:18-20`
but used by no screen.

**Repo conventions to match**: Persian user-facing text; `AppStrings` is the
existing (barely used) home for shared strings; validators return Persian
message lists via `ValidationResult` (`lib/core/validation.dart`).

## Commands you will need

| Purpose      | Command                                          | Expected on success |
|--------------|--------------------------------------------------|---------------------|
| Analyze      | `flutter analyze`                                | `No issues found!`  |
| Tests        | `flutter test`                                   | `All tests passed!` |
| Focused      | `flutter test test/features test/core/database`  | all pass            |

**Toolchain note**: if `flutter` fails with
`shared.sh: line 5: $'\r': command not found`, use the Windows toolchain:
`cmd.exe /c "cd /d C:\Users\Mobina\Desktop\Projects\Flutter\Poultryfarm && flutter test"`.

## Scope

**In scope**:
- `lib/app/app_strings.dart`
- `lib/features/finance/data/finance_repository.dart` (message strings only)
- `lib/features/schedules/data/schedule_repository.dart` (message strings only)
- `lib/features/daily_logs/data/daily_log_repository.dart` (message strings only)
- `lib/features/flocks/data/flock_repository.dart` (message strings only)
- `lib/core/database/app_database.dart` (message string only)
- `lib/app/app.dart` (`_StartupError` only)
- The tests that assert on these messages

**Out of scope** (do NOT touch, even though they look related):
- Any control flow. This plan changes message *text* and one widget's body.
  Do not change what is thrown, when, or how it is caught.
- `lib/core/security/pin_service.dart` — already Persian.
- The validators — already Persian.
- Extracting the ~120 other inline Persian literals across the screens into
  `AppStrings`. That is a large mechanical change that belongs with plan 010,
  where the screens are being rewritten anyway. Doing it here would touch every
  file this plan is trying to keep out of.

## Git workflow

- Branch: `advisor/009-persian-error-messages`
- One commit, e.g. `fix(ui): show Persian error messages instead of English exception text`
- Do NOT push or open a PR.

## Steps

### Step 1: Add the messages to `AppStrings`

Extend `lib/app/app_strings.dart` with a grouped set of error constants. Keep
the three existing constants exactly as they are — `test/smoke_test.dart`
asserts their values.

Add at least:

```dart
  // Errors surfaced to the farmer
  static const errorAmountNegative = 'مبلغ نمی‌تواند منفی باشد';
  static const errorCategoryRequired = 'دسته‌بندی هزینه الزامی است';
  static const errorScheduleFlockRequired = 'یادآوری باید به یک گله متصل باشد';
  static const errorScheduleTitleRequired = 'عنوان یادآوری الزامی است';
  static const errorDailyLogFlockDateRequired = 'ثبت روزانه به گله و تاریخ نیاز دارد';
  static const errorFlockAlreadyActive = 'در حال حاضر یک گله فعال دارید';
  static const errorFlockNotFound = 'گله مورد نظر یافت نشد';
  static const errorFlockNotActive = 'فقط گله فعال را می‌توان تکمیل کرد';
  static const errorStartupFailed = 'راه‌اندازی برنامه انجام نشد';
  static const errorStartupHint = 'برنامه را ببندید و دوباره باز کنید. اگر مشکل ادامه داشت با پشتیبانی تماس بگیرید.';
```

Wording notes: `errorFlockAlreadyActive` is phrased as what the farmer should
understand ("you already have an active flock"), not as an internal invariant
("only one active flock is allowed"). Keep that tone for all of them.

**Verify**: `flutter analyze` → `No issues found!`

### Step 2: Replace the thrown strings

In each of the five files listed in Scope, replace the English literal with the
matching `AppStrings` constant. Add the import
(`import '../../../app/app_strings.dart';` — adjust depth per file).

Note: `lib/core/database/app_database.dart` importing from `lib/app/` is an
upward dependency and slightly awkward. If you prefer, put the four
data-layer-thrown constants in a small `lib/core/messages.dart` instead and
have `AppStrings` re-export or duplicate nothing — pick one home and say which
in your report. Do **not** create two sources of truth for the same string.

**Verify**:
```bash
grep -rn "Financial amounts cannot\|Financial category is required\|Schedule items require\|Schedule title is required\|Daily logs require\|Only one active flock\|Flock does not exist\|Only an active flock" lib/
```
→ no matches.

### Step 3: Give the startup error screen a human message

Rewrite `_StartupError.build` in `lib/app/app.dart` so it shows
`AppStrings.errorStartupFailed` as a heading and `AppStrings.errorStartupHint`
as body text. **Do not interpolate `error` into the UI.**

Keep the `error` field on the widget and log it instead, so the information is
not lost during development:

```dart
    // The raw error is deliberately not shown to the farmer; it is developer
    // detail. Keep it reachable in debug output only.
    assert(() {
      debugPrint('Startup failed: $error');
      return true;
    }());
```

Using `assert` means it compiles out of release builds entirely, which matters
because `DatabaseOpenFailure` and Drift exceptions can carry file paths.

**Verify**: `grep -n '\$error' lib/app/app.dart` → matches only inside the
`assert`/`debugPrint`, never inside a `Text(...)`.

### Step 4: Update the tests that assert on these strings

Search for tests asserting the English text and update them to the new
constants:

```bash
grep -rn "cannot be negative\|is required\|Only one active flock\|does not exist" test/
```

Change only the expected strings. If a test asserts on an English message, it
should now assert on `AppStrings.<constant>` — referencing the constant, not a
re-typed literal, so the test cannot drift from the source.

**Verify**: `flutter test` → all pass.

### Step 5: Add a test that the startup screen leaks nothing

Add a case to `test/app/app_startup_test.dart` (or a new
`test/app/startup_error_test.dart` if the existing file's setup does not fit):
pump `_StartupError`-equivalent state with an error whose `toString()` contains
a recognisable token such as `'SECRET-PATH-TOKEN'`, and assert
`find.textContaining('SECRET-PATH-TOKEN')` is `findsNothing` while
`find.text(AppStrings.errorStartupFailed)` is `findsOneWidget`.

`_StartupError` is private. Either make it package-visible (rename to
`StartupError` and export it) or test through `App` with a failing session —
prefer the rename; a widget that renders user-facing error text is worth
testing directly.

**Verify**: `flutter test test/app` → all pass, and the new test fails if you
temporarily restore the `$error` interpolation.

### Step 6: Full suite

```bash
flutter analyze
flutter test
```

**Verify**: `No issues found!` and `All tests passed!`.

## Test plan

- Updated existing tests to assert on `AppStrings` constants rather than
  English literals (step 4).
- New test: the startup error screen shows the Persian message and does **not**
  render the underlying exception text (step 5) — observed failing against the
  old implementation.
- Structural pattern: `test/app/app_startup_test.dart`.
- Verification: `flutter test` → all pass.

## Done criteria

ALL must hold:

- [ ] `flutter analyze` exits 0 with `No issues found!`
- [ ] `flutter test` exits 0 with `All tests passed!`
- [ ] The grep in step 2 returns no matches
- [ ] `grep -rn 'Text(' lib/app/app.dart | grep '\$error'` returns no matches
- [ ] No `test/` file asserts on a re-typed Persian literal where an
      `AppStrings` constant exists
- [ ] `test/smoke_test.dart` passes with the three original constants unchanged
- [ ] No files outside the in-scope list are modified (`git status`)
- [ ] `plans/README.md` status row updated

## STOP conditions

Stop and report back (do not improvise) if:

- Any "Current state" excerpt does not match the live code.
- You find an English user-facing string in a file **not** listed in Scope.
  Report the `file:line` and leave it — expanding scope mid-plan is how a
  small diff becomes unreviewable.
- Changing a message breaks a test whose assertion you cannot map to a new
  constant (e.g. it matches on a substring for a different reason). Report it.
- You cannot make `_StartupError` testable without restructuring `App`'s
  startup flow. Report it and leave step 5 undone rather than refactoring
  startup inside a string-localisation plan.

## Maintenance notes

- After this plan, **every** user-facing message in the data layer comes from
  one constants file. New repository validations must add a constant rather
  than a literal — worth a line in `CLAUDE.md`.
- `AppStrings.insufficientData` is still used by no screen, even though
  `CLAUDE.md` and the design spec (§6) require an explicit "insufficient data"
  state wherever FCR or cost-per-unit cannot be computed. Plan 013 (closeout
  and FCR display) is where that gets used; leaving the constant unused is
  intentional until then.
- ~120 inline Persian literals remain across the screens. Plan 010 rewrites
  those screens and is the natural place to extract them.
- A reviewer should check that no control flow changed — the diff should be
  string substitutions plus one widget body.
