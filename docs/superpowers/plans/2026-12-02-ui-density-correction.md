# UI Density and Screen Correction

Approved by the user on 2026-12-02. Execute inline, without subagents or a browser companion. This supplements and supersedes the earlier large typography/touch-target design where specified below.

## Approved Design

Use the supplied FinWise image for compact hierarchy, green identity areas, pale green content surfaces and rounded panels. Keep farm-specific colors and Persian RTL. Metrics use 24, principal report balance 26, titles 18, body 16, labels 14 and actions 16 logical pixels. Buttons use 52 and secondary touch targets at least 48. Respect system text scaling; never shrink text with FittedBox.

Home has a shorter identity header and recording card, closer card spacing and smaller unit labels. Reports get a visibly new green financial overview, compact period choices and finance charts before production detail. PIN entry gets a dedicated green identity section and a rounded light entry panel, with the existing secure PIN and biometric behavior intact.

Date controls physically render `< date >`, with previous on the left and next on the right, independent of RTL mirroring. Calendar contents and Persian labels remain RTL. Report/date arithmetic stays unchanged.

## Execution

- [x] Correct shared typography, spacing and metric units; keep long values and large text readable.
- [x] Add a shared date-navigation component, then wire reports and the Jalali picker. Test physical positions, icon direction, previous/next actions and disabled bounds.
- [x] Redesign report overview, filters and chart hierarchy using existing calculation/data sources. Preserve all report content and PDF actions.
- [x] Redesign unlock presentation; retain masking, PIN validation, lockout, keyboard submission and biometric fallback. Check small screens and keyboard visibility.
- [x] Run only relevant tests, Flutter analysis, formatting and diff checks. Capture actual widget renders with fonts for home/reports/unlock and inspect them.
- [x] Build a fresh debug APK and install with `adb install -r` on the authorized connected phone. Open the app and preserve existing data.

No database, backup, authentication-policy, notification or PDF changes. No full test suite. No further design gate is needed: the user approved this exact correction and phone update. Record verification results and any device limitations below when complete.

## Verification Results

Flutter analysis: no issues. Focused test runs covered date positions/actions, PIN masking/validation/lockout/biometric fallback, narrow layouts with keyboard, financial/daily form behavior, report charts and navigation. The final affected home/report/card run passed 59 tests; earlier focused runs verified the remaining auth/form/shared-control tests. No full suite was run.

Formatting verification and git diff --check passed. Actual-font widget captures for home, reports and unlock are in ignored build/ui-preview/. Reviewed numeric and unit hierarchy, card widths and visual consistency.

A fresh debug APK built successfully. Streamed installation failed during transfer; separate push installation succeeded with adb install --no-streaming -r. The connected A55 uses a 360 logical-pixel width and font scale 1.0. After the user unlocked Android, the updated app was brought forward and the redesigned PIN screen was inspected from an actual device screenshot. The app PIN remained blank; no phone PIN or app PIN was requested or entered. Home and report screenshots were inspected through the widget renderer; their authenticated on-device review is left to the user. Existing application data was preserved.
