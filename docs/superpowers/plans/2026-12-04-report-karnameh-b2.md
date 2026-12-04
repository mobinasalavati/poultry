# Report slice B — plan B2 (PDF: karnameh line, slice A financial sections, events table) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Bring the exported report PDF level with the screen: the karnameh summary line, the slice A financial sections («دریافت و پرداخت», «طلب و بدهی تا …» with overdue and unreviewed counts) and a date-ordered events table, all built from pure, testable text functions.

**Architecture:** A new pure file `application/report_pdf_text.dart` turns `ReportState` into plain strings/rows (reusing the Task 5 builders of plan B1: `karnamehSummaryPrefix`, `karnamehSummarySegments`, `reportEventLetter/Name/Detail`). `buildReportPdf` in `report_pdf_service.dart` only lays those out with `pw.Text` and one `pw.TableHelper` (outside `pw.Inseparable`, so it paginates). No marker row in the PDF (spec). No schema/backup change.

**Tech Stack:** Flutter 3.47, `pdf` package (already used), `flutter_test`.

**Spec:** `docs/superpowers/specs/2026-12-03-report-karnameh-design.md` — section «PDF (بند ۳٫۴)». Plans B0 and B1 are implemented on branch `feat/report-karnameh` (HEAD `435f628`; never work on master). The B1 final review's notes for this plan are folded into the tasks below.

## Global Constraints

