# Plan 010: Build the "flock card" design system and rebuild the screens on it

> phased-delivery: stage=phase-plan planning_baseline=9fa3b5e59f2258dff6261e62939004e5108c5a63 roadmap=unknown status=complete

> **Executor instructions**: Follow this plan step by step. Run every
> verification command and confirm the expected result before moving to the
> next step. If anything in the "STOP conditions" section occurs, stop and
> report — do not improvise. When done, update the status row for this plan
> in `plans/README.md`.
>
> **This plan specifies an exact visual direction.** Do not substitute your own
> colours, radii, fonts, or spacing. Every value you need is written below. If
> a value you need is missing, that is a STOP condition, not an invitation to
> invent one.
>
> **Drift check (run first)**: `git diff --stat <baseline SHA from plans/README.md>..HEAD -- lib/app lib/features`
> Compare the "Current state" excerpts against the live code before
> proceeding; on a mismatch, treat it as a STOP condition.

## Status

- **Priority**: P2
- **Effort**: L (multi-day)
- **Risk**: LOW functionally, HIGH visually — this changes how every screen looks
- **Depends on**: `plans/002-typography.md` (font family and weights),
  `plans/008-money-and-jalali-display.md` (formatted values to display),
  `plans/009-persian-error-messages.md` (Persian copy in place)
- **Category**: ui
- **Planned at**: commit `bceae8d`, 2026-08-26

## Why this matters

The app currently has a 35-line theme (a seeded colour, a button height, an
input border) and no shared components. Every screen hand-rolls its own card
and its own spacing: `dashboard_screen.dart:253-272` and
`reports_screen.dart:118-128` are two near-identical private `_card` builders
that have already drifted apart. Spacing is inline `SizedBox(height: 12)`,
`16`, `20`, `24` chosen ad hoc. There is no type scale, no metric component, no
empty-state component, no state styling.

The result reads as an unstyled prototype — which is exactly what it is.

There is also a specific brief this app has never been designed against. The
product spec (`docs/superpowers/specs/2026-08-11-broiler-farm-app-design.md` §7,
"Glove-friendly rules") states:

> - Primary targets are approximately 56–64 dp or larger.
> - Use high contrast and strong hierarchy for outdoor visibility.
> - Use one metric per card and avoid dense tables.
> - Prefer steppers, presets, recent values, and numeric keypads.
> - Do not require swipe-only, drag, long-press, or tiny-icon interactions.
> - Use icon plus Persian text for critical actions.
> - Preserve usability under device font scaling.

None of that is implemented. This plan implements it as a real design system
and rebuilds the six existing screens on top of it.

---

## The design direction

Read this section fully before writing any code. It is the specification; the
steps below are the mechanics.

### The subject, and where the design comes from

The user is a broiler farmer in Iran, standing inside a poultry house: bright
daylight through the vents or dim overhead bulbs, dust, gloves or dirty hands,
phone in one hand. The job the screen has to do is: **record today's numbers in
under a minute, and show whether the flock is on track.**

The artifact this app replaces is the **کارت گله** — the ruled paper flock card
pinned up in the shed, one row per day, columns for تلفات / دان / آب / دما. That
is the design's anchor: this app is a ledger, not a dashboard.

The organising fact of a broiler farmer's world is the **day of the cycle**.
A broiler cycle runs roughly 42 days from day-old chick to sale, and the day
number determines the feed phase, the expected weight, and the vaccination
window. "روز ۲۳" is meaningful in a way that "this month" is not.

### Signature element: the day band

The one memorable element, and the only saturated area on any screen: a
full-bleed band at the top of the dashboard showing the day of the cycle, a
thin cycle-progress rule, and today's logging status.

```
┌────────────────────────────────────────────────┐
│  ▓▓▓▓▓▓▓▓▓▓ AMBER, full bleed ▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓  │
│                                                │
│                        ۲۳                      │  ← 64sp, weight 900
│                   روز از ۴۲                    │  ← 15sp, 70% white
│  ────────────────────────────·················  │  ← progress rule, 3dp
│                                                │
│  ● امروز ثبت نشده                   ثبت امروز →│  ← status + action
└────────────────────────────────────────────────┘
```

Everything else on every screen is paper and ink. Boldness is spent here and
nowhere else.

### The aesthetic risk, and its justification

