# Plan 003: One Persian-numeral utility, and fix the inputs that reject Persian digits

> **Executor instructions**: Follow this plan step by step. Run every
> verification command and confirm the expected result before moving to the
> next step. If anything in the "STOP conditions" section occurs, stop and
> report — do not improvise. When done, update the status row for this plan
> in `plans/README.md`.
>
> **Drift check (run first)**: `git diff --stat <baseline SHA from plans/README.md>..HEAD -- lib/core lib/features/daily_logs/presentation lib/features/finance lib/features/flocks/presentation`
> If any listed file changed since the baseline, compare the "Current state"
> excerpts against the live code before proceeding; on a mismatch, treat it as
> a STOP condition.

## Status

- **Priority**: P1
- **Effort**: S
- **Risk**: LOW
- **Depends on**: `plans/001-git-baseline.md`
- **Category**: bug
- **Planned at**: commit `bceae8d`, 2026-08-26

## Why this matters

This is a Persian-only app whose users type on Persian keyboards, which produce
Persian-Indic digits (`۰۱۲۳۴۵۶۷۸۹`, U+06F0–U+06F9), not ASCII `0-9`.

Four numeric inputs parse their text with bare `int.tryParse` / `double.tryParse`,
which only understand ASCII. A farmer who types `۱۲۰` into the mortality field
gets `مقادیر ثبت‌شده معتبر نیستند` and cannot save the day's log at all. The
same digits typed into the finance amount field work fine — because that one
screen hand-rolled its own normaliser.

The root cause is duplication: digit conversion is implemented **four separate
times** in this codebase, two for parsing and two for formatting, and none of
them is shared. Whoever wrote the finance screen solved the problem; whoever
wrote the daily-log screen did not know it had been solved.

This plan creates one utility, points everything at it, and fixes the broken
inputs. Plan 008 (money/date formatting) depends on the formatting half of it.

## Current state

**The four existing copies.**

1. `lib/core/security/pin_service.dart:112-120` — parse direction, also handles
   Arabic-Indic digits (U+0660–U+0669):

```dart
  int _normalizeDigit(int codePoint) {
    if (codePoint >= 0x06f0 && codePoint <= 0x06f9) {
      return codePoint - 0x06f0 + 0x30;
    }
    if (codePoint >= 0x0660 && codePoint <= 0x0669) {
      return codePoint - 0x0660 + 0x30;
    }
    return codePoint;
  }
```

2. `lib/features/finance/presentation/finance_screen.dart:72-79` — parse
   direction, the only screen that works:

```dart
  int? _parseDigits(String value) {
    final normalized = value.runes.map((rune) {
      if (rune >= 0x06f0 && rune <= 0x06f9) return rune - 0x06f0 + 0x30;
      if (rune >= 0x0660 && rune <= 0x0669) return rune - 0x0660 + 0x30;
      return rune;
    });
    return int.tryParse(String.fromCharCodes(normalized));
  }
```

3. `lib/features/finance/application/finance_controller.dart:17-26` — format
   direction:

```dart
  String formatMoney(MoneyRial amount, CurrencyUnit unit) {
    final value = rialToDisplay(amount, unit).toString();
    final persianValue = value.split('').map((character) {
      const latin = '0123456789';
      const persian = '۰۱۲۳۴۵۶۷۸۹';
      final index = latin.indexOf(character);
      return index < 0 ? character : persian[index];
    }).join();
    return '$persianValue ${unit == CurrencyUnit.toman ? 'تومان' : 'ریال'}';
  }
```

4. `lib/core/date/jalali_date_service.dart:39-46` — format direction:

```dart
String _toPersianDigits(String value) {
  const latin = '0123456789';
  const persian = '۰۱۲۳۴۵۶۷۸۹';
  return value.split('').map((character) {
    final index = latin.indexOf(character);
    return index < 0 ? character : persian[index];
  }).join();
}
```

**The four broken inputs.**

`lib/features/daily_logs/presentation/daily_log_screen.dart:86-96` — three of them:

```dart
  Future<void> _save() async {
    final mortality = int.tryParse(_mortalityController.text);
    final feed = double.tryParse(_feedController.text);
    final water = double.tryParse(_waterController.text);
    final temperature = _temperatureController.text.trim().isEmpty
        ? null
        : double.tryParse(_temperatureController.text);
    if (mortality == null || feed == null || water == null) {
      setState(() => _error = 'مقادیر ثبت‌شده معتبر نیستند');
      return;
    }
```

