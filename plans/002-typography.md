# Plan 002: Ship real Persian font weights and a complete text theme

> phased-delivery: stage=phase-plan planning_baseline=3f4e911e6658b1e25c94dbb918ae225497777cf1 roadmap=unknown status=complete

> **Executor instructions**: Follow this plan step by step. Run every
> verification command and confirm the expected result before moving to the
> next step. If anything in the "STOP conditions" section occurs, stop and
> report — do not improvise. When done, update the status row for this plan
> in `plans/README.md`.
>
> **Drift check (run first)**: `git diff --stat <baseline SHA from plans/README.md>..HEAD -- lib/app/app_theme.dart pubspec.yaml`
> If either file changed since the baseline, compare the "Current state"
> excerpts against the live code before proceeding; on a mismatch, treat it as
> a STOP condition.

## Status

- **Priority**: P1
- **Effort**: S–M
- **Risk**: LOW
- **Depends on**: `plans/001-git-baseline.md`
- **Category**: ui
- **Planned at**: commit `bceae8d`, 2026-08-26

## Why this matters

The app is Persian-only, so its typeface is not decoration — it is the entire
visual surface. Two concrete defects come from the font package it uses:

1. **The bottom navigation renders in a different typeface than the rest of the
   app.** `PersianFonts.vazirTextTheme` maps 13 text styles but omits
   `headlineLarge` and `labelMedium`. Flutter merges a provided `textTheme`
   onto the default Material typography, so any style the package omits keeps
   the default Latin family (Roboto) and falls back per-glyph to whatever
   Persian font the device happens to have. `NavigationBar` styles its
   destination labels with `labelMedium` — so `داشبورد` and `گزارش‌ها` in the
   bottom bar are drawn in a different face from every other word on screen.

2. **There is no bold weight.** The package ships exactly one file per family
   (`Vazir.ttf`, Regular). `AppTheme` asks for `FontWeight.bold` on every
   filled and elevated button, and Material's own `titleLarge`/`titleMedium`
   ask for weight 500. With no bold font file registered, the engine
   synthesises a fake bold — the smeared, slightly-too-heavy look that reads as
   "unpolished" more than any other single thing in a text-heavy app.

It also bundles five font families (~390 KB) of which one is used.

Fixing this is the cheapest large visual improvement available, and plan 010
(the design system) builds its type scale on top of it.

## Current state

`lib/app/app_theme.dart` — the entire theme, 35 lines:

```dart
// lib/app/app_theme.dart:1-35
import 'package:flutter/material.dart';
import 'package:persian_fonts/persian_fonts.dart';

abstract final class AppTheme {
  static ThemeData build() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF1B5E20),
      brightness: Brightness.light,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      textTheme: PersianFonts.vazirTextTheme,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(56),
          textStyle: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size.fromHeight(56),
          textStyle: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(),
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
    );
  }
}
```

The package being replaced, for reference (do not edit it — it lives in the pub
cache):

```dart
// persian_fonts-1.0.6/lib/persian_fonts.dart:5-26
class PersianFonts extends TextStyle {
  static const Vazir = TextStyle(fontFamily: 'Vazir', package: 'persian_fonts');

  static TextTheme vazirTextTheme = TextTheme(
    displayMedium: PersianFonts.Vazir,
    displaySmall: PersianFonts.Vazir,
    displayLarge: PersianFonts.Vazir,
    headlineMedium: PersianFonts.Vazir,
    headlineSmall: PersianFonts.Vazir,
    titleLarge: PersianFonts.Vazir,
    titleMedium: PersianFonts.Vazir,
    titleSmall: PersianFonts.Vazir,
    bodyLarge: PersianFonts.Vazir,
    bodyMedium: PersianFonts.Vazir,
    bodySmall: PersianFonts.Vazir,
    labelLarge: PersianFonts.Vazir,
    labelSmall: PersianFonts.Vazir,
  );
  // ...four more families, all single-weight
}
```

Note what is absent from that list: `headlineLarge`, `labelMedium`,
`titleMedium` is present, `bodySmall` is present. The two missing ones are the
defect.

`pubspec.yaml` — current dependency and flutter section:

```yaml
# pubspec.yaml:26-28
  intl:
  path_provider:
  persian_fonts: ^1.0.6

# pubspec.yaml:43-45
flutter:
  uses-material-design: true
```

Where the theme is consumed (do not change these):

- `lib/app/app.dart:48` — `theme: AppTheme.build()`
- `lib/app/app_shell.dart:40-56` — the `NavigationBar` whose labels are the
  visible symptom.

**Repo conventions to match**: theme code lives in `lib/app/app_theme.dart` as
an `abstract final class` with static members (see the excerpt above — keep
that shape). The project uses `flutter_lints` with `strict-casts`,
`strict-inference` and `strict-raw-types` enabled in `analysis_options.yaml`,
so avoid dynamic and untyped code.

## Commands you will need