**No elevation. No soft cards. Ruled lines instead.** Material 3's default is
rounded, elevated, shadowed cards; this design rejects them for hairline rules
and a 4dp radius, because (a) shadows are invisible in direct sunlight while
rules are not, and (b) the paper flock card being replaced is ruled, not
carded. If a reviewer says "this doesn't look like Material" — correct, and
deliberate.

### Colour tokens

Warm paper against cool galvanised steel, with one heat-lamp amber. Pure white
glares in sunlight; mid-tones lose contrast. Use these exact values:

| Token           | Hex       | Role |
|-----------------|-----------|------|
| `paper`         | `#FAF7F0` | app background — warm paper white |
| `paperRaised`   | `#FFFFFF` | ledger rows and input fields sitting on `paper` |
| `ink`           | `#17140F` | primary text — warm near-black |
| `inkMuted`      | `#46525E` | secondary text, labels — galvanised steel, deliberately cool against the warm paper |
| `rule`          | `#DDD6C9` | hairline dividers, input borders |
| `amber`         | `#A85C00` | primary actions, the day band — heat lamp |
| `amberDeep`     | `#8F4E00` | pressed state, and the fallback if white-on-`amber` fails contrast |
| `pine`          | `#2D6A4F` | positive: profit, healthy, completed |
| `rust`          | `#9B1C1C` | negative: loss, overdue, mortality alerts, errors |
| `onAmber`       | `#FFFFFF` | text on `amber` / `amberDeep` |

Contrast requirements you must verify in step 2:
- `ink` on `paper` ≥ 12:1
- `inkMuted` on `paper` ≥ 4.5:1
- `onAmber` on `amber` ≥ 4.5:1 — **if it is not, use `amberDeep` as the band
  background instead** and say so in your report
- `pine` and `rust` on `paper` ≥ 4.5:1

This is a single light theme. **Do not add a dark theme.** The app is used in
daylight and under shed lighting; a dark mode is a decision the product owner
has not made, and shipping one untested is worse than not having one.

### Typography

**One family, extreme weight and scale contrast.** Vazirmatn (bundled by plan
002) at 400 / 500 / 700, plus **900 (Black)** which this plan adds for the day
number. Persian typography carries hierarchy through weight and size; pairing
two Persian families almost always looks worse than using one well.

| Role        | Size | Weight | Line height | Use |
|-------------|------|--------|-------------|-----|
| `dayNumber` | 64   | 900    | 1.0         | the day band's number, nothing else |
| `metric`    | 32   | 700    | 1.1         | the value in a metric row |
| `title`     | 20   | 700    | 1.3         | screen and section titles |
| `body`      | 17   | 400    | 1.6         | body text — 17, not 14; this is read at arm's length |
| `label`     | 14   | 500    | 1.3         | the small label above a metric, `inkMuted` |
| `action`    | 18   | 700    | 1.2         | button text |

**Every numeral in the app uses tabular figures**
(`fontFeatures: [FontFeature.tabularFigures()]`) so ledger columns align. This
is the detail that makes a ledger look like a ledger.

Line height is generous because Persian script has tall ascenders and descenders
that collide at Material's default 1.4.

### Spacing, radius, targets

A 4dp base scale — use only these: `4, 8, 12, 16, 24, 32, 48`. No other spacing
value may appear in the rebuilt screens.

- Radius: `4` everywhere. Not 8, not 12, not `StadiumBorder`. Near-square reads
  as an instrument, not a consumer app.
- Screen padding: `16` horizontal.
- Primary action height: `64`. Secondary: `56`. Minimum tap target: `56` — this
  is the spec's glove rule and it is not negotiable.
- Hairline rules: `1` logical pixel, colour `rule`.

### Motion

One animation in the entire app: the day band's progress rule animates from 0
to its value over 400ms on first build, respecting
`MediaQuery.disableAnimations`. Nothing else animates. Gloved farmers do not
need micro-interactions, and every additional animation makes the app feel less
like an instrument.

### Copy rules

- Sentence case, plain verbs, no exclamation marks.
- A button says what happens: `ثبت امروز`, not `تایید`.
- The same action keeps the same name everywhere — if the button says
  `ذخیره`, the confirmation says `ذخیره شد`.