`lib/features/flocks/presentation/flock_create_screen.dart:62-67` — the fourth:

```dart
  Future<void> _create() async {
    final initialBirds = int.tryParse(_birdsController.text);
    if (initialBirds == null) {
      setState(() => _error = 'تعداد جوجه معتبر نیست');
      return;
    }
```

**Repo conventions to match**:
- Shared, Flutter-free helpers live directly under `lib/core/` as plain Dart —
  see `lib/core/money/money.dart` (top-level functions plus a small value type,
  no classes-as-namespaces) and `lib/core/validation.dart`. Follow that shape:
  a `lib/core/format/` directory with top-level functions.
- Domain and core code must not import `package:flutter/*` (stated in
  `CLAUDE.md`; `lib/core/money/money.dart` and `lib/core/date/jalali_date_service.dart`
  both hold to it).
- `analysis_options.yaml` enables `strict-casts`, `strict-inference`,
  `strict-raw-types`.

## Commands you will need

| Purpose   | Command                                                  | Expected on success   |
|-----------|----------------------------------------------------------|-----------------------|
| Install   | `flutter pub get`                                        | `Got dependencies!`   |
| Analyze   | `flutter analyze`                                        | `No issues found!`    |
| Tests     | `flutter test`                                           | `All tests passed!`   |
| One test  | `flutter test test/core/format/persian_numerals_test.dart` | all pass            |

**Toolchain note**: if `flutter` fails with
`shared.sh: line 5: $'\r': command not found`, use the Windows toolchain:
`cmd.exe /c "cd /d C:\Users\Mobina\Desktop\Projects\Flutter\Poultryfarm && flutter test"`.
`flutter analyze` takes ~140s; it has not hung.

## Scope

**In scope**:
- `lib/core/format/persian_numerals.dart` (create)
- `test/core/format/persian_numerals_test.dart` (create)
- `lib/features/daily_logs/presentation/daily_log_screen.dart` (parsing only)
- `lib/features/flocks/presentation/flock_create_screen.dart` (parsing only)
- `lib/features/finance/presentation/finance_screen.dart` (delete `_parseDigits`, call the shared one)
- `lib/features/finance/application/finance_controller.dart` (use the shared formatter)
- `lib/core/date/jalali_date_service.dart` (use the shared formatter)
- `test/features/daily_logs/presentation/daily_log_screen_test.dart` (add a case)

**Out of scope** (do NOT touch, even though they look related):
- `lib/core/security/pin_service.dart`. Its `_normalizeDigit` looks like the
  same duplication, but it sits inside PIN validation, where the normalised
  string is fed to a PBKDF2 hash. Changing how a PIN is normalised changes the
  hash and **locks every existing user out of their own database**. Leave it
  alone; a comment pointing at the shared utility is the most you may add.
- The Jalali conversion arithmetic in `jalali_date_service.dart:14-37`. Only
  its digit-formatting helper is in scope.
- Money formatting/labels in the UI, Jalali date display in the UI — that is
  plan 008. This plan only makes the utility exist and fixes parsing.

## Git workflow

- Branch: `advisor/003-persian-numerals`
- One commit, e.g. `fix(input): accept Persian digits in every numeric field`
- Do NOT push or open a PR.

## Steps

### Step 1: Create the shared utility

Create `lib/core/format/persian_numerals.dart`. Plain Dart, no Flutter imports.
It must expose exactly these four top-level functions:

```dart
/// Converts Persian-Indic (۰-۹, U+06F0..U+06F9) and Arabic-Indic
/// (٠-٩, U+0660..U+0669) digits to ASCII. All other characters pass through.
String toLatinDigits(String value);

/// Converts ASCII digits to Persian-Indic digits. All other characters pass
/// through, so separators and units survive.
String toPersianDigits(String value);

/// [int.tryParse] that first normalises Persian/Arabic digits.
/// Trims surrounding whitespace. Returns null when the text is not a number.
int? tryParsePersianInt(String value);

/// [double.tryParse] that first normalises Persian/Arabic digits and accepts
/// the Persian decimal separator '٫' (U+066B) as well as '.'.
/// Trims surrounding whitespace. Returns null when the text is not a number.
double? tryParsePersianDouble(String value);
```

