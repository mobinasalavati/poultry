# Reports PDF Export Implementation Plan

> phased-delivery: stage=phase-plan planning_baseline=30b477c80797570034c668025a8272f1a74da176 roadmap=unknown status=complete

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Let a farmer turn the Reports screen's current period/flock view into a PDF and hand it off through the OS's native share sheet (Android and iOS), instead of only ever seeing the figures on screen.

**Architecture:** A new pure-ish builder (`report_pdf_service.dart`) turns the screen's existing `ReportState` (plus the cycle-cost inputs the screen already computes) into PDF bytes, mirroring `ReportsScreen`'s sections as text and one table, using the app's already-bundled Vazirmatn font for correct Persian rendering. A new icon in `ReportsScreen`'s app bar triggers the build and immediately calls `Printing.sharePdf`.

**Tech Stack:** Flutter/Dart, the `pdf` package (pure-Dart PDF document builder, new dependency, resolves to `3.12.0` at time of writing), the `printing` package (native share-sheet bridge, new dependency, resolves to `5.14.3`), both verified against their installed source in this plan (not just their docs).

**Spec:** `docs/superpowers/specs/2026-09-13-reports-pdf-export-design.md`

## Global Constraints

- Every Persian string under `lib/features/*/presentation/` must be a named `AppStrings` constant — no inline literals (enforced by `grep -rnP "'[^']*[\x{0600}-\x{06FF}][^']*'" lib/features/*/presentation/`). `report_pdf_service.dart` lives under `application/`, outside that grep's scope, but this plan still sources every new PDF-facing string from `AppStrings` for consistency and to avoid duplicating text that already exists there.
- Money is always a canonical rial integer (`MoneyRial`, `lib/core/money/money.dart`); every amount in this plan is rendered through the existing `formatMoney`, never recomputed or reformatted by hand.
- FCR and cost-per-unit must show `AppStrings.insufficientData` rather than a fabricated zero when the underlying value is `null` — the same rule `ReportsScreen` already follows.
- `lib/app/design/tokens.dart` (`AppColors`, `AppSpacing`, `AppTypography`) governs on-screen Flutter widget UI only. The PDF page is a different rendering surface with its own point-based layout (the `pdf` package's own `pw.EdgeInsets`/`pw.TextStyle`); it does not reuse or need to match those tokens.
- `flutter analyze` and the full `flutter test` suite must stay clean after every task.
- Commands run via PowerShell with the project's pub mirror env vars set, e.g.:
  `powershell.exe -NoProfile -Command '$env:FLUTTER_STORAGE_BASE_URL="https://storage.flutter-io.cn"; $env:PUB_HOSTED_URL="https://pub.flutter-io.cn"; cd "C:\Users\Mobina\Desktop\Projects\Flutter\Poultryfarm"; <command>'`

---

### Task 1: Add the `pdf` and `printing` dependencies

**Files:**
- Modify: `pubspec.yaml` (insert after `  fl_chart:`)

**Interfaces:**
- Produces: `package:pdf/pdf.dart` and `package:pdf/widgets.dart` (the `pw.` prefix used throughout this plan), and `package:printing/printing.dart` (`Printing.sharePdf`), available to Task 2 and Task 3.

- [ ] **Step 1: Add the dependencies**

In `pubspec.yaml`, insert two new lines right after `  fl_chart:` and before the blank line preceding `dev_dependencies:`:

```yaml
  pdf:
  printing:
```

- [ ] **Step 2: Fetch packages**

Run:
```bash
powershell.exe -NoProfile -Command '$env:FLUTTER_STORAGE_BASE_URL="https://storage.flutter-io.cn"; $env:PUB_HOSTED_URL="https://pub.flutter-io.cn"; cd "C:\Users\Mobina\Desktop\Projects\Flutter\Poultryfarm"; flutter pub get'
```
Expected: `Got dependencies!`, with `pdf` (resolving to `3.12.0` at time of writing) and `printing` (resolving to `5.14.3`) listed as newly added in `pubspec.lock`, along with their transitive dependencies (`barcode`, `bidi`, `image`, `path_parsing`, `pdf_widget_wrapper`, `qr`).

- [ ] **Step 3: Verify the project still analyzes clean**

Run:
```bash
powershell.exe -NoProfile -Command '$env:FLUTTER_STORAGE_BASE_URL="https://storage.flutter-io.cn"; $env:PUB_HOSTED_URL="https://pub.flutter-io.cn"; cd "C:\Users\Mobina\Desktop\Projects\Flutter\Poultryfarm"; flutter analyze'
```
Expected: `No issues found!`

- [ ] **Step 4: Commit**

```bash
git add pubspec.yaml pubspec.lock
git commit -m "chore: add pdf and printing dependencies for reports export"
```

---

### Task 2: `report_pdf_service.dart` — build PDF bytes from a `ReportState`

**Files:**
- Create: `lib/features/reports/application/report_pdf_service.dart`
- Test: `test/features/reports/application/report_pdf_service_test.dart`

**Interfaces:**
- Consumes: `ReportState`, `ReportPeriod`, `ReportRange` (`lib/features/reports/domain/report_models.dart`); `CategoryAmount`, `buildExpenseByCategory(List<FinancialEntry>)` (`lib/features/reports/domain/report_chart_data.dart`); `CurrencyUnit`, `MoneyRial` (`lib/core/money/money.dart`); `formatMoney(MoneyRial, CurrencyUnit)` (`lib/core/money/money_format.dart`); `formatJalaliRange(DateTime, DateTime)` (`lib/core/date/jalali_date_service.dart`); `toPersianDigits(String)`, `groupThousands(String)` (`lib/core/format/persian_numerals.dart`); `costPerKg`, `costPerBird` (`lib/features/flocks/domain/flock_calculations.dart`); `Flock`, `FlockCloseout` (`lib/features/flocks/domain/flock_models.dart`); `AppStrings` (`lib/app/app_strings.dart`); the bundled font assets `assets/fonts/Vazirmatn-Regular.ttf` and `assets/fonts/Vazirmatn-Bold.ttf` (already declared in `pubspec.yaml`, loaded via `rootBundle`).
- Produces:
  - `final class CycleCostInputs { const CycleCostInputs({required FlockCloseout? closeout, required int totalExpensesRial}); }` — the same shape `ReportsScreen._CycleCostInputs` already builds; Task 3 replaces that private class with this one.
  - `Future<Uint8List> buildReportPdf({required ReportState report, required CurrencyUnit currencyUnit, required CycleCostInputs cycleCostInputs})` — assumes `report.flock` is non-null (the caller's responsibility; Task 3's export action is disabled otherwise). Returns PDF bytes for both later tasks.

- [ ] **Step 1: Add the two new `AppStrings` constants this task needs**

In `lib/app/app_strings.dart`, insert these four lines right after `reportsChartsNoDataMessage`'s value (after line 164, `'اطلاعات مالی کافی برای نمودار در این دوره وجود ندارد.';`) and before the blank line that precedes `// Finance`:

```dart
  static const reportsCategoryTableCategoryHeader = 'دسته';
  static const reportsCategoryTableAmountHeader = 'مبلغ';
  static const reportsExportPdfAction = 'خروجی PDF';
  static const reportsExportPdfError = 'ساخت فایل PDF با خطا مواجه شد';
```

- [ ] **Step 2: Write the failing test**

Create `test/features/reports/application/report_pdf_service_test.dart`:

```dart
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/features/finance/domain/finance_models.dart';
import 'package:poultryfarm/features/flocks/domain/flock_calculations.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';
import 'package:poultryfarm/features/reports/application/report_pdf_service.dart';
import 'package:poultryfarm/features/reports/domain/report_models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final flock = Flock(
    id: const FlockId('flock-1'),
    name: 'گله نمونه',
    initialBirds: 100,
    arrivalDate: DateTime.utc(2026, 1, 1),
    status: FlockStatus.active,
  );
  final range = ReportRange(
    start: DateTime.utc(2026, 1, 1),
    end: DateTime.utc(2026, 2, 1),
  );

  void expectValidPdf(Uint8List bytes) {
    expect(bytes, isNotEmpty);
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
  }

  test('builds a valid PDF for a flock with full data', () async {
    final report = ReportState(
      period: ReportPeriod.monthly,
      range: range,
      flock: flock,
      metrics: calculateFlockMetrics(
        initialBirds: flock.initialBirds,
        mortalityCounts: const [2, 3],
        totalFeedKg: 120,
        liveWeightGainKg: 80,
      ),
      dailyRecordCount: 2,
      totalMortality: 5,
      totalFeedKg: 120,
      totalWaterLiters: 200,
      financeSummary: const FinanceSummary(
        totalExpenses: MoneyRial(500000),
        totalIncome: MoneyRial(900000),
      ),
      financeEntries: [
        FinancialEntry(
          id: 'e1',
          flockId: flock.id,
          category: 'خوراک دام',
          amount: const MoneyRial(500000),
          direction: FinanceDirection.expense,
          entryDate: DateTime.utc(2026, 1, 10),
          paymentMethod: PaymentMethod.cash,
        ),
      ],
    );

    final bytes = await buildReportPdf(
      report: report,
      currencyUnit: CurrencyUnit.toman,
      cycleCostInputs: CycleCostInputs(
        closeout: FlockCloseout(
          flockId: const FlockId('flock-1'),
          closedAt: DateTime.utc(2026, 2, 1),
          soldBirds: 90,
          soldKg: 180,
        ),
        totalExpensesRial: 500000,
      ),
    );

    expectValidPdf(bytes);
  });

  test('builds a valid PDF with no daily records, no finance entries, and insufficient-data cost/FCR', () async {
    final report = ReportState(
      period: ReportPeriod.daily,
      range: range,
      flock: flock,
      metrics: calculateFlockMetrics(
        initialBirds: flock.initialBirds,
        mortalityCounts: const [],
        totalFeedKg: 0,
        liveWeightGainKg: null,
      ),
      financeSummary: const FinanceSummary(
        totalExpenses: MoneyRial(0),
        totalIncome: MoneyRial(0),
      ),
    );

    final bytes = await buildReportPdf(
      report: report,
      currencyUnit: CurrencyUnit.rial,
      cycleCostInputs: const CycleCostInputs(closeout: null, totalExpensesRial: 0),
    );

    expectValidPdf(bytes);
  });
}
```

- [ ] **Step 3: Run the test to verify it fails**

Run:
```bash
powershell.exe -NoProfile -Command '$env:FLUTTER_STORAGE_BASE_URL="https://storage.flutter-io.cn"; $env:PUB_HOSTED_URL="https://pub.flutter-io.cn"; cd "C:\Users\Mobina\Desktop\Projects\Flutter\Poultryfarm"; flutter test test/features/reports/application/report_pdf_service_test.dart'
```
Expected: FAIL — `report_pdf_service.dart` doesn't exist yet (`Target of URI doesn't exist`).

- [ ] **Step 4: Write the implementation**

Create `lib/features/reports/application/report_pdf_service.dart`:

```dart
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/widgets.dart' as pw;

import '../../../app/app_strings.dart';
import '../../../core/date/jalali_date_service.dart';
import '../../../core/format/persian_numerals.dart';
import '../../../core/money/money.dart';
import '../../../core/money/money_format.dart';
import '../../flocks/domain/flock_calculations.dart';
import '../../flocks/domain/flock_models.dart';
import '../domain/report_chart_data.dart';
import '../domain/report_models.dart';

/// The cycle-wide pair the cost-per-unit lines need: the flock's closeout
/// (absent while it is still active) and its whole-cycle expenses. The same
/// shape `ReportsScreen` computes for its own performance section — see
/// `ReportsScreen._cycleCostInputs`, which now returns this type.
final class CycleCostInputs {
  const CycleCostInputs({
    required this.closeout,
    required this.totalExpensesRial,
  });

  final FlockCloseout? closeout;
  final int totalExpensesRial;
}

/// Builds a PDF mirroring [ReportsScreen]'s on-screen sections for [report],
/// as text and one table — no chart images. Assumes `report.flock` and
/// `report.financeSummary` are non-null, which holds whenever a flock is
/// active (see `ReportController.watchReport`); the Reports screen disables
/// its export action when there is no active flock, so this is never called
/// otherwise.
Future<Uint8List> buildReportPdf({
  required ReportState report,
  required CurrencyUnit currencyUnit,
  required CycleCostInputs cycleCostInputs,
}) async {
  final regularData = await rootBundle.load(
    'assets/fonts/Vazirmatn-Regular.ttf',
  );
  final boldData = await rootBundle.load('assets/fonts/Vazirmatn-Bold.ttf');
  final regularFont = pw.Font.ttf(regularData);
  final boldFont = pw.Font.ttf(boldData);
  final titleStyle = pw.TextStyle(font: boldFont, fontSize: 18);
  final sectionStyle = pw.TextStyle(font: boldFont, fontSize: 14);

  final flock = report.flock!;
  final closeout = cycleCostInputs.closeout;
  final costPerKgRial = closeout == null
      ? null
      : costPerKg(
          totalExpensesRial: cycleCostInputs.totalExpensesRial,
          soldKg: closeout.soldKg,
        );
  final costPerBirdRial = closeout == null
      ? null
      : costPerBird(
          totalExpensesRial: cycleCostInputs.totalExpensesRial,
          soldBirds: closeout.soldBirds,
        );
  final categories = buildExpenseByCategory(report.financeEntries);

  final document = pw.Document(
    theme: pw.ThemeData.withFont(base: regularFont, bold: boldFont),
  );

  document.addPage(
    pw.MultiPage(
      textDirection: pw.TextDirection.rtl,
      build: (context) => [
        pw.Text('${flock.name} — ${_periodLabel(report.period)}', style: titleStyle),
        pw.Text(formatJalaliRange(report.range!.start, report.range!.end)),
        pw.SizedBox(height: 16),

        pw.Text(AppStrings.reportsFlockPerformanceSectionTitle, style: sectionStyle),
        pw.SizedBox(height: 4),
        pw.Text(
          '${AppStrings.reportsInitialBirdsLabelPrefix}${toPersianDigits(groupThousands('${flock.initialBirds}'))}',
        ),
        pw.Text(
          '${AppStrings.reportsLiveBirdsLabelPrefix}${toPersianDigits(groupThousands('${flock.initialBirds - report.totalMortality}'))}',
        ),
        pw.Text(
          '${AppStrings.reportsMortalityInPeriodLabelPrefix}${toPersianDigits(groupThousands('${report.totalMortality}'))}',
        ),
        pw.SizedBox(height: 16),

        pw.Text(AppStrings.reportsPerformanceSectionTitle, style: sectionStyle),
        pw.SizedBox(height: 4),
        pw.Text('${AppStrings.reportsFcrLabelPrefix}${_formatFcr(report.metrics?.fcr)}'),
        pw.Text('${AppStrings.reportsCostPerKgLabelPrefix}${_formatCost(costPerKgRial, currencyUnit)}'),
        pw.Text('${AppStrings.reportsCostPerBirdLabelPrefix}${_formatCost(costPerBirdRial, currencyUnit)}'),
        pw.SizedBox(height: 16),

        pw.Text(AppStrings.reportsDailySectionTitle, style: sectionStyle),
        pw.SizedBox(height: 4),
        if (report.dailyRecordCount == 0)
          pw.Text(AppStrings.reportsNoDailyRecordsMessage)
        else ...[
          pw.Text(
            '${AppStrings.reportsRecordedDaysLabelPrefix}${toPersianDigits(groupThousands('${report.dailyRecordCount}'))}',
          ),
          pw.Text(
            '${AppStrings.reportsFeedConsumedLabelPrefix}${toPersianDigits(groupThousands(report.totalFeedKg.toStringAsFixed(1)))}${AppStrings.reportsFeedConsumedUnitSuffix}',
          ),
          pw.Text(
            '${AppStrings.reportsWaterConsumedLabelPrefix}${toPersianDigits(groupThousands(report.totalWaterLiters.toStringAsFixed(1)))}${AppStrings.reportsWaterConsumedUnitSuffix}',
          ),
        ],
        pw.SizedBox(height: 16),

        pw.Text(AppStrings.reportsFinanceSectionTitle, style: sectionStyle),
        pw.SizedBox(height: 4),
        pw.Text(
          '${AppStrings.reportsIncomeLabelPrefix}${formatMoney(report.financeSummary!.totalIncome, currencyUnit)}',
        ),
        pw.Text(
          '${AppStrings.reportsExpensesLabelPrefix}${formatMoney(report.financeSummary!.totalExpenses, currencyUnit)}',
        ),
        pw.Text(
          '${AppStrings.reportsProfitLossLabelPrefix}${formatMoney(report.financeSummary!.profit, currencyUnit)}',
        ),
        pw.SizedBox(height: 16),

        pw.Text(AppStrings.reportsCategoryChartTitle, style: sectionStyle),
        pw.SizedBox(height: 4),
        if (categories.isEmpty)
          pw.Text(AppStrings.reportsChartsNoDataMessage)
        else
          pw.TableHelper.fromTextArray(
            context: context,
            headers: [
              AppStrings.reportsCategoryTableCategoryHeader,
              AppStrings.reportsCategoryTableAmountHeader,
            ],
            data: [
              for (final category in categories)
                [
                  category.category,
                  formatMoney(MoneyRial(category.amountRial), currencyUnit),
                ],
            ],
            headerDirection: pw.TextDirection.rtl,
            tableDirection: pw.TextDirection.rtl,
          ),
      ],
    ),
  );

  return document.save();
}

String _periodLabel(ReportPeriod period) => switch (period) {
  ReportPeriod.daily => AppStrings.reportsPeriodDaily,
  ReportPeriod.weekly => AppStrings.reportsPeriodWeekly,
  ReportPeriod.monthly => AppStrings.reportsPeriodMonthly,
  ReportPeriod.yearly => AppStrings.reportsPeriodYearly,
  ReportPeriod.custom => AppStrings.reportsPeriodCustom,
};

/// One decimal place, Persian digits — or [AppStrings.insufficientData] when
/// the flock's weight-gain data is absent. Same logic as
/// `ReportsScreen._formatFcr`, duplicated here because it's a private method
/// on that widget's State and Dart can't share a leading-underscore symbol
/// across files.
String _formatFcr(double? fcr) {
  if (fcr == null) return AppStrings.insufficientData;
  return toPersianDigits(fcr.toStringAsFixed(1));
}

/// A rial-per-unit cost through the same [formatMoney] machinery as every
/// other money figure here — or [AppStrings.insufficientData] when the input
/// is null. Same logic as `ReportsScreen._formatCost`, duplicated for the
/// same reason as [_formatFcr] above.
String _formatCost(double? costRial, CurrencyUnit unit) {
  if (costRial == null) return AppStrings.insufficientData;
  return formatMoney(MoneyRial(costRial.round()), unit);
}
```

- [ ] **Step 5: Run the test to verify it passes**

Run:
```bash
powershell.exe -NoProfile -Command '$env:FLUTTER_STORAGE_BASE_URL="https://storage.flutter-io.cn"; $env:PUB_HOSTED_URL="https://pub.flutter-io.cn"; cd "C:\Users\Mobina\Desktop\Projects\Flutter\Poultryfarm"; flutter test test/features/reports/application/report_pdf_service_test.dart'
```
Expected: `All tests passed!`

- [ ] **Step 6: Run the full suite and analyzer**

Run:
```bash
powershell.exe -NoProfile -Command '$env:FLUTTER_STORAGE_BASE_URL="https://storage.flutter-io.cn"; $env:PUB_HOSTED_URL="https://pub.flutter-io.cn"; cd "C:\Users\Mobina\Desktop\Projects\Flutter\Poultryfarm"; flutter analyze; flutter test'
```
Expected: `No issues found!`, then `All tests passed!`

- [ ] **Step 7: Commit**

```bash
git add lib/app/app_strings.dart lib/features/reports/application/report_pdf_service.dart test/features/reports/application/report_pdf_service_test.dart
git commit -m "feat: build a PDF from a report's on-screen data"
```

---

### Task 3: Wire the export icon into `ReportsScreen`

**Files:**
- Modify: `lib/features/reports/presentation/reports_screen.dart`
- Test: `test/features/reports/presentation/reports_screen_test.dart`

**Interfaces:**
- Consumes: `CycleCostInputs`, `buildReportPdf` (Task 2, `lib/features/reports/application/report_pdf_service.dart`); `Printing.sharePdf({required Uint8List bytes, String filename, Rect? bounds})` (`package:printing/printing.dart`, verified against the installed `printing: 5.14.3` source — the parameter is `bounds`, a `Rect`, not `sharePositionOrigin`); `AppStrings.reportsExportPdfAction`, `AppStrings.reportsExportPdfError` (Task 2).
- Produces: nothing further tasks depend on — this is the plan's last task.

- [ ] **Step 1: Write the failing tests**

Add two new `testWidgets` blocks to `test/features/reports/presentation/reports_screen_test.dart`, right before the file's closing `}` of `void main()` (after the last existing `testWidgets(...)` block, before line 507's `}`):

```dart
  testWidgets('export-PDF icon is disabled without an active flock', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ReportsScreen(
          controller: _controller(const ReportState()),
          currencyUnit: CurrencyUnit.toman,
        ),
      ),
    );
    await tester.pump();

    final button = tester.widget<IconButton>(
      find.byIcon(Icons.picture_as_pdf),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('export-PDF icon is enabled with an active flock', (
    tester,
  ) async {
    final flock = Flock(
      id: const FlockId('flock-1'),
      name: 'گله نمونه',
      initialBirds: 100,
      arrivalDate: DateTime.now(),
      status: FlockStatus.active,
    );
    final state = ReportState(flock: flock);

    await tester.pumpWidget(
      MaterialApp(
        home: ReportsScreen(
          controller: _controller(state),
          currencyUnit: CurrencyUnit.toman,
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    final button = tester.widget<IconButton>(
      find.byIcon(Icons.picture_as_pdf),
    );
    expect(button.onPressed, isNotNull);
  });
```

- [ ] **Step 2: Run the tests to verify they fail**

Run:
```bash
powershell.exe -NoProfile -Command '$env:FLUTTER_STORAGE_BASE_URL="https://storage.flutter-io.cn"; $env:PUB_HOSTED_URL="https://pub.flutter-io.cn"; cd "C:\Users\Mobina\Desktop\Projects\Flutter\Poultryfarm"; flutter test test/features/reports/presentation/reports_screen_test.dart'
```
Expected: FAIL — `find.byIcon(Icons.picture_as_pdf)` finds nothing yet (`Bad state: No element`).

- [ ] **Step 3: Replace the screen's private `_CycleCostInputs` with the shared one**

In `lib/features/reports/presentation/reports_screen.dart`, add this import alongside the existing ones (after the `report_models.dart` import):

```dart
import '../application/report_pdf_service.dart';
```

Delete the private class at the end of the file (currently lines 533-543):
```dart
/// The cycle-wide pair the cost-per-unit lines are computed from: the flock's
/// closeout (absent while it is still active) and its whole-cycle expenses.
final class _CycleCostInputs {
  const _CycleCostInputs({
    required this.closeout,
    required this.totalExpensesRial,
  });

  final FlockCloseout? closeout;
  final int totalExpensesRial;
}
```

Then replace every remaining occurrence of `_CycleCostInputs` in the file (the `_cycleCostInputs` method's return type and its `FutureBuilder<_CycleCostInputs>` type argument) with `CycleCostInputs` — the class Task 2 already defined with the identical shape.

- [ ] **Step 4: Restructure `build()` so the app bar can see the current report**

The export icon needs to know whether a flock is active (`report.flock`) to enable/disable itself, but the current `build()` builds the `AppBar` outside the `StreamBuilder` that produces `report`. Replace the whole `build()` method (currently lines 55-95, from `@override` through its closing `}`; line 96 is the blank separator before `_periodSelector` and stays) with:

```dart
  final _exportButtonKey = GlobalKey();
  String? _pdfError;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<ReportState>(
      stream: _reportStream,
      builder: (context, snapshot) {
        final report = snapshot.data;
        return Scaffold(
          appBar: AppBar(
            title: const Text(AppStrings.reportsTitle),
            actions: [
              IconButton(
                key: _exportButtonKey,
                icon: const Icon(Icons.picture_as_pdf),
                tooltip: AppStrings.reportsExportPdfAction,
                onPressed: report?.flock == null
                    ? null
                    : () => _exportPdf(report!),
              ),
            ],
          ),
          body: _body(snapshot, report),
        );
      },
    );
  }

  Widget _body(AsyncSnapshot<ReportState> snapshot, ReportState? report) {
    if (snapshot.hasError) {
      return const Center(
        child: Text(AppStrings.reportsFetchError, style: AppTypography.body),
      );
    }
    if (report == null) {
      return const Center(child: CircularProgressIndicator());
    }
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.screenPadding),
      children: [
        if (_pdfError != null)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: Text(
              _pdfError!,
              style: AppTypography.body.copyWith(color: AppColors.rust),
            ),
          ),
        _periodSelector(context),
        if (_period == ReportPeriod.custom) _customRangeButton(context),
        if (report.flock == null)
          const Padding(
            padding: EdgeInsets.all(AppSpacing.xl),
            child: Text(
              AppStrings.reportsNoFlockMessage,
              textAlign: TextAlign.center,
              style: AppTypography.body,
            ),
          )
        else
          ..._reportCards(context, report),
      ],
    );
  }