- Empty states are invitations with an action, never just a sentence.
- Errors say what happened and what to do; they do not apologise.

---

## Current state

**The whole theme today** — `lib/app/app_theme.dart` (after plan 002 it has the
Vazirmatn wiring; the colour and component parts below are unchanged):

```dart
    final colorScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF1B5E20),
      brightness: Brightness.light,
    );
```

**The duplicated card** — `lib/features/dashboard/presentation/dashboard_screen.dart:253-272`:

```dart
  Widget _card(
    BuildContext context, {
    required String title,
    required Widget child,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            child,
          ],
        ),
      ),
    );
  }
```

and its drifted twin — `lib/features/reports/presentation/reports_screen.dart:118-128`:

```dart
  Widget _card(BuildContext context, String title, List<Widget> children) => Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            ...children.map((child) => Padding(padding: const EdgeInsets.only(bottom: 4), child: child)),
          ]),
        ),
      );
```

**The screens to rebuild** (six files, ~700 lines total):

- `lib/features/dashboard/presentation/dashboard_screen.dart` (273 lines)
- `lib/features/reports/presentation/reports_screen.dart` (129)
- `lib/features/daily_logs/presentation/daily_log_screen.dart` (127)
- `lib/features/settings/presentation/settings_screen.dart` (105)
- `lib/features/flocks/presentation/flock_create_screen.dart` (82)
- `lib/features/flocks/presentation/flock_history_screen.dart` (48)
- `lib/features/onboarding/presentation/onboarding_screen.dart` (108)
- `lib/features/licensing/presentation/license_activation_screen.dart` (84)

**The data available for the day band.** `Flock` carries `arrivalDate`
(`lib/features/flocks/domain/flock_models.dart:56`), so day-of-cycle is
`todayUtcDay.difference(utcDayKey(flock.arrivalDate)).inDays + 1`
(`utcDayKey` comes from plan 004). **There is no cycle-length field anywhere in
the schema** — see step 4 for how to handle that without a migration.

**Repo conventions to match**: screens are `StatefulWidget`/`StatelessWidget`
under `presentation/`, receiving controllers as constructor parameters; RTL is
applied once globally in `lib/app/app.dart:56-59`, so **never add a per-screen
`Directionality`** (`CLAUDE.md` is explicit); no Riverpod providers.

## Commands you will need

| Purpose      | Command                                                | Expected on success |
|--------------|--------------------------------------------------------|---------------------|
| Analyze      | `flutter analyze`                                      | `No issues found!`  |
| Tests        | `flutter test`                                         | `All tests passed!` |
| One screen   | `flutter test test/features/dashboard`                 | all pass            |
| Acceptance   | `flutter test test/integration_full_v1_flow_test.dart` | passes              |

**Toolchain note**: if `flutter` fails with
`shared.sh: line 5: $'\r': command not found`, use the Windows toolchain:
`cmd.exe /c "cd /d C:\Users\Mobina\Desktop\Projects\Flutter\Poultryfarm && flutter test"`.

## Suggested executor toolkit

- If a `frontend-design` skill is available in your environment, read it before
  step 3 — but the direction above wins over any general guidance it gives.
- Read `docs/superpowers/specs/2026-08-11-broiler-farm-app-design.md` §7 in
  full before rebuilding the dashboard; it lists the daily-logging flow this
  design has to serve.

## Scope

**In scope**:
- `lib/app/app_theme.dart` — tokens and component themes
- `lib/app/design/` (create) — the shared component library
- `lib/app/app_strings.dart` — strings extracted from the rebuilt screens
- The eight screen files listed under "Current state"
- `lib/app/app_shell.dart` — navigation bar styling only
- `assets/fonts/Vazirmatn-Black.ttf` + its `pubspec.yaml` entry
- All matching widget tests under `test/`
- New `test/app/design/` for component tests

**Out of scope** (do NOT touch, even though they look related):
- **Any controller, repository, domain model, or database file.** This plan
  changes presentation only. If a screen needs data it cannot get, that is a
  STOP condition — do not add a repository method.
- **Navigation structure.** The app keeps its two tabs (داشبورد, گزارش‌ها) and
  its existing push-based sub-screens. The spec's four-tab shell is a separate
  decision that changes routing and every screen's entry point; it is not part
  of this plan.
