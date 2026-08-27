# Plan 008: Show money and dates the way a Persian farmer reads them

> phased-delivery: stage=phase-plan planning_baseline=9b17feaa756828d593f7a8a9c1e5be3b3c7fe79c roadmap=unknown status=complete

> **Executor instructions**: Follow this plan step by step. Run every
> verification command and confirm the expected result before moving to the
> next step. If anything in the "STOP conditions" section occurs, stop and
> report — do not improvise. When done, update the status row for this plan
> in `plans/README.md`.
>
> **Drift check (run first)**: `git diff --stat <baseline SHA from plans/README.md>..HEAD -- lib/core/date lib/core/money lib/features/finance lib/features/reports/presentation lib/features/dashboard/presentation`
> If any listed file changed since the baseline, compare the "Current state"
> excerpts against the live code before proceeding; on a mismatch, treat it as
> a STOP condition.

## Status

- **Priority**: P2
- **Effort**: M
- **Risk**: LOW
- **Depends on**: `plans/003-persian-numerals.md` (the digit utility),
  `plans/007-settings-wiring.md` (the selected currency unit must reach screens)
- **Category**: ui
- **Planned at**: commit `bceae8d`, 2026-08-26

## Why this matters

Every number this app displays is rendered as a raw Latin-digit integer, and
every date as a raw `DateTime.toString()`. In a Persian-only, Jalali-calendar
product that is not a polish issue — it is the app failing to speak its user's
language.

Worse, the units contradict each other. The finance screen's input is labelled
`مبلغ (تومان)` and converts the typed number as تومان. The dashboard and reports
print the stored ریال value with the literal suffix `ریال` — but with no
conversion and no thousands separators. So a farmer enters `۵۰۰۰۰` تومان and
the dashboard shows `500000 ریال`. The design spec (§6) singles this out:
"The selected unit must be visible beside every money input and output to avoid
tenfold entry errors." The setting that chooses the unit was, until plan 007,
wired to a no-op.

Meanwhile the code to do this right already exists and is called from nowhere:
`formatJalali` (`lib/core/date/jalali_date_service.dart:1`) and
`FinanceController.formatMoney` (`lib/features/finance/application/finance_controller.dart:17`).
Both have passing tests. They were written and never connected.

## Current state

**Money printed raw** — `lib/features/dashboard/presentation/dashboard_screen.dart:158-165`:

```dart
        if (state.financeSummary != null)
          _card(
            context,
            title: 'خلاصه مالی',
            child: Text(
              'سود: ${state.financeSummary!.profit.value} ریال',
            ),
          ),
```

`lib/features/reports/presentation/reports_screen.dart:111-115`:

```dart
        _card(context, 'گزارش مالی', [
          Text('درآمد: ${report.financeSummary!.totalIncome.value} ریال'),
          Text('هزینه: ${report.financeSummary!.totalExpenses.value} ریال'),
          Text('سود/زیان: ${report.financeSummary!.profit.value} ریال'),
        ]),
```

**Input hardcoded to تومان** — `lib/features/finance/presentation/finance_screen.dart:40` and `:58`:

```dart
          TextField(controller: _amountController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'مبلغ (تومان)')),
...
        amount: displayToRial(amount: amount, unit: CurrencyUnit.toman),
```

**A raw `DateTime` rendered into a button label** —
`lib/features/reports/presentation/reports_screen.dart:93`:

```dart
        child: Text(_customStart == null ? 'انتخاب بازه' : '${_customStart!.toLocal()} تا ${_customEnd!.toLocal()}'),
```

That prints `2026-08-26 00:00:00.000 تا 2026-09-02 00:00:00.000`.

**A Gregorian date picker** — `reports_screen.dart:77-90` calls
`showDatePicker` twice, which renders a Gregorian calendar even under
`Locale('fa')`.

**Latin digits in flock counts** — `dashboard_screen.dart:115-119`:

```dart
              Text('پرندگان اولیه: ${flock.initialBirds}'),
              const SizedBox(height: 4),
              Text('پرندگان زنده: ${state.metrics?.liveBirds ?? flock.initialBirds}'),
              const SizedBox(height: 4),
              Text('تلفات: ${state.metrics?.cumulativeMortality ?? 0}'),
```

and `reports_screen.dart:100-110`, `flock_history_screen.dart:36`.

**The unused helpers.** `lib/core/date/jalali_date_service.dart:1-5`:

