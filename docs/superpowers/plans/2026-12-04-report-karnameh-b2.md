# Report slice B — plan B2 (PDF: karnameh line, slice A financial sections, events table) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Bring the exported report PDF level with the screen: the karnameh summary line, the slice A financial sections («دریافت و پرداخت», «طلب و بدهی تا …» with overdue and unreviewed counts) and a date-ordered events table, all built from pure, testable text functions.

**Architecture:** A new pure file `application/report_pdf_text.dart` turns `ReportState` into plain strings/rows (reusing the Task 5 builders of plan B1: `karnamehSummaryPrefix`, `karnamehSummarySegments`, `reportEventLetter(kind)`, `reportEventName(kind)`, `reportEventDetail(event, unit)`). `buildReportPdf` in `report_pdf_service.dart` only lays those out with `pw.Text` and one `pw.TableHelper` (outside `pw.Inseparable`, so it paginates). No marker row in the PDF (spec). No schema/backup change.

**Tech Stack:** Flutter 3.47, `pdf` package (already used), `flutter_test`.

**Spec:** `docs/superpowers/specs/2026-12-03-report-karnameh-design.md` — section «PDF (بند ۳٫۴)». Plans B0 and B1 are implemented on branch `feat/report-karnameh` (B1 done at `435f628`, this plan committed at `94c4e11`; never work on master). The B1 final review's notes for this plan are folded into the tasks below.

## Global Constraints

