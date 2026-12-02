# Global Unsigned Monetary Presentation

The user's latest instruction broadens the previous transaction-only rule to the entire application, including Home and Reports. It supersedes the earlier exception that retained visible minus signs for negative balances.

All monetary displays use unsigned magnitudes through the shared formatMoney formatter, including summaries, transactions, import previews, confirmations and PDF reports. Arithmetic and stored integer-rial values retain their actual signs. Negative net results are explicitly labelled «زیان», positive results «سود», with existing semantic colors; no misleading positive profit label may accompany a negative result. Screen readers announce loss where applicable.

Execution: reproduce negative Home/Reports display, update the common formatter and all net-result labels (Home, report overview/detail and PDF), verify focused money/presentation/PDF regressions, analyze/format, build and update the authorized phone preserving data. Do not alter mortality controls, calculations, schema or unrelated UI. No full-suite run or subagents.

## Verification

- Focused money, design, dashboard, finance, reports and PDF tests: 101 passed.
- Flutter analysis: no issues found.
- Debug APK build: succeeded.
- Git whitespace check: passed.
- Connected phone update: adb replacement install succeeded; existing application data preserved.