```dart
String formatJalali(DateTime date) {
  final result = _toJalali(date.toLocal().year, date.toLocal().month, date.toLocal().day);
  final formatted = '${result.year}/${result.month.toString().padLeft(2, '0')}/${result.day.toString().padLeft(2, '0')}';
  return _toPersianDigits(formatted);
}
```

Tested at `test/core/date/jalali_date_service_test.dart:6` —
`formatJalali(DateTime.utc(2026, 3, 21))` is `'۱۴۰۵/۰۱/۰۱'`.

`lib/features/finance/application/finance_controller.dart:17-26` — `formatMoney`
converts with `rialToDisplay`, maps to Persian digits, appends the unit name.
No thousands separators.

**Conversion primitives** — `lib/core/money/money.dart:13-27`: `displayToRial`
(×10 for تومان) and `rialToDisplay` (÷10 for تومان).

**Repo conventions to match**: `lib/core/` holds Flutter-free helpers
(`money.dart`, `validation.dart`); `CLAUDE.md` requires "Jalali conversion/
rendering goes through `lib/core/date/jalali_date_service.dart`, not inline
conversions in widgets", and "Money is always stored as an integer in canonical
ریال … تومان is a display-only conversion".

## Commands you will need

| Purpose      | Command                                            | Expected on success |
|--------------|----------------------------------------------------|---------------------|
| Analyze      | `flutter analyze`                                  | `No issues found!`  |
| Tests        | `flutter test`                                     | `All tests passed!` |
| Focused      | `flutter test test/core test/features/finance`     | all pass            |

**Toolchain note**: if `flutter` fails with
`shared.sh: line 5: $'\r': command not found`, use the Windows toolchain:
`cmd.exe /c "cd /d C:\Users\Mobina\Desktop\Projects\Flutter\Poultryfarm && flutter test"`.

## Scope

**In scope**:
- `lib/core/money/money_format.dart` (create)
- `lib/core/date/jalali_date_service.dart` (add a parse/format pair; keep the
  existing conversion arithmetic untouched)
- `test/core/money/money_format_test.dart` (create)
- `test/core/date/jalali_date_service_test.dart` (add cases)
- `lib/features/dashboard/presentation/dashboard_screen.dart` (display only)
- `lib/features/reports/presentation/reports_screen.dart` (display only)
- `lib/features/finance/presentation/finance_screen.dart` (label + conversion unit)
- `lib/features/flocks/presentation/flock_history_screen.dart` (display only)
- `lib/app/app_shell.dart` (thread `currencyUnit` into `ReportsScreen`)
- The matching widget tests for each screen touched

**Out of scope** (do NOT touch, even though they look related):
- The Jalali conversion arithmetic in `jalali_date_service.dart:14-37`. It has
  passing tests; rewriting it is a separate, riskier change. If you believe it
  is wrong, that is a STOP condition, not a fix.
- Replacing it with the `shamsi_date` package. That package **is** already a
  declared dependency with zero usages, which is worth resolving — but doing it
  inside a display-formatting plan mixes a dependency migration into a UI diff.
  Noted in maintenance notes as a follow-up.
- Card/layout/spacing/colour decisions — plan 010.
- `lib/core/security/pin_service.dart` — see plan 003's reasoning.
- Adding a Jalali *date picker* package. Step 5 handles the picker without one.

## Git workflow

- Branch: `advisor/008-money-and-jalali-display`
- Commit per step is fine; e.g. `feat(ui): render money and dates in Persian`
- Do NOT push or open a PR.

## Steps

### Step 1: A money formatter with separators and a unit label

Create `lib/core/money/money_format.dart`, plain Dart, importing
`lib/core/money/money.dart` and `lib/core/format/persian_numerals.dart`
(created by plan 003):

```dart
/// Renders a canonical-rial amount in the farmer's selected display unit,
/// with Persian digits, thousands separators, and the unit name.
///
/// e.g. formatMoney(MoneyRial(500000), CurrencyUnit.toman) == '۵۰٬۰۰۰ تومان'
String formatMoney(MoneyRial amount, CurrencyUnit unit);

/// The unit's Persian name, for input labels: 'تومان' or 'ریال'.
String currencyLabel(CurrencyUnit unit);
```

Requirements:
- Group thousands with the Persian thousands separator `٬` (U+066C), not `,`.
- Handle negative amounts (a loss) — the sign must precede the digits and read
  correctly in RTL; assert the exact expected string in the test rather than
  guessing.