- Money is displayed **unsigned**: only through `formatMoney`; never a visible `-` or `−`. A negative net is conveyed by the words (سود/زیان, «خالص دریافتی/پرداختی»), never a sign.
- Persian strings are `AppStrings` constants (the new text file lives in `application/`, still no inline literals). Digits through `toPersianDigits`.
- **Pure text first:** PDF bytes are compressed and subset-fonted, so Persian text cannot be read back from them — every new text is produced by a pure function and tested as a string (like `reportPdfHeaderLines`); PDF-build tests only prove "builds without throwing" for filled and empty reports.
- The PDF keeps today's header, sections, charts and category table unchanged; `AppStrings.reportsFinanceSectionTitle` stays as the existing finance section title.
- The events table stays **outside** `pw.Inseparable` so a long list spans pages; chart blocks keep `_unbreakable`.
- The farm-name column appears **only when `report.isAllFarms`** — never gate on `event.farmName != null` (a farm/cycle report's events carry the farm name too; the controller passes `farmName ?? ''` only to feed the builder).
- The all-farms report prints `AppStrings.reportsRecordedFlockDaysLabelPrefix` (not `reportsRecordedDaysLabelPrefix`) before the recorded-days number, exactly as the screen does (`reports_screen.dart` ~line 764).
- **Column order is visual, left-to-right.** `pw.Table` lays columns out from x = 0 and ignores `Directionality` (`TableHelper`'s `tableDirection` only affects text inside cells), so for a Persian reader the *first* list element appears at the far left. Rows and headers are therefore built in this order: `[if (isAllFarms) farm, detail, '<letter> <name>', date]` — date ends up rightmost, as the spec reads. The existing category table is left as it is (Ruling: not touched in B2; its category/amount order predates this plan).
- **No kasra (U+0650) reaches the PDF.** `pdf` has no GPOS mark placement, so a glyph being present proves nothing about its placement. Every new PDF text function strips U+0650 through one private helper (`_pdfSafe`) in `report_pdf_text.dart`; the screen keeps the kasra. U+0654 («همهٔ») was already printed before B2 and stays; it goes on the device checklist as a visual check.
- **Page cap:** `pw.MultiPage` throws `TooManyPagesException` after 20 pages for a single widget in debug/tests (`maxPages`); the events table can legitimately exceed that, so `buildReportPdf` passes a generous explicit `maxPages`.
- Tests: only the targeted files named per task (never the whole suite); `report.financials`, `report.karnameh`, `report.range` may be null — every function must handle null by omitting its section, never throw.
- `dart format` only the files you changed and **check `git diff --stat`**: if it reformatted unrelated old lines of an existing file (`report_pdf_service_test.dart` / `app_strings.dart` have done so before), restore that file and re-apply only your change. Stage explicit paths (never `git add -A`). Conventional Commits; every commit message ends with the attribution trailer the session specifies for the executing model. Do not install any APK.

## Review Focus

1. **Null sections:** a report with `financials == null` and/or `karnameh == null` (empty state, loading) builds a PDF and prints no empty headings (Tasks 1, 2).
2. **Long event list:** 300 events (several pages) and ~1000 events (past the default 20-page cap) build without `pw.MultiPage` throwing — the table must not sit inside `pw.Inseparable` and `maxPages` is raised (Task 2).
3. **Single-farm vs all-farms:** farm column present only for all-farms; the recorded-days label differs between the two (Tasks 1, 2).
4. **Kasra handling:** `reportsKarnamehFlockDaysRecordedSuffix` and `reportsRecordedFlockDaysLabelPrefix` carry U+0650; no pure PDF text output may contain it (Task 1).
5. **Unsigned money everywhere in the new text:** negative net flow, a sale event with any amount, and zero net never print `-`/`−` (Task 1).
6. **Column order and long names:** visual left-to-right order puts the date rightmost; a 150-character farm name / medication title still builds and does not collapse the detail column (Tasks 1, 2).
7. **Zero events with a karnameh:** the events section prints the «no events» message instead of silently disappearing (Tasks 1, 2).

---

### Task 1: Pure PDF text for the new sections

**Files:**
- Create: `lib/features/reports/application/report_pdf_text.dart`
- Test: create `test/features/reports/application/report_pdf_text_test.dart`
- Modify (only if a string is missing): `lib/app/app_strings.dart` (additions only)

**Interfaces:**
- Consumes: `ReportState` (`isAllFarms`, `period`, `dailyRecordCount`, `financials`, `karnameh`), `ReportFinancials` (`receipts`, `payments`, `netFlowRial`, `receivable`/`payable` `DirectionBalance` with `remaining`, `overdueCount`, `overdueAmount`, `unreviewed*`, `asOf`), `ReportKarnameh` (`summary`, `events`), `karnamehSummaryPrefix({required bool isDaily})`, `karnamehSummarySegments(summary, {required bool isAllFarms})`, `reportEventLetter(kind)`, `reportEventName(kind)`, `reportEventDetail(event, unit)`, `reportsRecordsSubtitle`, `reportsEventsSheetTitle`, `reportsEventsNoneMessage`, `formatMoney`, `formatJalali`, existing `AppStrings` used by `report_financial_sections.dart` (`reportsCashFlowSectionTitle`, `reportsCashFlowSubtitle`, `reportsReceivedLabelPrefix`, `reportsPaidLabelPrefix`, `reportsNetReceivedLabelPrefix`/`NetPaid`/`NetZero`, `reportsBalancesTitlePrefix`, `reportsBalancesSubtitle`, `reportsBalancesCycleSubtitle`, `reportsNoBalanceMessage`, `reportsReceivableLabelPrefix`, `reportsPayableLabelPrefix`, `reportsOverdueLabelPrefix(n)`, `reportsUnreviewedTitle`, `reportsUnreviewedExplain`, `reportsUnreviewedIncomeLabelPrefix(n)`, `reportsUnreviewedExpenseLabelPrefix(n)`, `reportsKarnamehSeparator`).
- Produces (all pure, no Flutter/pdf imports):
  - `String? reportPdfKarnamehLine(ReportState report)` — `null` when `report.karnameh == null`; else `karnamehSummaryPrefix(isDaily: report.period == ReportPeriod.daily)` followed by the segments joined with `AppStrings.reportsKarnamehSeparator` (no trailing separator).
  - `String reportPdfRecordedDaysLine(ReportState report)` — `'<prefix><count>'` where prefix is `reportsRecordedFlockDaysLabelPrefix` for all-farms, else `reportsRecordedDaysLabelPrefix`; count via `toPersianDigits(groupThousands(...))` of `dailyRecordCount`.
  - `final class PdfTextSection { const PdfTextSection({required this.title, required this.lines}); final String title; final List<String> lines; }`
  - `PdfTextSection? reportPdfCashFlowSection(ReportState report, CurrencyUnit unit)` — `null` when `financials == null`; title `reportsCashFlowSectionTitle`; lines: subtitle, received, paid, net (prefix by sign of `netFlowRial`, amount `formatMoney(MoneyRial(net.abs()))`).
  - `PdfTextSection? reportPdfBalancesSection(ReportState report, CurrencyUnit unit)` — `null` when `financials == null`; title `reportsBalancesTitlePrefix + formatJalali(asOf as local midnight of its y/m/d)`; lines mirror `ReportBalancesSection` exactly (subtitle by `isAllFarms`; «no balance» message when both remaining are 0; receivable/payable lines only when remaining > 0 each with its overdue line when `overdueCount > 0`; the unreviewed block — title, explain, income/expense lines — only when a count > 0).
  - `List<List<String>> reportPdfEventRows(ReportState report, CurrencyUnit unit)` — one row per `report.karnameh!.events` entry (already sorted), cells in **visual left-to-right order**: `[if (report.isAllFarms) event.farmName ?? '', reportEventDetail(event, unit), '<letter> <name>', formatJalali(event.day)]`; empty list when `karnameh == null`.
  - `List<String> reportPdfEventHeaders(ReportState report)` — headers in the same visual order (farm only when `isAllFarms`, then detail, kind, date); add the four header constants (`reportsPdfEventsDateHeader`, `reportsPdfEventsKindHeader`, `reportsPdfEventsDetailHeader`, `reportsPdfEventsFarmHeader`) to `AppStrings` (additions only). The section title reuses the existing `reportsEventsSheetTitle`.
  - `String? reportPdfEventsNoneMessage(ReportState report)` — `reportsEventsNoneMessage` when `karnameh != null` and `events` is empty, else `null`.
  - `String reportPdfRecordsSubtitle()` — `AppStrings.reportsRecordsSubtitle` (the line the screen prints under the finance title; the PDF's finance section prints it too so income/expense/profit are labelled as based on the records).
  - Every function above passes its text through the private `_pdfSafe(String)` (removes U+0650 only).

- [ ] **Step 1: Write the failing tests** (pure `test()`; build `ReportState(...)` (not `const`: `DateTime.utc` is not const); `ReportFinancials`/`DirectionBalance`/`ReportKarnameh` built directly):
  - `reportPdfKarnamehLine`: null when `karnameh == null`; for a summary with recorded 20 of 30 active days, 2 sales → equals `karnamehSummaryPrefix(isDaily: false)` + the segments joined by `reportsKarnamehSeparator` (compute the expectation from the same builders in the test, plus one fully literal expectation for this case so prefix, order and separator are locked, and a check that it contains the Persian-digit `۲۰`); daily period uses the day prefix; an **all-farms** case's line contains the all-farms flock-day wording (minus its kasra); **no output contains U+0650**.
  - `reportPdfRecordedDaysLine`: all-farms starts with `reportsRecordedFlockDaysLabelPrefix`, single-farm with `reportsRecordedDaysLabelPrefix`, both end with the Persian-digit count; neither contains U+0650.
  - `reportPdfCashFlowSection`: null without financials; receipts 5 000 000 / payments 8 000 000 rial → net line uses `reportsNetPaidLabelPrefix` and **no line contains `-` or `−`**; equal → `reportsNetZeroLabelPrefix`; receipts > payments → `reportsNetReceivedLabelPrefix`.
  - `reportPdfBalancesSection`: null without financials; title starts with `reportsBalancesTitlePrefix` and contains the Jalali date of `asOf`; both remaining 0 → exactly subtitle + `reportsNoBalanceMessage` (and no unreviewed block); receivable only with `overdueCount: 2` → receivable line then the overdue line `reportsOverdueLabelPrefix(2)…`, no payable line; unreviewed counts 1/0 → block has title, explain and only the income line; all-farms vs single uses `reportsBalancesSubtitle` vs `reportsBalancesCycleSubtitle`; no `-`/`−` anywhere.
  - `reportPdfEventRows`/`Headers`: empty without karnameh; for three events (arrival, sale with amount, high-mortality) in one single-farm report each row has 3 cells and 3 headers; the same events in an all-farms report have 4 cells, **the first** being the `farmName` and **the last** `formatJalali(event.day)` (`rows.first.last == formatJalali(day)`), and 4 headers in the same order; row order equals input order; a sale event's detail contains the formatted amount and no `-`; a 150-character farm name and medication title pass through unchanged.
  - `reportPdfEventsNoneMessage`: null without karnameh, null with events, the message with `events: []`.
  - `reportPdfRecordsSubtitle()` equals `AppStrings.reportsRecordsSubtitle`.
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
- Test: modify `test/features/reports/application/report_pdf_service_test.dart` (additions only)

**Interfaces:**
- Consumes: Task 1's functions; existing `sectionStyle`, `_unbreakable`, `pw.TableHelper.fromTextArray` usage for the category table (same `headerDirection`/`tableDirection: pw.TextDirection.rtl`).
- Produces: no new public API; `buildReportPdf` signature unchanged.

- [ ] **Step 1: Write the failing tests** (extend the file's existing helpers/fixtures; plain `test()`; every size comparison changes **exactly one** input so it proves that one wiring):
  - **Events table wired:** the same karnameh with 5 mixed events vs `events: []` → the PDF with events is **larger**.
  - **Financial sections wired:** the same report with `financials` (non-zero receipts/payments, receivable with overdue, unreviewed counts) vs `financials: null` → larger. Do this for a flock report and an all-farms report; both outputs start with `%PDF`.
  - **Karnameh line wired:** same report with a karnameh with `events: []` vs `karnameh: null` → larger.
  - **Null sections build:** `financials: null` and `karnameh: null` together, and each alone → builds (Review Focus 1).
  - **Long list:** 300 events and **1000 events** (over many days, all-farms so the farm column is present) → build without throwing (Review Focus 2).
  - **Long names:** an event with a 150-character farm name and a 150-character medication title builds (Review Focus 6).
- [ ] **Step 2: Run** — `flutter test test/features/reports/application/report_pdf_service_test.dart` → the new tests fail only where behaviour is missing (the null/long-name tests may already pass; the 1000-event test should fail with `TooManyPagesException` before `maxPages` is raised — say so in the report rather than forcing a failure elsewhere).
- [ ] **Step 3: Implement** in `buildReportPdf`:
  - pass an explicit generous `maxPages` (e.g. 500) to `pw.MultiPage`;
  - after the header lines: `reportPdfKarnamehLine(report)` as one `pw.Text` (omit when null) and a 16 pt gap, before «عملکرد گله»;
  - in the daily section replace the recorded-days `pw.Text` with `reportPdfRecordedDaysLine(report)`;
  - in the existing finance section, add `reportPdfRecordsSubtitle()` as one `pw.Text` directly under the `reportsFinanceSectionTitle` heading (the title stays);
  - after the existing finance lines and charts/category table: the cash-flow and balances sections as `sectionStyle` title + `pw.Text` lines (each omitted when its section is null), with 16 pt gaps;
  - last, when `karnameh != null`: the title `AppStrings.reportsEventsSheetTitle` (`sectionStyle`); then, if `reportPdfEventRows` is non-empty, `pw.TableHelper.fromTextArray(context: context, headers: reportPdfEventHeaders(report), data: reportPdfEventRows(report, currencyUnit), headerDirection/tableDirection: rtl`, headers repeated on every page, `columnWidths` giving the detail column `pw.FlexColumnWidth(2)` and the farm column (when present) `pw.FlexColumnWidth(1)`, kind and date intrinsic — indexed in the visual order of Task 1) — **not** wrapped in `_unbreakable`; otherwise `pw.Text(reportPdfEventsNoneMessage(report)!)`. No marker row.
- [ ] **Step 4: Verify** — the same test file → PASS; `flutter analyze` → no issues.
- [ ] **Step 5: Format and commit.**

```bash
git add lib/features/reports/application/report_pdf_service.dart test/features/reports/application/report_pdf_service_test.dart
git commit -m "feat(reports): add the karnameh line, financial sections and events table to the PDF"
```
(append the trailer; if `report_pdf_text.dart` or its test changed in this task, add those paths too)

---

### Task 3: Docs and final verification

**Files:**
- Modify: `CLAUDE.md` (the slice B sentence), `docs/superpowers/specs/2026-12-03-report-karnameh-design.md` (status line)
- Optionally modify: `lib/features/reports/domain/report_event_models.dart` — correct the `ReportEvent.farmName` doc comment (it says «null for one farm», but farm/cycle events carry the farm name; only an empty name becomes null) — and, if cheap, `lib/features/reports/presentation/report_events_sheet.dart` bucket header `Semantics(header: true)` with a test in `report_events_sheet_test.dart` (the B1 review's two cheap minors; skip either if it needs more than a few lines)

**Interfaces:** consumes everything above; produces nothing new.

- [ ] **Step 1: Update docs** — CLAUDE.md: slice B (B0, B1, B2) implemented on `feat/report-karnameh` (device check pending, PDF included); spec status line likewise. Keep each edit to one clause; no claim of a device check. Add one line to the device checklist in `docs/release-checklist.md`: the exported PDF reads date-rightmost in the events table, the hamza mark in «همهٔ» renders, and a long report paginates.
- [ ] **Step 2: Optional minors** as above (each with its test, red first).
- [ ] **Step 3: Verify** — `flutter analyze` → no issues; targeted: `flutter test test/features/reports/ test/integration_financial_report_test.dart` → PASS; the Persian-literal gate (Grep tool) over `lib/features/*/presentation/` → no matches; `flutter build apk --debug` → built (do not install).
- [ ] **Step 4: Commit** — docs (and minors) in one or two focused commits.

```bash
git add CLAUDE.md docs/release-checklist.md docs/superpowers/specs/2026-12-03-report-karnameh-design.md
git commit -m "docs(reports): mark slice B (karnameh, markers, PDF) as implemented"
```
(append the trailer; add the other changed paths for the minors commit)