| Purpose   | Command                                       | Expected on success      |
|-----------|-----------------------------------------------|--------------------------|
| Install   | `flutter pub get`                             | `Got dependencies!`      |
| Analyze   | `flutter analyze`                             | `No issues found!`       |
| Tests     | `flutter test`                                | `All tests passed!`      |
| One test  | `flutter test test/app/app_theme_test.dart`   | all pass                 |

**Toolchain note**: if `flutter` fails with
`shared.sh: line 5: $'\r': command not found`, use the Windows toolchain:
`cmd.exe /c "cd /d C:\Users\Mobina\Desktop\Projects\Flutter\Poultryfarm && flutter analyze"`.
`flutter analyze` takes ~140s; it has not hung.

## Scope

**In scope** (the only files you should create or modify):
- `pubspec.yaml` — remove the `persian_fonts` dependency, add a `fonts:` section
- `assets/fonts/` — new directory for the font files
- `lib/app/app_theme.dart` — build the text theme locally
- `test/app/app_theme_test.dart` — create

**Out of scope** (do NOT touch, even though they look related):
- Every screen under `lib/features/*/presentation/` — this plan changes the
  theme only. Restyling screens is plan 010's job and doing it here makes both
  changes unreviewable.
- `lib/app/app.dart` — it already calls `AppTheme.build()`; the call site does
  not change.
- Colours. `ColorScheme.fromSeed(seedColor: Color(0xFF1B5E20))` stays exactly
  as it is in this plan; the palette is plan 010's decision.
- The `persian_fonts` package in the pub cache.

## Git workflow

- Branch: `advisor/002-typography`
- One commit; message style is Conventional Commits (see `git log`), e.g.
  `fix(ui): bundle Vazirmatn weights and complete the Persian text theme`
- Do NOT push or open a PR.

## Steps

### Step 1: Obtain the Vazirmatn font files

Vazirmatn is the actively maintained successor to Vazir by the same author
(rastikerdar), under the SIL Open Font License, and it ships separate weight
files plus Persian digit support.

Create `assets/fonts/` and place exactly these three static (non-variable)
files in it:

- `Vazirmatn-Regular.ttf`
- `Vazirmatn-Medium.ttf`
- `Vazirmatn-Bold.ttf`

Get them from the official release archive at
`https://github.com/rastikerdar/vazirmatn/releases` (the `vazirmatn-v*.zip`
archive contains a `fonts/ttf/` directory with these exact filenames).

Also copy the font's `OFL.txt` license file to `assets/fonts/OFL.txt` — the
licence requires it to be distributed with the fonts.

**If you have no network access**, this is a STOP condition — see STOP
conditions. Do not substitute a different font, and do not try to extract the
single-weight `Vazir.ttf` out of the pub cache as a stand-in: the missing bold
weight is half of what this plan fixes.

**Verify**:
```bash
ls -la assets/fonts/
```
→ four files: three `.ttf` files each larger than 50 KB, and `OFL.txt`.

### Step 2: Declare the fonts and drop the package

In `pubspec.yaml`, delete this line from `dependencies:`:

```yaml
  persian_fonts: ^1.0.6
```

and replace the `flutter:` section at the bottom of the file with:

```yaml
flutter:
  uses-material-design: true

  fonts:
    - family: Vazirmatn
      fonts:
        - asset: assets/fonts/Vazirmatn-Regular.ttf
          weight: 400
        - asset: assets/fonts/Vazirmatn-Medium.ttf
          weight: 500
        - asset: assets/fonts/Vazirmatn-Bold.ttf
          weight: 700
```

**Verify**:
```bash
flutter pub get
grep -c persian_fonts pubspec.yaml
```
→ `flutter pub get` prints `Got dependencies!`; `grep -c` prints `0`.

### Step 3: Build the text theme locally, covering every style

Rewrite `lib/app/app_theme.dart`. Keep the class shape, the colour scheme and
the button/input themes exactly as they are; change only how `textTheme` is
produced.

The key move: instead of a hand-written map of styles (which is how the package
introduced the gap in the first place), use `TextTheme.apply` on the ambient
Material text theme, which touches **every** style including the two that were
missing:

```dart
import 'package:flutter/material.dart';

abstract final class AppTheme {
  /// The single font family for the whole app. Persian-only UI, so there is
  /// no Latin fallback family by design.
  static const fontFamily = 'Vazirmatn';

  static ThemeData build() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF1B5E20),
      brightness: Brightness.light,
    );

    final base = ThemeData(useMaterial3: true, colorScheme: colorScheme);

    return base.copyWith(
      textTheme: base.textTheme.apply(fontFamily: fontFamily),
      primaryTextTheme: base.primaryTextTheme.apply(fontFamily: fontFamily),
      // ... keep materialTapTargetSize, visualDensity, filledButtonTheme,
      //     elevatedButtonTheme and inputDecorationTheme exactly as they are
      //     today, but add `fontFamily: fontFamily` to the two button
      //     `textStyle`s so the bold weight resolves to the real Bold file.
    );
  }
}
```