- **New features.** No income entry, no backup UI, no lock screen, no schedule
  editing — plans 012 through 016. If a rebuilt screen has an obvious hole
  (e.g. no way to record income), leave the hole.
- Adding a dark theme.
- Adding any animation beyond the single one specified.

## Git workflow

- Branch: `advisor/010-design-system`
- **Commit after every step.** This is a large diff; per-step commits are what
  make it reviewable and revertable. Message style Conventional Commits, e.g.
  `feat(design): add colour and type tokens`, then
  `refactor(dashboard): rebuild on the design system`.
- Do NOT push or open a PR.

## Steps

### Step 1: Add the display weight

Add `assets/fonts/Vazirmatn-Black.ttf` (weight 900) from the same Vazirmatn
release plan 002 used, and register it in `pubspec.yaml` alongside the existing
three weights:

```yaml
        - asset: assets/fonts/Vazirmatn-Black.ttf
          weight: 900
```

**Verify**: `flutter pub get` → `Got dependencies!`; `ls assets/fonts/` shows
four `.ttf` files.

### Step 2: Tokens

Create `lib/app/design/tokens.dart` containing:

- `abstract final class AppColors` — a `static const Color` for each of the ten
  colour tokens in the table above, named exactly as the table names them.
- `abstract final class AppSpacing` — `static const double` for
  `xs = 4, sm = 8, md = 12, lg = 16, xl = 24, xxl = 32, xxxl = 48`, plus
  `screenPadding = 16`, `radius = 4`, `targetPrimary = 64`,
  `targetSecondary = 56`, `targetMin = 56`.
- `abstract final class AppTypography` — a `static const TextStyle` per type
  role in the table above, each with its size, weight, height, and
  `fontFeatures: [FontFeature.tabularFigures()]`.

Then write `test/app/design/contrast_test.dart` asserting the contrast
requirements listed in the colour section. Compute relative luminance per WCAG
(`(L1 + 0.05) / (L2 + 0.05)`); Flutter's `Color.computeLuminance()` gives you
`L` directly, so the ratio is a three-line helper.

**Verify**: `flutter test test/app/design/contrast_test.dart` → all pass. If
the `onAmber`-on-`amber` assertion fails, switch the day band to `amberDeep`
per the colour section and note it in your report.

### Step 3: Wire the tokens into `ThemeData`

Rewrite `AppTheme.build()` to construct the `ColorScheme` from the tokens
instead of `ColorScheme.fromSeed`:

```dart
    const colorScheme = ColorScheme.light(
      primary: AppColors.amber,
      onPrimary: AppColors.onAmber,
      surface: AppColors.paper,
      onSurface: AppColors.ink,
      error: AppColors.rust,
      // ...fill the rest from the token table; do not leave any role to default
    );
```

Also set, in the same theme:
- `scaffoldBackgroundColor: AppColors.paper`
- `dividerTheme` — colour `rule`, thickness 1, space 0
- `cardTheme` — elevation **0**, colour `paperRaised`, `RoundedRectangleBorder`
  radius 4 with a 1px `rule` border
- `filledButtonTheme` / `elevatedButtonTheme` — `minimumSize: Size.fromHeight(AppSpacing.targetPrimary)`,
  radius 4, `AppTypography.action`
- `inputDecorationTheme` — `OutlineInputBorder` radius 4 with a `rule` border,
  `filled: true`, `fillColor: paperRaised`, content padding 16, and a focused
  border in `amber` at 2px
- `navigationBarTheme` — `paperRaised` background, `amber` indicator,
  `AppTypography.label` for labels, `elevation: 0`, a 1px top `rule`
- `appBarTheme` — `paper` background, `elevation: 0`, `scrolledUnderElevation: 0`,
  `AppTypography.title` for the title, `centerTitle: false`
- keep `textTheme` wired to Vazirmatn as plan 002 left it, with each role
  overridden from `AppTypography`

**Verify**: `flutter analyze` → `No issues found!`; `flutter test` → the
existing suite still passes (screens are unchanged so far, only restyled).

### Step 4: The day band

Create `lib/app/design/day_band.dart`.

```dart
/// The signature element: day of the broiler cycle, cycle progress, and
/// today's logging status. The only saturated surface in the app.
final class DayBand extends StatelessWidget {
  const DayBand({
    required this.dayOfCycle,
    required this.cycleLength,
    required this.loggedToday,
    required this.onLogToday,
    super.key,
  });
```