- Zero renders as `۰ <unit>`, never as an empty string.
- Use `toPersianDigits` from plan 003's utility; do not re-implement digits.

**Verify**: `flutter analyze` → `No issues found!`

### Step 2: Test the formatter

Create `test/core/money/money_format_test.dart`, modelled on
`test/core/money/money_test.dart`. Cases:

- `formatMoney(MoneyRial(500000), CurrencyUnit.toman)` → `'۵۰٬۰۰۰ تومان'`
- `formatMoney(MoneyRial(500000), CurrencyUnit.rial)` → `'۵۰۰٬۰۰۰ ریال'`
- `formatMoney(MoneyRial(0), CurrencyUnit.toman)` → `'۰ تومان'`
- a negative amount (a loss) — assert the exact expected string
- `formatMoney(MoneyRial(125), CurrencyUnit.toman)` — the ÷10 truncation case;
  `rialToDisplay` uses integer division, so state in the test what the intended
  behaviour is
- `currencyLabel` for both units

**Verify**: `flutter test test/core/money/money_format_test.dart` → all pass.

### Step 3: Point `FinanceController.formatMoney` at the shared formatter

`FinanceController.formatMoney` (`finance_controller.dart:17-26`) now duplicates
`lib/core/money/money_format.dart`. Delete its body and delegate to the shared
function, keeping the method signature so existing callers and tests compile.
Its output will gain separators — update
`test/features/finance/application/finance_controller_test.dart` expectations
accordingly, changing only the expected strings.

**Verify**: `flutter test test/features/finance` → all pass.

### Step 4: Replace every raw money and count render

Work through these, replacing string interpolation with `formatMoney(...)` for
money and `toPersianDigits('$n')` for plain counts:

- `dashboard_screen.dart:163` — profit. `DashboardScreen` already receives
  `currencyUnit` (after plan 007); use it.
- `dashboard_screen.dart:115-119` — initial birds, live birds, mortality.
- `reports_screen.dart:112-114` — income, expenses, profit. `ReportsScreen`
  does **not** receive `currencyUnit` today: add a `required CurrencyUnit currencyUnit`
  parameter and pass `_currencyUnit` from `AppShell` (plan 007 put it in
  `_AppShellState`).
- `reports_screen.dart:100-110` — bird counts, record count; feed/water use
  `toStringAsFixed(1)` today, so convert the formatted string with
  `toPersianDigits`.
- `flock_history_screen.dart:36` — `'${flock.initialBirds} قطعه'`.

Do not change any surrounding layout, padding, or card structure.

**Verify**:
```bash
grep -rn '\.value} ریال' lib/features/   # → no matches
flutter analyze                           # → No issues found!
```

### Step 5: Fix the finance input's unit, label and hint

In `finance_screen.dart`:
- Add a `required CurrencyUnit currencyUnit` parameter (pass it from
  `dashboard_screen.dart:234-245`, which already has one after plan 007).
- The amount field's label becomes `'مبلغ (${currencyLabel(widget.currencyUnit)})'`.
- `displayToRial(amount: amount, unit: CurrencyUnit.toman)` becomes
  `displayToRial(amount: amount, unit: widget.currencyUnit)`.

This is the tenfold-error fix: the unit that labels the field is now the unit
the value is converted from.