Implementation notes:
- Build `toLatinDigits` from the rune-mapping logic already proven in
  `finance_screen.dart:72-79` (excerpt above).
- `tryParsePersianDouble` must map U+066B (`٫`, the Persian decimal separator)
  to `.` before parsing — a farmer typing `۲٫۵` kg means 2.5.
- Both parse functions must return `null` (never throw) for empty or
  non-numeric input; the call sites rely on that.

**Verify**: `flutter analyze` → `No issues found!`

### Step 2: Test the utility before wiring anything to it

Create `test/core/format/persian_numerals_test.dart`. Model it on
`test/core/money/money_test.dart` (plain `test(...)` groups, no widget setup).

Cases to cover:
- `toLatinDigits('۱۲۰')` → `'120'`
- `toLatinDigits('١٢٠')` → `'120'` (Arabic-Indic)
- `toLatinDigits('120')` → `'120'` (already ASCII, unchanged)
- `toPersianDigits('1,250')` → `'۱٬۲۵۰'`? **No** — assert
  `toPersianDigits('1250')` → `'۱۲۵۰'` and that a non-digit character such as
  `'/'` in `'1404/01/01'` survives conversion. Separators are plan 008's
  concern, not this one.
- `tryParsePersianInt('۱۲۰')` → `120`
- `tryParsePersianInt(' ۱۲۰ ')` → `120` (whitespace trimmed)
- `tryParsePersianInt('')` → `null`
- `tryParsePersianInt('abc')` → `null`
- `tryParsePersianDouble('۲٫۵')` → `2.5` (Persian decimal separator)
- `tryParsePersianDouble('2.5')` → `2.5`
- `tryParsePersianDouble('')` → `null`
- Round trip: `toLatinDigits(toPersianDigits('9876543210'))` → `'9876543210'`

**Verify**: `flutter test test/core/format/persian_numerals_test.dart` → all pass.

### Step 3: Fix the daily-log screen (the user-visible bug)

In `lib/features/daily_logs/presentation/daily_log_screen.dart`:

- Add `import '../../../core/format/persian_numerals.dart';` alongside the
  existing relative imports.
- In `_save()`, replace `int.tryParse` with `tryParsePersianInt` and both
  `double.tryParse` calls with `tryParsePersianDouble`. The `null` checks and
  the Persian error message stay exactly as they are.

**Verify**: `grep -n "int.tryParse\|double.tryParse" lib/features/daily_logs/presentation/daily_log_screen.dart`
→ no matches.

### Step 4: Fix the flock-create screen

In `lib/features/flocks/presentation/flock_create_screen.dart`, `_create()`:
replace `int.tryParse(_birdsController.text)` with
`tryParsePersianInt(_birdsController.text)` and add the import.

**Verify**: `grep -n "int.tryParse" lib/features/flocks/presentation/flock_create_screen.dart`
→ no matches.

### Step 5: Collapse the two finance copies

In `lib/features/finance/presentation/finance_screen.dart`:
- Delete the private `_parseDigits` method (lines 72-79 in the excerpt above).
- Replace its call site in `_save()` (`final amount = _parseDigits(...)`) with
  `tryParsePersianInt(_amountController.text)`; add the import.

In `lib/features/finance/application/finance_controller.dart`:
- Replace the inline `.split('').map(...)` block inside `formatMoney` with a
  call to `toPersianDigits(...)`; add the import. Keep `formatMoney`'s
  signature and its returned string format (`'<digits> <unit>'`) **exactly**
  the same — plan 008 depends on it.

**Verify**:
```bash
grep -n "_parseDigits" lib/features/finance/presentation/finance_screen.dart   # no matches
grep -n "۰۱۲۳۴۵۶۷۸۹" lib/features/finance/application/finance_controller.dart  # no matches
flutter test test/features/finance                                              # all pass
```

### Step 6: Collapse the Jalali copy