Layout, matching the wireframe in the direction section:
- Full-bleed `amber` container, padding `24` vertical / `16` horizontal.
- Day number in `AppTypography.dayNumber`, `onAmber`.
- `روز از ۴۲` beneath in `AppTypography.label` at 70% `onAmber` opacity —
  digits through `toPersianDigits` (plan 003).
- Progress rule: a 3dp bar, `onAmber` at 30% for the track and full `onAmber`
  for the fill, `dayOfCycle / cycleLength` clamped to `0..1`. This is the one
  animation: `TweenAnimationBuilder` over 400ms, skipped when
  `MediaQuery.of(context).disableAnimations` is true.
- Status row: a dot (`rust` when not logged, `onAmber` when logged) plus
  `امروز ثبت نشده` / `امروز ثبت شد`, and a `ثبت امروز` action at `targetPrimary`
  height when not logged.

**On `cycleLength`**: there is no such field in the schema, and this plan may
not add one. Define `const defaultBroilerCycleDays = 42;` in
`lib/app/design/tokens.dart` with a comment explaining it is a display default
until a per-flock cycle length exists, and pass it from the dashboard. Do
**not** add a database column.

**On `dayOfCycle` past the cycle**: a farmer may run past day 42. Clamp the
progress bar at 1.0 but keep showing the real day number — `روز ۴۵ از ۴۲` is
information, not an error. Test this case.

**Verify**: `flutter test test/app/design/day_band_test.dart` (write it) →
covers: day 1, mid-cycle, day > cycleLength, logged vs not-logged states, and
that the action is at least 56dp tall.

### Step 5: The rest of the component library

In `lib/app/design/`, create these, each with a widget test in
`test/app/design/`:

- `metric_row.dart` — `MetricRow({label, value, tone})`: `label` in
  `AppTypography.label`/`inkMuted` above `value` in `AppTypography.metric`,
  `tone` selecting `ink` (default), `pine` (positive) or `rust` (negative).
  One metric per row — this is the spec's "one metric per card" rule.
- `ledger_row.dart` — `LedgerRow({date, cells})`: a ruled row with a Jalali
  date on the leading side and right-aligned tabular values. Hairline `rule`
  divider beneath, no card, no elevation.
- `section.dart` — `Section({title, children})`: replaces both `_card`
  implementations. Title in `AppTypography.title`, `12` gap, children, a `rule`
  divider, `24` bottom margin. **Flat — no `Card`, no elevation.**
- `empty_state.dart` — `EmptyState({message, actionLabel, onAction})`: centred
  message in `body`, then a primary action at `targetPrimary`. Every empty
  state in the app must offer an action (copy rule).
- `number_field.dart` — a labelled numeric input at `targetSecondary` height
  using `tryParsePersianInt`/`tryParsePersianDouble` (plan 003), with the unit
  as a suffix (`قطعه`, `کیلوگرم`, `لیتر`, `درجه`) and a Persian numeric keyboard
  (`TextInputType.numberWithOptions(decimal: true)`).
