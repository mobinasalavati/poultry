# Numeric Readability Correction

The user requests smaller, less heavy figures and readable amounts with currency on the same line, especially in recent financial entries. Extend the approved compact design without changing monetary calculations or data.

- [x] Reproduce a long recent-entry amount at 360 logical pixels / 1.5 text scale, including edit/delete actions.
- [x] Use 20/22/18 medium-weight summary figures and a 16-pixel medium-weight ledger amount. Keep body and label sizes unchanged.
- [x] Add a stacked ledger layout: category/date and controls above, full-width amount below. Use it in recent entries and the daily report list; preserve history's existing default layout.
- [x] Keep the complete amount and currency on one line in MoneyValue. Allow horizontal scrolling for exceptional lengths instead of truncating, shrinking text, or suppressing system scaling.
- [x] Verify only affected numeric, financial, report, dashboard and narrow-layout tests, inspect actual-font renders, run analysis/format checks, build and update the authorized phone with app data preserved.

Execute inline. No new dependencies, full-suite runs, schema changes or authentication changes. Preserve untracked AGENTS.md.

## Verification Results

The regression first reproduced both the wrapped currency and a 44-pixel overflow at 360 logical pixels / 1.5 text scale. After the change, amount and currency share one baseline without overflow. The full formatted amount, sign, currency and edit/delete actions remain available.

89 focused numeric, ledger, metric, finance, report, dashboard and shell tests passed. Flutter analysis found no issues. Formatting and diff checks passed; no full suite was run. Actual-font render build/ui-preview/recent-amount.png was inspected at the same narrow width and large text scale.

A fresh debug APK built successfully and push installation with adb install --no-streaming -r succeeded on the authorized A55. App launch was requested, app data was preserved, and no PIN was requested or entered.