In `lib/core/date/jalali_date_service.dart`: delete the private
`_toPersianDigits` function (lines 39-46) and call the shared
`toPersianDigits` from `formatJalali` instead. Add the import. `formatJalali`'s
output must not change — `test/core/date/jalali_date_service_test.dart` asserts
`formatJalali(DateTime.utc(2026, 3, 21)) == '۱۴۰۵/۰۱/۰۱'` and must keep
passing untouched.

**Verify**: `flutter test test/core/date/jalali_date_service_test.dart` → passes
with no edit to the test file.

### Step 7: Add a regression test for the reported bug

In `test/features/daily_logs/presentation/daily_log_screen_test.dart`, add one
`testWidgets` case alongside the existing one:

- Name it so the bug is obvious, e.g.
  `accepts Persian digits typed on a Persian keyboard`.
- Enter `'۵'` into the mortality field, `'۱۲٫۵'` into feed, `'۳۰'` into water.
- Tap `find.text(AppStrings.save)`.
- Assert the draft reached the controller with `mortalityCount == 5`,
  `feedKg == 12.5`, `waterLiters == 30` — follow whatever fake/controller
  wiring the existing test in that file already uses; do not invent a new one.
- Assert `find.text('مقادیر ثبت‌شده معتبر نیستند')` is `findsNothing`.

**Verify**: `flutter test test/features/daily_logs/presentation/daily_log_screen_test.dart`
→ passes. Then temporarily revert step 3, re-run, confirm the new test
**fails**, and restore step 3.

### Step 8: Full suite

```bash
flutter analyze
flutter test
```

**Verify**: `No issues found!`, `All tests passed!`, **97** tests
(84 existing + 12 new in step 2 + 1 in step 7).
If your step-2 count differs, the total differs — what matters is that no
previously-passing test now fails.

## Test plan

- New `test/core/format/persian_numerals_test.dart` — the 12 cases in step 2.
- New case in `test/features/daily_logs/presentation/daily_log_screen_test.dart`
  — Persian digits accepted end to end (step 7), the regression this plan
  exists for.
- Structural patterns: `test/core/money/money_test.dart` for the pure-Dart
  tests; the existing case in `daily_log_screen_test.dart` for the widget test.
- Verification: `flutter test` → all pass, no existing test edited except the
  one addition.

## Done criteria

ALL must hold:

- [ ] `flutter analyze` exits 0 with `No issues found!`
- [ ] `flutter test` exits 0 with `All tests passed!`
- [ ] `grep -rn "int.tryParse\|double.tryParse" lib/features/` returns no matches
- [ ] `grep -rln "۰۱۲۳۴۵۶۷۸۹" lib/` returns exactly one file:
      `lib/core/format/persian_numerals.dart`
- [ ] `grep -n "0x06f0" lib/core/security/pin_service.dart` still matches —
      the PIN service was **not** touched
- [ ] `test/core/date/jalali_date_service_test.dart` passes with no change to
      the test file (`git diff --stat -- test/core/date/` is empty)
- [ ] No files outside the in-scope list are modified (`git status`)
- [ ] `plans/README.md` status row updated

## STOP conditions

Stop and report back (do not improvise) if:

- Any "Current state" excerpt does not match the live code.
- `test/core/date/jalali_date_service_test.dart` fails after step 6 — that
  means `formatJalali`'s output changed, which is out of scope here.
- You conclude the fix requires touching `lib/core/security/pin_service.dart`.
  It does not, and changing PIN normalisation invalidates stored PIN hashes.
- The new widget test in step 7 passes *before* you apply step 3 — it is then
  not testing what it claims to, and needs rewriting before you continue.
- Any existing finance test fails after step 5 — `formatMoney`'s output format
  must be byte-identical.

## Maintenance notes

- `lib/core/format/persian_numerals.dart` is now the only place digit
  conversion belongs. Any new numeric `TextField` must parse through
  `tryParsePersianInt` / `tryParsePersianDouble`. Worth adding to `CLAUDE.md`
  when someone next edits it.
- `pin_service.dart` keeps its private copy on purpose (hash stability). If it
  is ever consolidated, that change must ship with a PIN re-enrolment path.
- Plan 008 uses `toPersianDigits` for money and dates and will add thousands
  separators on top of it — separators are deliberately **not** in this
  utility yet.
- A reviewer should check that no call site kept a bare `tryParse` and that
  `formatMoney`'s returned string is unchanged.