- `primary_action.dart` — a full-width `FilledButton` at `targetPrimary` with
  icon + Persian text (the spec's "icon plus Persian text" rule), and a busy
  state that disables the button and shows a spinner in place of the icon —
  this is the double-tap guard several screens currently lack.

**Verify**: `flutter test test/app/design` → all pass; `flutter analyze` clean.

### Step 6: Rebuild the dashboard

Replace `dashboard_screen.dart`'s body with the design system. Target layout:

```
┌──────────────────────────────────────────┐
│ [DayBand — amber, full bleed]            │
├──────────────────────────────────────────┤
│ گله فعال                                  │  ← Section
│   پرندگان زنده         ۹٬۴۲۰             │  ← MetricRow
│   تلفات تجمعی            ۸۰             │  ← MetricRow (rust when > 0)
│   دان به ازای هر پرنده  ۱٫۸ کیلوگرم      │  ← MetricRow
│ ────────────────────────────────────────  │
│ عملیات                                    │  ← Section
│   [icon] ثبت روزانه                    ←  │  ← 64dp rows
│   [icon] مالی                          ←  │
│   [icon] تاریخچه گله‌ها                 ←  │
│   [icon] ایجاد گله جدید                ←  │
│ ────────────────────────────────────────  │
│ یادآوری‌ها                                │  ← Section, rust dot if overdue
│ ────────────────────────────────────────  │
│ خلاصه مالی                                │  ← Section
│   سود           ۱٬۲۵۰٬۰۰۰ تومان          │  ← pine if ≥0, rust if <0
└──────────────────────────────────────────┘
```

Rules for this rebuild:
- Delete the private `_card` and `_actionTile`; use `Section` and the action
  row component.
- Compute `dayOfCycle` from `flock.arrivalDate` using `utcDayKey` (plan 004).
- `loggedToday` — the `DashboardState` does not currently expose it. **Do not
  add a repository method.** Derive it from data already on the state if
  possible; if it is not derivable, pass `loggedToday: false` with a `// TODO`
  naming the plan that should supply it, and say so in your report.
- Money through `formatMoney` (plan 008); profit uses `pine`/`rust` by sign.
- Empty state uses `EmptyState` with the existing copy
  (`هنوز گله‌ای ثبت نشده است` / `ایجاد اولین گله`).
- The `chevron_left` trailing icons (`dashboard_screen.dart:178`) become
  `Icons.arrow_back` sized 24 — under a global RTL `Directionality`,
  `arrow_back` already points the correct way, and `chevron_left` at default
  size violates the "no tiny icons" rule.

**Verify**: `flutter test test/features/dashboard` → passes. Existing
assertions (`find.text('ثبت روزانه')`, `find.byTooltip('حساب مزرعه')`, etc.)
must still pass — if a rebuild breaks one, the copy changed and you should keep
the original copy rather than editing the test.

### Step 7: Rebuild the remaining seven screens

Same treatment, one commit each, in this order (simplest first, so the
components are proven before the harder screens):

1. `flock_history_screen.dart` — `LedgerRow` per flock, `EmptyState` when empty.
2. `flock_create_screen.dart` — `NumberField`, `PrimaryAction` with busy state.
3. `daily_log_screen.dart` — the most important screen in the app. Jalali date
   at the top (plan 008 added it), one `NumberField` per value with its unit
   suffix, `PrimaryAction` at 64dp. The spec calls for steppers and presets;
   implement **±1 / ±10 stepper buttons beside the mortality field only** —
   it is the field most often filled with gloves, and the one where a typo is
   most costly. Do not add steppers to the other fields.
4. `settings_screen.dart` — `Section` per group; keep the existing controls and
   their behaviour exactly (plan 007 wired them).
5. `reports_screen.dart` — delete its `_card`; `Section` + `MetricRow`;
   the period selector becomes a `SegmentedButton` at `targetSecondary` height
   rather than a dropdown (five options, all reachable without a menu).
6. `onboarding_screen.dart` — full-bleed `amber` header with the app name, then
   the fields. This is the first thing a farmer ever sees; it should look
   deliberate.
7. `license_activation_screen.dart` — plain `Section` + field + `PrimaryAction`.

**Verify** after each: `flutter test test/features/<that feature>` → passes.

### Step 8: Extract the strings

The rebuilt screens contain ~120 inline Persian literals. Move every
user-facing string into `lib/app/app_strings.dart`, grouped by screen with a
comment header per group. Keep the existing three constants unchanged
(`test/smoke_test.dart` asserts them).

**Verify**:
```bash
grep -rnP "'[^']*[\x{0600}-\x{06FF}][^']*'" lib/features/*/presentation/ | wc -l
```
→ 0 (all Persian literals now come from `AppStrings`).

### Step 9: Accessibility and scaling floor

The spec requires usability under device font scaling. Add
`test/app/design/scaling_test.dart` that pumps the dashboard and the daily-log
screen at `textScaler: TextScaler.linear(1.5)` and `2.0` and asserts no
overflow — in a widget test, a `RenderFlex` overflow emits an exception that
fails the test, so simply pumping and settling is the assertion.

Fix any overflow found by allowing text to wrap or the row to become a `Column`
at large scales. Do **not** fix it by shrinking the type scale.

**Verify**: `flutter test test/app/design/scaling_test.dart` → passes at both
scales.

### Step 10: Full suite

```bash
flutter analyze
flutter test
flutter test test/integration_full_v1_flow_test.dart
```

**Verify**: `No issues found!`, `All tests passed!`, acceptance test passes.

## Test plan

- `test/app/design/contrast_test.dart` — every contrast requirement in the
  colour table.
- `test/app/design/day_band_test.dart` — day 1, mid-cycle, past cycle end,
  logged/not-logged, 56dp minimum target.
- One widget test per component in `test/app/design/`.
- `test/app/design/scaling_test.dart` — no overflow at 1.5× and 2.0×.
- Every existing screen test must still pass **unedited** except where a
  parameter signature changed. Existing assertions are the contract that the
  rebuild did not change behaviour — if one fails, the rebuild is wrong, not
  the test.
- Verification: `flutter test` → all pass.

## Done criteria

ALL must hold:

- [ ] `flutter analyze` exits 0 with `No issues found!`
- [ ] `flutter test` exits 0 with `All tests passed!`
- [ ] `flutter test test/integration_full_v1_flow_test.dart` passes
- [ ] `grep -rn "Card(" lib/features/*/presentation/` returns no matches
      (all replaced by `Section` / `LedgerRow`)
- [ ] `grep -rn "SizedBox(height:" lib/features/*/presentation/` shows only
      values from the spacing scale (4, 8, 12, 16, 24, 32, 48)
- [ ] `grep -rn "Color(0x" lib/features/` returns no matches — colours come
      only from `AppColors`
- [ ] `grep -rn "ColorScheme.fromSeed" lib/` returns no matches
- [ ] The Persian-literal grep in step 8 returns 0
- [ ] `grep -rn "Directionality" lib/features/` returns no matches (RTL stays
      global)
- [ ] Contrast and scaling tests exist and pass
- [ ] No controller, repository, domain, or database file is modified
      (`git status` — check `lib/core/database/`, `lib/features/*/data/`,
      `lib/features/*/domain/`, `lib/features/*/application/` are all clean)
- [ ] `plans/README.md` status row updated

## STOP conditions

Stop and report back (do not improvise) if:

- Plans 002, 008 or 009 have not landed — check
  `ls assets/fonts/`, `ls lib/core/money/money_format.dart`, and
  `grep -c error lib/app/app_strings.dart`.
- **A screen needs data the current controllers do not expose.** `loggedToday`
  on the dashboard is the known case and step 6 tells you what to do; if you
  find a second one, report it. Adding a repository or controller method is out
  of scope and would make this diff unreviewable.
- A contrast assertion fails for a token other than `onAmber`/`amber`. The
  palette is specified; a failure means a value was mistyped. Re-check against
  the table before changing any hex value.
- An existing screen test fails and the only way to make it pass is to change
  its assertion. That means the rebuild changed behaviour or copy — report
  which, and restore the original behaviour instead.
- Font scaling at 2.0× cannot be made to fit without reducing the type scale.
  Report it; the type scale is a deliberate choice for outdoor readability and
  shrinking it defeats the plan.
- You are tempted to add a fifth or sixth colour, a second font family, an
  additional animation, or a different radius. The direction is deliberately
  narrow. Report what you think is missing rather than adding it.

## Maintenance notes

- **The design direction in this file is the source of truth.** New screens
  (plans 012–016) must build on `lib/app/design/` and use only these tokens. It
  is worth copying the colour, type and spacing tables into `CLAUDE.md` once
  this lands, so future work inherits them without reading this plan.
- Deliberately deferred, in priority order:
  - **The four-tab shell** from spec §7 (داشبورد / ثبت روزانه / مالی / گله و
    برنامه‌ها). This plan keeps two tabs. Doing the shell after the design
    system means the new tabs are built on components that already exist.
  - **A Jalali date picker** — plan 008 left a `TODO`; the Gregorian
    `showDatePicker` remains.
  - **Per-flock cycle length** — `defaultBroilerCycleDays = 42` is a display
    constant until the schema carries a real value. When it does, the day band
    takes it as a parameter and nothing else changes.
  - **Dark theme** — not a decision anyone has made yet.
- A reviewer should scrutinise: that no data-layer file appears in the diff,
  that every existing screen test passes unedited, and that the day band is
  genuinely the only saturated surface in the app — if a second one appeared,
  the design's one bold move has been diluted.