Requirements for the finished file:

- No `import 'package:persian_fonts/persian_fonts.dart';`.
- `ThemeData.fontFamily` is **also** set to `fontFamily`, so widgets that build
  a `TextStyle` from scratch (rather than from the text theme) still get
  Vazirmatn.
- The two button `textStyle`s keep `fontWeight: FontWeight.bold` and gain
  `fontFamily: fontFamily`.
- `materialTapTargetSize`, `visualDensity`, `inputDecorationTheme` and the
  `minimumSize: Size.fromHeight(56)` on both button themes are unchanged.

**Verify**:
```bash
grep -c persian_fonts lib/app/app_theme.dart   # → 0
flutter analyze                                 # → No issues found!
```

### Step 4: Lock the fix with a test

Create `test/app/app_theme_test.dart`. Model its structure on the existing
widget tests — see `test/features/settings/settings_screen_test.dart` for the
`testWidgets` + `MaterialApp` shape this repo uses.

The test must assert, on `AppTheme.build()`:

1. **Every** `TextTheme` style has `fontFamily == 'Vazirmatn'`. Check the full
   list explicitly so a future regression on any single style fails loudly:
   `displayLarge, displayMedium, displaySmall, headlineLarge, headlineMedium,
   headlineSmall, titleLarge, titleMedium, titleSmall, bodyLarge, bodyMedium,
   bodySmall, labelLarge, labelMedium, labelSmall`.
   `headlineLarge` and `labelMedium` are the two that regressed before — a
   comment in the test should say so.
2. `theme.filledButtonTheme.style?.textStyle?.resolve({})?.fontFamily` is
   `'Vazirmatn'` and its `fontWeight` is `FontWeight.bold`.

**Verify**:
```bash
flutter test test/app/app_theme_test.dart
```
→ all pass. Then deliberately break it once: temporarily change `fontFamily` in
`app_theme.dart` to `'Nope'`, re-run, confirm the test **fails**, then revert.
A test that cannot fail is not a test.

### Step 5: Full suite

```bash
flutter analyze
flutter test
```

**Verify**: `No issues found!` and `All tests passed!` with **85** tests
(84 existing + 1 new).

## Test plan

- New file `test/app/app_theme_test.dart`, two tests:
  - `every text theme style uses the Persian font family` — the 15-style
    check, with `headlineLarge` and `labelMedium` called out in a comment as
    the previously-missing pair.
  - `filled buttons use the bold Persian weight` — family and weight on the
    resolved button text style.
- Structural pattern to follow: `test/features/settings/settings_screen_test.dart`.
- Verification: `flutter test` → 85 pass.

## Done criteria

ALL must hold:

- [ ] `flutter analyze` exits 0 with `No issues found!`
- [ ] `flutter test` exits 0, `All tests passed!`, 85 tests
- [ ] `grep -rn "persian_fonts" lib pubspec.yaml` returns no matches
- [ ] `ls assets/fonts/` shows `Vazirmatn-Regular.ttf`, `Vazirmatn-Medium.ttf`,
      `Vazirmatn-Bold.ttf`, `OFL.txt`
- [ ] `grep -n "Vazirmatn" pubspec.yaml` shows the family and all three weights
- [ ] `git status --porcelain` lists only: `pubspec.yaml`, `pubspec.lock`,
      `lib/app/app_theme.dart`, `test/app/app_theme_test.dart`, `assets/fonts/*`
- [ ] `plans/README.md` status row updated

## STOP conditions

Stop and report back (do not improvise) if:

- **You cannot download the Vazirmatn font files** (no network, blocked host).
  Report that step 1 is blocked and stop. Do not ship a different font, do not
  vendor the single-weight `Vazir.ttf` from the pub cache, and do not fall back
  to a Google Fonts network dependency — this is an offline-first app that must
  bundle its own faces.
- `lib/app/app_theme.dart` does not match the "Current state" excerpt.
- Any existing test fails after step 3. Some widget tests match on rendered
  text; a font swap should not affect them, so a failure means something real
  broke. Report the failing test name and its output.
- `flutter pub get` fails after removing `persian_fonts` — that would mean
  something else imports it. Check with
  `grep -rn "persian_fonts" lib test` and report.

## Maintenance notes

- **Never reintroduce a hand-written `TextTheme(...)` map.** That is exactly
  how `headlineLarge` and `labelMedium` were lost. `TextTheme.apply` covers new
  styles automatically when Flutter adds them; an explicit map does not.
- Plan 010 (design system) builds its type scale on this theme. It should
  adjust sizes and weights via `copyWith` on the styles produced here, not by
  replacing the family wiring.
- If a future screen needs a numeric-tabular look for money columns, Vazirmatn
  has a `fontFeatures: [FontFeature.tabularFigures()]` option worth using
  rather than a second font.
- A reviewer should check that `pubspec.yaml`'s `fonts:` weights (400/500/700)
  match the actual files — a mismatch here silently produces synthetic weights
  again, which is the bug this plan fixes.
