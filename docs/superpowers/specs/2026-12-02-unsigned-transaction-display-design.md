# Unsigned Transaction Display

Approved by the user on 2026-12-02 following the brainstorming design review.

Individual expense and income amounts in recent financial entries and daily report transactions display without plus/minus signs. Expense remains rust red; income remains pine green. An amount's screen-reader label includes its transaction direction, without adding visible labels. Preserve full numeric/currency text, layout, edit/delete actions and conversion behavior.

Real negative balances, profit/loss, domain values, stored data, calculations, PDF export and mortality increment/decrement controls remain unchanged.

## Execution Plan

1. Update focused expense/income presentation regressions to require unsigned values, existing colors and accessible direction labels. Confirm failure against existing rendering.
2. Format individual entry.amount directly; remove the UI-only expense negation helper. Add optional amount semantics to LedgerRow and apply it in both affected consumers.
3. Run only ledger, finance, report and money-value regressions; analyze and format changed paths. Build a fresh APK, update the authorized phone preserving data, and reopen the app.

Self-review: scope and boundaries are explicit, with no placeholders or changes to financial arithmetic. The user's approval covers this written design and its implementation; continue inline without subagents or further confirmation.

## Verification and Delivery

Completed inline. The focused run passed 69 existing tests; the three new unsigned/color/screen-reader/negative-balance regressions passed after correcting test semantics-handle cleanup. Genuine negative balances remained signed. No full test suite was run.

Flutter analysis found no issues; formatting and diff checks passed. Fresh debug APK built successfully. Data-preserving push installation succeeded on the authorized A55 and app launch was requested. Domain arithmetic, PDF output and increment/decrement controls were unchanged.