- Money is displayed **unsigned**: only through `formatMoney`; never a visible `-` or `−`. A negative net is conveyed by the words (سود/زیان, «خالص دریافتی/پرداختی»), never a sign.
- Persian strings are `AppStrings` constants (the new text file lives in `application/`, still no inline literals). Digits through `toPersianDigits`.
- **Pure text first:** PDF bytes are compressed and subset-fonted, so Persian text cannot be read back from them — every new text is produced by a pure function and tested as a string (like `reportPdfHeaderLines`); PDF-build tests only prove "builds without throwing" for filled and empty reports.
- The PDF keeps today's header, sections, charts and category table unchanged; `AppStrings.reportsFinanceSectionTitle` stays as the existing finance section title.
- The events table stays **outside** `pw.Inseparable` so a long list spans pages; chart blocks keep `_unbreakable`.
- The farm-name column appears **only when `report.isAllFarms`** — never gate on `event.farmName != null` (a farm/cycle report's events carry the farm name too; the controller passes `farmName ?? ''` only to feed the builder).
- The all-farms report prints `AppStrings.reportsRecordedFlockDaysLabelPrefix` (not `reportsRecordedDaysLabelPrefix`) before the recorded-days number, exactly as the screen does (`reports_screen.dart` ~line 764).
- Tests: only the targeted files named per task (never the whole suite); `report.financials`, `report.karnameh`, `report.range` may be null — every function must handle null by omitting its section, never throw.
- `dart format` only the files you changed and **check `git diff --stat`**: if it reformatted unrelated old lines of an existing file (`report_pdf_service_test.dart` / `app_strings.dart` have done so before), restore that file and re-apply only your change. Stage explicit paths (never `git add -A`). Conventional Commits; every commit message ends with the line `Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>`. Do not install any APK.

## Review Focus

1. **Null sections:** a report with `financials == null` and/or `karnameh == null` (empty state, loading) builds a PDF and prints no empty headings (Tasks 1, 2).
2. **Long event list:** 300 events (several pages) builds without `pw.MultiPage` throwing — the table must not sit inside `pw.Inseparable` (Task 2).
3. **Single-farm vs all-farms:** farm column present only for all-farms; the recorded-days label differs between the two (Tasks 1, 2).
4. **Glyph coverage:** `reportsKarnamehFlockDaysRecordedSuffix` carries the first kasra (U+0650) into a PDF — the embedded Vazirmatn font must have that glyph, or the PDF shows a box/blank (Task 2).
5. **Unsigned money everywhere in the new text:** negative net flow, a sale event with any amount, and zero net never print `-`/`−` (Task 1).

---

### Task 1: Pure PDF text for the new sections

**Files:**
- Create: `lib/features/reports/application/report_pdf_text.dart`
- Test: create `test/features/reports/application/report_pdf_text_test.dart`
- Modify (only if a string is missing): `lib/app/app_strings.dart` (additions only)

**Interfaces:**
- Consumes: `ReportState` (`isAllFarms`, `period`, `dailyRecordCount`, `financials`, `karnameh`), `ReportFinancials` (`receipts`, `payments`, `netFlowRial`, `receivable`/`payable` `DirectionBalance` with `remaining`, `overdueCount`, `overdueAmount`, `unreviewed*`, `asOf`), `ReportKarnameh` (`summary`, `events`), `karnamehSummaryPrefix({required bool isDaily})`, `karnamehSummarySegments(summary, {required bool isAllFarms})`, `reportEventLetter/Name/Detail(event, unit)`, `formatMoney`, `formatJalali`, existing `AppStrings` used by `report_financial_sections.dart` (`reportsCashFlowSectionTitle`, `reportsCashFlowSubtitle`, `reportsReceivedLabelPrefix`, `reportsPaidLabelPrefix`, `reportsNetReceivedLabelPrefix`/`NetPaid`/`NetZero`, `reportsBalancesTitlePrefix`, `reportsBalancesSubtitle`, `reportsBalancesCycleSubtitle`, `reportsNoBalanceMessage`, `reportsReceivableLabelPrefix`, `reportsPayableLabelPrefix`, `reportsOverdueLabelPrefix(n)`, `reportsUnreviewedTitle`, `reportsUnreviewedExplain`, `reportsUnreviewedIncomeLabelPrefix(n)`, `reportsUnreviewedExpenseLabelPrefix(n)`, `reportsKarnamehSeparator`).
- Produces (all pure, no Flutter/pdf imports):
  - `String? reportPdfKarnamehLine(ReportState report)` — `null` when `report.karnameh == null`; else `karnamehSummaryPrefix(isDaily: report.period == ReportPeriod.daily)` followed by the segments joined with `AppStrings.reportsKarnamehSeparator` (no trailing separator).
  - `String reportPdfRecordedDaysLine(ReportState report)` — `'<prefix><count>'` where prefix is `reportsRecordedFlockDaysLabelPrefix` for all-farms, else `reportsRecordedDaysLabelPrefix`; count via `toPersianDigits(groupThousands(...))` of `dailyRecordCount`.
  - `final class PdfTextSection { const PdfTextSection({required this.title, required this.lines}); final String title; final List<String> lines; }`
  - `PdfTextSection? reportPdfCashFlowSection(ReportState report, CurrencyUnit unit)` — `null` when `financials == null`; title `reportsCashFlowSectionTitle`; lines: subtitle, received, paid, net (prefix by sign of `netFlowRial`, amount `formatMoney(MoneyRial(net.abs()))`).
  - `PdfTextSection? reportPdfBalancesSection(ReportState report, CurrencyUnit unit)` — `null` when `financials == null`; title `reportsBalancesTitlePrefix + formatJalali(asOf as local midnight of its y/m/d)`; lines mirror `ReportBalancesSection` exactly (subtitle by `isAllFarms`; «no balance» message when both remaining are 0; receivable/payable lines only when remaining > 0 each with its overdue line when `overdueCount > 0`; the unreviewed block — title, explain, income/expense lines — only when a count > 0).
  - `List<List<String>> reportPdfEventRows(ReportState report, CurrencyUnit unit)` — one row per `report.karnameh!.events` entry (already sorted), `[formatJalali(event.day), '<letter> <name>', reportEventDetail(event, unit), if (report.isAllFarms) event.farmName ?? '']`; empty list when `karnameh == null`.
  - `List<String> reportPdfEventHeaders(ReportState report)` — the column headers from `AppStrings` (date, event, details, plus farm only when `isAllFarms`); add the 3–4 header constants (`reportsPdfEventsTitle`, `reportsPdfEventsDateHeader`, `reportsPdfEventsKindHeader`, `reportsPdfEventsDetailHeader`, `reportsPdfEventsFarmHeader`) to `AppStrings` (additions only).

- [ ] **Step 1: Write the failing tests** (pure `test()`; build `ReportState` with `const ReportState(...)`; `ReportFinancials`/`DirectionBalance`/`ReportKarnameh` built directly):
  - `reportPdfKarnamehLine`: null when `karnameh == null`; for a summary with recorded 20 of 30 active days, 2 sales → equals `karnamehSummaryPrefix(isDaily: false)` + the segments joined by `reportsKarnamehSeparator` (compute the expectation from the same builders in the test, plus one literal check that it contains the Persian-digit `۲۰`); daily period uses the day prefix.
  - `reportPdfRecordedDaysLine`: all-farms starts with `reportsRecordedFlockDaysLabelPrefix`, single-farm with `reportsRecordedDaysLabelPrefix`, both end with the Persian-digit count.
  - `reportPdfCashFlowSection`: null without financials; receipts 5 000 000 / payments 8 000 000 rial → net line uses `reportsNetPaidLabelPrefix` and **no line contains `-` or `−`**; equal → `reportsNetZeroLabelPrefix`; receipts > payments → `reportsNetReceivedLabelPrefix`.
  - `reportPdfBalancesSection`: null without financials; title starts with `reportsBalancesTitlePrefix` and contains the Jalali date of `asOf`; both remaining 0 → exactly subtitle + `reportsNoBalanceMessage` (and no unreviewed block); receivable only with `overdueCount: 2` → receivable line then the overdue line `reportsOverdueLabelPrefix(2)…`, no payable line; unreviewed counts 1/0 → block has title, explain and only the income line; all-farms vs single uses `reportsBalancesSubtitle` vs `reportsBalancesCycleSubtitle`; no `-`/`−` anywhere.
  - `reportPdfEventRows`/`Headers`: empty without karnameh; for three events (arrival, sale with amount, high-mortality) in one single-farm report each row has 3 cells and 3 headers; the same events in an all-farms report have 4 cells, the last being the `farmName`, and 4 headers; row order equals input order; a sale event's detail contains the formatted amount and no `-`.
- [ ] **Step 2: Run** — `flutter test test/features/reports/application/report_pdf_text_test.dart` → FAIL (compile errors).
- [ ] **Step 3: Implement** the file and the `AppStrings` additions per the Interfaces above. Reuse `report_karnameh_text.dart` functions; do not re-implement their wording. Look at `report_financial_sections.dart` for the exact conditions and prefixes and copy the logic, not widgets.
- [ ] **Step 4: Verify** — same command → PASS; then `flutter analyze` → no issues.
- [ ] **Step 5: Format and commit.**

```bash
git add lib/features/reports/application/report_pdf_text.dart lib/app/app_strings.dart test/features/reports/application/report_pdf_text_test.dart
git commit -m "feat(reports): build the karnameh and financial PDF text as pure functions"
```
(append the trailer)

---

### Task 2: Lay the new sections out in the PDF

**Files:**
- Modify: `lib/features/reports/application/report_pdf_service.dart` (`buildReportPdf`)
- Test: modify `test/features/reports/application/report_pdf_service_test.dart` (additions only), and `test/features/reports/application/report_pdf_font_test.dart` if the glyph check fits there

**Interfaces:**
- Consumes: Task 1's functions; existing `sectionStyle`, `_unbreakable`, `pw.TableHelper.fromTextArray` usage for the category table (same `headerDirection`/`tableDirection: pw.TextDirection.rtl`).
- Produces: no new public API; `buildReportPdf` signature unchanged.

- [ ] **Step 1: Write the failing tests** (extend the file's existing helpers/fixtures; plain `test()`):
  - **Builds with the new sections:** a flock report and an all-farms report, each with `financials` (non-zero receipts/payments, receivable with overdue, unreviewed counts) and `karnameh` (summary plus ≥ 5 events of mixed kinds) → `buildReportPdf` returns bytes starting with `%PDF` and is **larger** than the same report with `financials: null, karnameh: null` (same style as the file's 'larger PDF' test).
  - **Null sections build:** `financials: null` and `karnameh: null` together, and each alone → builds (Review Focus 1).
  - **Long list:** 300 events (`ReportEvent`s over many days) → builds without throwing (Review Focus 2).
  - **Glyph coverage (Review Focus 4):** in `report_pdf_font_test.dart` (or the service test), assert that the font loaded from `assets/fonts/Vazirmatn-Regular.ttf` supports U+0650 (and U+0654), using whatever API that file already uses to check glyphs; if the font lacks U+0650, record a ruling and change `reportsKarnamehFlockDaysRecordedSuffix` to drop the kasra only in the PDF path via a documented `String.replaceAll('ِ', '')` inside `report_pdf_text.dart` (the screen keeps the kasra) — with a test on `reportPdfKarnamehLine`.
- [ ] **Step 2: Run** — `flutter test test/features/reports/application/report_pdf_service_test.dart` → the new tests fail only where behaviour is missing (the long-list/null tests may already pass; say so in the report rather than forcing a failure).
- [ ] **Step 3: Implement** in `buildReportPdf`:
  - after the header lines: `reportPdfKarnamehLine(report)` as one `pw.Text` (omit when null) and a 16 pt gap, before «عملکرد گله»;
  - in the daily section replace the recorded-days `pw.Text` with `reportPdfRecordedDaysLine(report)`;
  - after the existing finance lines and charts/category table: the cash-flow and balances sections as `sectionStyle` title + `pw.Text` lines (each omitted when its section is null), with 16 pt gaps;
  - last, when `reportPdfEventRows` is non-empty: the title `AppStrings.reportsPdfEventsTitle` (`sectionStyle`) and `pw.TableHelper.fromTextArray(context: context, headers: reportPdfEventHeaders(report), data: reportPdfEventRows(report, currencyUnit), headerDirection/tableDirection: rtl, columnWidths` giving the detail column the flex width and the others intrinsic) — **not** wrapped in `_unbreakable`. No marker row.
- [ ] **Step 4: Verify** — the same test files → PASS; `flutter analyze` → no issues.
- [ ] **Step 5: Format and commit.**

```bash
git add lib/features/reports/application/report_pdf_service.dart test/features/reports/application/report_pdf_service_test.dart test/features/reports/application/report_pdf_font_test.dart
git commit -m "feat(reports): add the karnameh line, financial sections and events table to the PDF"
```
(append the trailer; drop paths you did not change)

---

### Task 3: Docs and final verification

**Files:**
- Modify: `CLAUDE.md` (the slice B sentence), `docs/superpowers/specs/2026-12-03-report-karnameh-design.md` (status line)
- Optionally modify: `lib/features/reports/domain/report_event_models.dart` — correct the `ReportEvent.farmName` doc comment (it says «null for one farm», but farm/cycle events carry the farm name; only an empty name becomes null) — and, if cheap, `lib/features/reports/presentation/report_events_sheet.dart` bucket header `Semantics(header: true)` with a test in `report_events_sheet_test.dart` (the B1 review's two cheap minors; skip either if it needs more than a few lines)

**Interfaces:** consumes everything above; produces nothing new.

- [ ] **Step 1: Update docs** — CLAUDE.md: slice B (B0, B1, B2) implemented on `feat/report-karnameh` (device check pending, PDF included); spec status line likewise. Keep each edit to one clause; no claim of a device check.
- [ ] **Step 2: Optional minors** as above (each with its test, red first).
- [ ] **Step 3: Verify** — `flutter analyze` → no issues; targeted: `flutter test test/features/reports/ test/integration_financial_report_test.dart` → PASS; the Persian-literal gate (Grep tool) over `lib/features/*/presentation/` → no matches; `flutter build apk --debug` → built (do not install).
- [ ] **Step 4: Commit** — docs (and minors) in one or two focused commits.

```bash
git add CLAUDE.md docs/superpowers/specs/2026-12-03-report-karnameh-design.md
git commit -m "docs(reports): mark slice B (karnameh, markers, PDF) as implemented"
```
(append the trailer; add the other changed paths for the minors commit)