**Verify**: `flutter test test/features/finance/presentation/finance_screen_test.dart`
→ passes (update the test's expected label text if it asserts on it).

### Step 6: Jalali dates in the UI

Add to `lib/core/date/jalali_date_service.dart`, **without touching the
existing `_toJalali` arithmetic**:

```dart
/// Formats a date range for display, e.g. '۱۴۰۵/۰۱/۰۱ تا ۱۴۰۵/۰۱/۳۱'.
String formatJalaliRange(DateTime start, DateTime end);
```

Then in `reports_screen.dart:93`, replace the raw `toLocal()` interpolation
with `formatJalaliRange(_customStart!, _customEnd!)`.

For the two `showDatePicker` calls (lines 77-90): Flutter's Material date
picker has no Jalali calendar. Do **not** add a package for it in this plan.
Instead:
- keep `showDatePicker` as the mechanism,
- and render the *chosen* dates in Jalali via `formatJalaliRange` on the button
  label, so the farmer at least reads back a Jalali range.

Add a `// TODO` above the picker calls noting that a Jalali picker is the
proper fix and is deferred, so the compromise is visible to the next reader.

Also show the log date in Jalali on the daily-log screen: `DailyLogScreen`
receives a `date` parameter (`daily_log_screen.dart:21`) that is currently never
displayed. Add a line above the fields reading
`'تاریخ: ${formatJalali(widget.date)}'` — the farmer should see which day they
are logging.

**Verify**:
```bash
grep -n "toLocal()" lib/features/reports/presentation/reports_screen.dart  # → no matches
flutter test test/features/reports
```

### Step 7: Extend the date tests and add widget assertions

- `test/core/date/jalali_date_service_test.dart`: add cases for
  `formatJalaliRange` (a normal range, and a single-day range where start ==
  end). Keep the two existing `formatJalali` cases untouched and passing.
- `test/features/dashboard/dashboard_screen_test.dart`: add an assertion that a
  money figure renders with Persian digits — e.g.
  `expect(find.textContaining('تومان'), findsWidgets)` and that no widget's text
  matches the ASCII-digit pattern for the same value.
- `test/features/reports/presentation/reports_screen_test.dart`: same, plus that
  the custom-range button never shows `':'` from a raw timestamp.

**Verify**: `flutter test` → all pass.

### Step 8: Full suite

```bash
flutter analyze
flutter test
flutter test test/integration_full_v1_flow_test.dart
```

**Verify**: `No issues found!`, `All tests passed!`.

## Test plan

- New `test/core/money/money_format_test.dart` — six cases from step 2,
  including negative and zero.
- Extended `test/core/date/jalali_date_service_test.dart` — `formatJalaliRange`,
  existing cases untouched.
- Updated `test/features/finance/application/finance_controller_test.dart` —
  expected strings gain separators.
- Extended dashboard and reports widget tests — Persian digits and unit label
  present, no raw timestamp.
- Structural patterns: `test/core/money/money_test.dart` (pure Dart);
  `test/features/reports/presentation/reports_screen_test.dart` (widget).
- Verification: `flutter test` → all pass.

## Done criteria

ALL must hold:

- [ ] `flutter analyze` exits 0 with `No issues found!`
- [ ] `flutter test` exits 0 with `All tests passed!`
- [ ] `grep -rn '\.value} ریال' lib/` returns no matches
- [ ] `grep -rn 'toLocal()' lib/features/*/presentation/` returns no matches
- [ ] `grep -rn "CurrencyUnit.toman" lib/features/finance/presentation/` returns
      no matches (the hardcoded conversion unit is gone)
- [ ] The finance amount field's label and its conversion use the **same** unit
      — verify by reading the code, and by a test that switches the unit
- [ ] `flutter test test/integration_full_v1_flow_test.dart` passes
- [ ] No files outside the in-scope list are modified (`git status`)
- [ ] `plans/README.md` status row updated

## STOP conditions

Stop and report back (do not improvise) if:

- Any "Current state" excerpt does not match the live code.
- Plan 003 or plan 007 has not landed — this plan depends on
  `toPersianDigits` existing and on `currencyUnit` reaching the screens. Check
  with `ls lib/core/format/persian_numerals.dart` and
  `grep -n currencyUnit lib/app/app_shell.dart`.
- You believe the Jalali conversion arithmetic in `jalali_date_service.dart:14-37`
  produces a wrong date. Report the input and expected/actual output; do not
  rewrite it inside this plan.
- Making the money format RTL-correct for negative amounts requires bidi
  control characters and you are unsure of the result. Report it — a wrong sign
  on a loss figure is worse than an unformatted one.
- `test/integration_full_v1_flow_test.dart` fails on a string assertion. Report
  it; the acceptance test may assert on rendered money text.

## Maintenance notes

- **`shamsi_date` is a declared dependency with zero usages** (`pubspec.yaml:23`),
  while this app hand-rolls its Jalali conversion. Either adopt the package
  (and delete `_toJalali`) or drop the dependency — leaving both is the worst
  of the three states. Deliberately deferred out of this plan; worth a small
  follow-up.
- The Gregorian `showDatePicker` remains a real gap for a Jalali-only product.
  The proper fix is a Jalali picker (either a package or a custom one built on
  the existing conversion). The `TODO` added in step 6 marks it.
- Any new money render must go through `formatMoney`; any new date render
  through `formatJalali`. Both now have one implementation each — keep it that
  way, and consider adding this rule to `CLAUDE.md`.
- A reviewer should check that the finance input's label unit and its
  `displayToRial` unit can never diverge again — they now come from the same
  variable.