```

Place the two new fields (`_exportButtonKey`, `_pdfError`) with the state class's other fields (near `_period` at the top of `_ReportsScreenState`) rather than inline where shown above — the snippet groups them together only for this step's readability.

- [ ] **Step 5: Add the export handler**

Add this method to `_ReportsScreenState`, near `_cycleCostInputs`:

```dart
  Future<void> _exportPdf(ReportState report) async {
    setState(() => _pdfError = null);
    try {
      final inputs = await _cycleCostInputs(report.flock!.id);
      final bytes = await buildReportPdf(
        report: report,
        currencyUnit: widget.currencyUnit,
        cycleCostInputs: inputs,
      );
      final renderBox =
          _exportButtonKey.currentContext?.findRenderObject() as RenderBox?;
      final bounds = renderBox == null
          ? null
          : renderBox.localToGlobal(Offset.zero) & renderBox.size;
      await Printing.sharePdf(
        bytes: bytes,
        filename: 'report.pdf',
        bounds: bounds,
      );
    } catch (_) {
      if (mounted) {
        setState(() => _pdfError = AppStrings.reportsExportPdfError);
      }
    }
  }
```

Add the import this needs, alongside the others:
```dart
import 'package:printing/printing.dart';
```

- [ ] **Step 6: Run the tests to verify they pass**

Run:
```bash
powershell.exe -NoProfile -Command '$env:FLUTTER_STORAGE_BASE_URL="https://storage.flutter-io.cn"; $env:PUB_HOSTED_URL="https://pub.flutter-io.cn"; cd "C:\Users\Mobina\Desktop\Projects\Flutter\Poultryfarm"; flutter test test/features/reports/presentation/reports_screen_test.dart'
```
Expected: `All tests passed!` — including every pre-existing test in this file (the `build()` restructuring in Step 4 preserves the exact same rendered text/widgets for every snapshot state, so none of them should need changes).

- [ ] **Step 7: Run the full suite and analyzer**

Run:
```bash
powershell.exe -NoProfile -Command '$env:FLUTTER_STORAGE_BASE_URL="https://storage.flutter-io.cn"; $env:PUB_HOSTED_URL="https://pub.flutter-io.cn"; cd "C:\Users\Mobina\Desktop\Projects\Flutter\Poultryfarm"; flutter analyze; flutter test'
```
Expected: `No issues found!`, then `All tests passed!`

- [ ] **Step 8: Commit**

```bash
git add lib/features/reports/presentation/reports_screen.dart test/features/reports/presentation/reports_screen_test.dart
git commit -m "feat: add a PDF export action to the Reports screen"
```

---

## Manual device verification (not covered by `flutter test`)

Per `docs/release-checklist.md`'s existing convention, the actual share-sheet interaction is device-only: after this plan lands, open the Reports screen on a real device with an active flock, tap the new PDF icon, and confirm the native share sheet opens with a readable PDF (Persian text renders correctly, right-to-left, no boxes/tofu glyphs) — on both an Android device and an iPhone/iPad if one is available, since the `bounds` handling in Task 3 specifically targets iPad's popover requirement.
