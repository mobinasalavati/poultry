import 'dart:typed_data';

import '../../../support/farm_fakes.dart';
import '../../../support/ui_preview.dart';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/pdf.dart';
import 'package:poultryfarm/app/app_strings.dart';
import 'package:poultryfarm/app/app_theme.dart';
import 'package:poultryfarm/app/design/chart_block.dart';
import 'package:poultryfarm/app/design/chart_palette.dart';
import 'package:poultryfarm/app/design/tokens.dart';
import 'package:poultryfarm/app/design/ledger_row.dart';
import 'package:poultryfarm/core/date/jalali_date_service.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/core/money/money_format.dart';
import 'package:poultryfarm/features/daily_logs/data/daily_log_repository.dart';
import 'package:poultryfarm/features/daily_logs/domain/daily_log_models.dart';
import 'package:poultryfarm/features/finance/data/finance_repository.dart';
import 'package:poultryfarm/features/finance/domain/finance_models.dart';
import 'package:poultryfarm/features/flocks/data/flock_repository.dart';
import 'package:poultryfarm/features/farms/domain/farm_models.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';
import 'package:poultryfarm/features/reports/application/report_chart_labels.dart';
import 'package:poultryfarm/features/reports/application/report_controller.dart';
import 'package:poultryfarm/features/reports/domain/report_chart_data.dart';
import 'package:poultryfarm/features/reports/domain/report_chart_layout.dart';
import 'package:poultryfarm/features/reports/domain/report_event_models.dart';
import 'package:poultryfarm/features/reports/domain/report_financial_models.dart';
import 'package:poultryfarm/features/reports/domain/report_models.dart';
import 'package:poultryfarm/features/reports/presentation/report_category_sheet.dart';
import 'package:poultryfarm/features/reports/application/report_karnameh_text.dart';
import 'package:poultryfarm/features/reports/presentation/report_event_markers.dart';
import 'package:poultryfarm/features/reports/presentation/report_events_sheet.dart';
import 'package:poultryfarm/features/reports/presentation/report_karnameh_summary.dart';
import 'package:poultryfarm/features/reports/presentation/reports_screen.dart';
import 'package:printing/printing.dart';
import 'package:printing/src/interface.dart';
import 'package:shamsi_date/shamsi_date.dart';
import '../../../support/fakes.dart';

void main() {
  Flock closedFlock() => Flock(
    farmId: const FarmId('farm-1'),
    id: const FlockId('flock-old'),
    name: 'گله قدیمی',
    initialBirds: 100,
    arrivalDate: DateTime.utc(2025, 10, 1),
    status: FlockStatus.completed,
  );
  final closedCloseout = FlockCloseout(
    flockId: const FlockId('flock-old'),
    closedAt: DateTime.utc(2025, 12, 1),
    soldBirds: 90,
  );
  ReportState farmState() => ReportState(
    flock: _activeFlock(),
    financeSummary: const FinanceSummary(
      totalExpenses: MoneyRial(0),
      totalIncome: MoneyRial(0),
    ),
  );
  final threeFarms = [
    fakeFarm('farm-1', name: 'مرغداری آزمون'),
    fakeFarm('farm-2', name: 'شمال'),
    fakeFarm('farm-3', name: 'قدیمی', status: FarmStatus.archived),
  ];

  Future<void> choose(WidgetTester tester, Key chip, String label) async {
    await tester.tap(find.byKey(chip));
    await tester.pumpAndSettle();
    await tester.tap(find.text(label).last);
    await tester.pump();
    await tester.pump();
  }

  testWidgets('the farm chip lists every farm, archived ones labelled, and '
      'all farms', (tester) async {
    await _pumpReports(tester, _controller(farmState()), farms: threeFarms);

    await tester.tap(find.byKey(_farmChipKey));
    await tester.pumpAndSettle();

    expect(find.text('شمال'), findsOneWidget);
    expect(find.text('قدیمی'), findsOneWidget);
    expect(find.text(AppStrings.farmStatusArchived), findsOneWidget);
    expect(find.text(AppStrings.reportsAllFarms), findsOneWidget);
  });

  testWidgets('choosing an archived farm subscribes with its farmId', (
    tester,
  ) async {
    final flocks = _FlockRepository(_activeFlock());
    await _pumpReports(
      tester,
      _controller(farmState(), flocks: flocks, farms: threeFarms),
      farms: threeFarms,
    );

    await choose(tester, _farmChipKey, 'قدیمی');

    expect(flocks.requestedFarms.last, const FarmId('farm-3'));
  });

  testWidgets('a closed cycle switches the period to its own dates and the '
      'active cycle restores the earlier period', (tester) async {
    final flocks = _FlockRepository(
      _activeFlock(),
      history: [closedFlock()],
      closeouts: {closedFlock().id: closedCloseout},
    );
    await _pumpReports(
      tester,
      _controller(farmState(), flocks: flocks),
      cycles: [_activeFlock(), closedFlock()],
    );
    await tester.tap(find.text(AppStrings.reportsPeriodWeekly));
    await tester.pump();

    await choose(tester, _cycleChipKey, 'گله قدیمی');

    expect(flocks.requestedFlocks, contains(closedFlock().id));
    expect(
      find.text(
        formatJalaliRange(closedFlock().arrivalDate, closedCloseout.closedAt),
      ),
      findsOneWidget,
    );

    await choose(tester, _cycleChipKey, AppStrings.reportsCycleActive);

    final weekly = tester.widget<ChoiceChip>(
      find.widgetWithText(ChoiceChip, AppStrings.reportsPeriodWeekly),
    );
    expect(weekly.selected, isTrue);
  });

  group('all farms', () {
    final income = FinancialEntry(
      id: 'income-1',
      flockId: const FlockId('flock-x'),
      category: 'فروش',
      amount: const MoneyRial(400000),
      direction: FinanceDirection.income,
      entryDate: DateTime.now(),
      paymentMethod: PaymentMethod.cash,
    );

    Future<void> pumpAllFarms(WidgetTester tester) async {
      _widenViewportForFinanceSection(tester);
      await _pumpReports(
        tester,
        _controller(
          farmState(),
          farms: threeFarms,
          allFarmsSource: FakeAllFarmsReportSource(entries: [income]),
        ),
        farms: threeFarms,
      );
      await choose(tester, _farmChipKey, AppStrings.reportsAllFarms);
      await tester.pumpAndSettle();
    }

    testWidgets('disable the cycle chip, drop the per-cycle indicators and '
        'still show the summed totals', (tester) async {
      await pumpAllFarms(tester);

      expect(tester.takeException(), isNull);
      expect(
        tester.widget<ActionChip>(find.byKey(_cycleChipKey)).onPressed,
        isNull,
      );
      expect(find.text(AppStrings.reportsPerformanceSectionTitle), findsNothing);
      expect(
        find.textContaining(AppStrings.reportsCostPerKgLabelPrefix),
        findsNothing,
      );
      expect(find.text(AppStrings.reportsAllFarmsCycleNote), findsOneWidget);
      expect(find.textContaining('۴۰,۰۰۰ تومان'), findsWidgets);
    });

    testWidgets('export a PDF without a flock', (tester) async {
      final fakePlatform = _FakePrintingPlatform();
      final originalPlatform = PrintingPlatform.instance;
      PrintingPlatform.instance = fakePlatform;
      addTearDown(() => PrintingPlatform.instance = originalPlatform);
      await pumpAllFarms(tester);

      await tester.tap(find.widgetWithIcon(IconButton, Icons.picture_as_pdf));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text(AppStrings.reportsExportPdfError), findsNothing);
      expect(String.fromCharCodes(fakePlatform.capturedBytes!.take(4)), '%PDF');
    });
  });

  testWidgets(
    'daily expenses and loss summaries are sign free and explicitly labelled',
    (tester) async {
      final semantics = tester.ensureSemantics();
      try {
        await _pumpReports(
          tester,
          _controller(
            ReportState(
              flock: _activeFlock(),
              financeSummary: const FinanceSummary(
                totalExpenses: MoneyRial(10000),
                totalIncome: MoneyRial(0),
              ),
            ),
            financeEntries: [
              _financeEntry(id: 'cost', category: 'خوراک ویژه', amount: 10000),
            ],
          ),
        );
        await tester.tap(find.text(AppStrings.reportsPeriodDaily));
        await tester.pumpAndSettle();
        final row = find.byType(LedgerRow);
        expect(
          find.descendant(of: row, matching: find.text('۱,۰۰۰ تومان')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: row, matching: find.text('-۱,۰۰۰ تومان')),
          findsNothing,
        );
        expect(find.text('-۱,۰۰۰ تومان'), findsNothing);
        expect(find.text('زیان: ۱,۰۰۰ تومان'), findsOneWidget);
        expect(find.text('زیان این بازه'), findsOneWidget);
        await tester.ensureVisible(row);
        await tester.pumpAndSettle();
        expect(find.bySemanticsLabel('هزینه: ۱,۰۰۰ تومان'), findsOneWidget);
      } finally {
        semantics.dispose();
      }
    },
  );

  testWidgets('financial overview and report charts render together', (
    tester,
  ) async {
    await pumpUiPreview(
      tester,
      ReportsScreen(farms: Stream.value([fakeFarm('farm-1')]), cyclesFor: (_) async => const [], 
        farmId: const FarmId('farm-1'),
        farmName: 'مرغداری آزمون',
        controller: _controller(
          ReportState(
            flock: _activeFlock(),
            totalMortality: 5,
            financeSummary: const FinanceSummary(
              totalExpenses: MoneyRial(40000000),
              totalIncome: MoneyRial(75000000),
            ),
          ),
          financeEntries: [
            _financeEntry(
              id: 'sale',
              category: 'فروش',
              amount: 75000000,
              direction: FinanceDirection.income,
            ),
            _financeEntry(id: 'feed', category: 'دان', amount: 30000000),
            _financeEntry(id: 'care', category: 'دارو', amount: 10000000),
          ],
        ),
        currencyUnit: CurrencyUnit.toman,
      ),
      'reports',
    );
    expect(find.text(AppStrings.reportsOverview), findsOneWidget);
    expect(find.byType(BarChart), findsOneWidget);
  });

  testWidgets('date arrows keep physical left and right directions in RTL', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        builder: (_, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
        home: ReportsScreen(farms: Stream.value([fakeFarm('farm-1')]), cyclesFor: (_) async => const [], 
        farmId: const FarmId('farm-1'),
        farmName: 'مرغداری آزمون',
          controller: _controller(const ReportState()),
          currencyUnit: CurrencyUnit.toman,
        ),
      ),
    );
    await tester.pumpAndSettle();
    final previous = find.widgetWithIcon(IconButton, Icons.chevron_left);
    final next = find.widgetWithIcon(IconButton, Icons.chevron_right);
    expect(tester.getCenter(previous).dx, lessThan(tester.getCenter(next).dx));
    final previousIcon = tester.widget<Icon>(
      find.descendant(of: previous, matching: find.byType(Icon)),
    );
    expect(previousIcon.icon, Icons.chevron_left);
    expect(previousIcon.textDirection, TextDirection.ltr);
  });

  for (final width in [360.0, 412.0]) {
    testWidgets(
      'report cards fit narrow RTL screens at large text width $width',
      (tester) async {
        tester.view.physicalSize = Size(width, 860);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final state = ReportState(
          flock: _activeFlock(),
          totalMortality: 5,
          financeSummary: const FinanceSummary(
            totalExpenses: MoneyRial(9999999999999),
            totalIncome: MoneyRial(1000),
          ),
        );
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.build(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(1.5)),
              child: Directionality(
                textDirection: TextDirection.rtl,
                child: child!,
              ),
            ),
            home: ReportsScreen(farms: Stream.value([fakeFarm('farm-1')]), cyclesFor: (_) async => const [], 
        farmId: const FarmId('farm-1'),
        farmName: 'مرغداری آزمون',
              controller: _controller(
                state,
                financeEntries: [
                  _financeEntry(
                    id: 'long',
                    category: List.filled(20, 'خوراک').join(' '),
                    amount: 9999999999999,
                  ),
                ],
              ),
              currencyUnit: CurrencyUnit.toman,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(AppStrings.reportsOverview), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text(AppStrings.reportsCategoryChartTitle),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byType(PieChart), findsOneWidget);
      },
    );
  }

  testWidgets('report screen puts records, cash flow and balances before '
      'the trend charts', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(800, 3000);
    addTearDown(tester.view.reset);
    final today = DateTime.now();
    final deal = FinancialEntry(
      id: 'deal-1',
      flockId: _activeFlock().id,
      category: 'فروش',
      amount: const MoneyRial(1000),
      direction: FinanceDirection.income,
      entryDate: DateTime.utc(today.year, today.month, today.day),
      paymentMethod: PaymentMethod.credit,
      settlementState: EntrySettlementState.tracked,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: ReportsScreen(
          farms: Stream.value([fakeFarm('farm-1')]),
          cyclesFor: (_) async => const [],
          farmId: const FarmId('farm-1'),
          farmName: 'مرغداری آزمون',
          controller: _controller(
            ReportState(
              flock: _activeFlock(),
              financeSummary: const FinanceSummary(
                totalExpenses: MoneyRial(0),
                totalIncome: MoneyRial(1000),
              ),
            ),
            financeEntries: [deal],
            allFarmsSource: FakeAllFarmsReportSource(
              allocations: [
                ReportAllocation(
                  entryId: 'deal-1',
                  date: DateTime.utc(today.year, today.month, today.day),
                  amount: const MoneyRial(250),
                ),
              ],
            ),
          ),
          currencyUnit: CurrencyUnit.toman,
        ),
      ),
    );
    await tester.pumpAndSettle();

    double top(Finder finder) => tester.getTopLeft(finder).dy;
    final records = top(find.text(AppStrings.reportsRecordsSectionTitle));
    final cashFlow = top(find.text(AppStrings.reportsCashFlowSectionTitle));
    final balances = top(
      find.textContaining(AppStrings.reportsBalancesTitlePrefix),
    );
    final trend = top(find.text(AppStrings.reportsTrendSectionTitle));
    expect(records, lessThan(cashFlow));
    expect(cashFlow, lessThan(balances));
    expect(balances, lessThan(trend));
    // The old heading is only the PDF's now.
    expect(find.text(AppStrings.reportsFinanceSectionTitle), findsNothing);
  });

  testWidgets('report screen without a flock shows none of the new '
      'sections', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ReportsScreen(
          farms: Stream.value([fakeFarm('farm-1')]),
          cyclesFor: (_) async => const [],
          farmId: const FarmId('farm-1'),
          farmName: 'مرغداری آزمون',
          controller: _controller(const ReportState()),
          currencyUnit: CurrencyUnit.toman,
        ),
      ),
    );
    await tester.pump();

    expect(find.text(AppStrings.reportsCashFlowSectionTitle), findsNothing);
    expect(find.byKey(const ValueKey('report-balances')), findsNothing);
    expect(find.text(AppStrings.reportsTrendSectionTitle), findsNothing);
  });

  testWidgets('shows an empty state without an active flock', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ReportsScreen(farms: Stream.value([fakeFarm('farm-1')]), cyclesFor: (_) async => const [], 
        farmId: const FarmId('farm-1'),
        farmName: 'مرغداری آزمون',
          controller: _controller(const ReportState()),
          currencyUnit: CurrencyUnit.toman,
        ),
      ),
    );
    await tester.pump();

    expect(find.text('گزارش‌ها'), findsOneWidget);
    expect(
      find.text('برای مشاهده گزارش، ابتدا یک گله ایجاد کنید.'),
      findsOneWidget,
    );
  });

  testWidgets('shows flock, daily, and financial report values', (
    tester,
  ) async {
    final flock = Flock(
      farmId: const FarmId('farm-1'),
      id: const FlockId('flock-1'),
      name: 'گله نمونه',
      initialBirds: 100,
      arrivalDate: DateTime.now(),
      status: FlockStatus.active,
    );
    final state = ReportState(
      flock: flock,
      dailyRecordCount: 2,
      totalMortality: 5,
      totalFeedKg: 22.5,
      totalWaterLiters: 38,
      financeSummary: const FinanceSummary(
        totalExpenses: MoneyRial(150),
        totalIncome: MoneyRial(400),
      ),
    );

    _widenViewportForFinanceSection(tester);
    await tester.pumpWidget(
      MaterialApp(
        home: ReportsScreen(farms: Stream.value([fakeFarm('farm-1')]), cyclesFor: (_) async => const [], 
        farmId: const FarmId('farm-1'),
        farmName: 'مرغداری آزمون',
          controller: _controller(state),
          currencyUnit: CurrencyUnit.toman,
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.textContaining('پرندگان اولیه: ۱۰۰'), findsOneWidget);
    expect(find.textContaining('پرندگان اولیه: ۱۰۰'), findsOneWidget);
    expect(find.textContaining('تلفات در دوره: ۵'), findsOneWidget);
    expect(find.text(AppStrings.reportsDailySectionTitle), findsOneWidget);
    expect(find.textContaining('مصرف دان: ۲۲.۵ کیلوگرم'), findsOneWidget);
    expect(find.textContaining('مصرف آب: ۳۸.۰ لیتر'), findsOneWidget);
    expect(find.textContaining('درآمد: ۴۰ تومان'), findsOneWidget);
    expect(find.textContaining('هزینه: ۱۵ تومان'), findsOneWidget);

    // Money renders through formatMoney: Persian digits + the unit word, and
    // never the pre-plan ASCII form 'درآمد: 400 ...'.
    expect(find.textContaining('تومان'), findsWidgets);
    expect(find.textContaining('درآمد: 400'), findsNothing);
    expect(find.textContaining('درآمد: ۴۰۰'), findsNothing);

    // Raw-timestamp regression guard: no report value leaks a Gregorian
    // DateTime.toString() ('YYYY-MM-DD HH:MM:SS.000').
    expect(find.textContaining('00:00:00'), findsNothing);
    expect(find.textContaining('.000'), findsNothing);
  });

  testWidgets('custom-range button shows the default label, never a raw timestamp', (
    tester,
  ) async {
    // No active flock keeps the screen to just the period selector, the
    // custom-range button, and the empty-state sentence — none of which contain
    // an ASCII ':' — so a raw HH:MM:SS timestamp leak would stand out.
    await tester.pumpWidget(
      MaterialApp(
        home: ReportsScreen(farms: Stream.value([fakeFarm('farm-1')]), cyclesFor: (_) async => const [], 
        farmId: const FarmId('farm-1'),
        farmName: 'مرغداری آزمون',
          controller: _controller(const ReportState()),
          currencyUnit: CurrencyUnit.toman,
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    // Switch the period selector to 'بازه دلخواه' (custom). The period selector
    // is now a SegmentedButton (plan-010 task-10) whose segments are tappable
    // directly, without opening a menu first — unlike the old
    // DropdownButtonFormField, which needed a tap-to-open then tap-to-select
    // sequence. The five segments overflow the default test viewport width, so
    // the selector is wrapped in a horizontally scrollable container; the
    // 'بازه دلخواه' segment starts off-screen and must be scrolled into view
    // before it can be hit-tested. The Gregorian showDatePicker itself can't be
    // driven headlessly, but selecting the period is enough to render the
    // custom-range button in its unpicked state.
    await tester.ensureVisible(find.text('بازه دلخواه'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('بازه دلخواه'));
    await tester.pumpAndSettle();

    // With no range picked yet, the button shows the literal default label,
    // not a formatJalaliRange result and definitely not a raw DateTime string.
    expect(find.widgetWithText(OutlinedButton, 'انتخاب بازه'), findsOneWidget);
    expect(find.textContaining(':'), findsNothing);
    expect(find.textContaining('00:00:00'), findsNothing);
    expect(find.textContaining('.000'), findsNothing);
  });

  testWidgets(
    'shows insufficient-data for FCR when weight-gain data is absent',
    (tester) async {
      final flock = Flock(
        farmId: const FarmId('farm-1'),
        id: const FlockId('flock-1'),
        name: 'گله نمونه',
        initialBirds: 100,
        arrivalDate: DateTime.now(),
        status: FlockStatus.active,
      );
      final state = ReportState(
        flock: flock,
        totalFeedKg: 500,
        financeSummary: const FinanceSummary(
          totalExpenses: MoneyRial(1000000),
          totalIncome: MoneyRial(0),
        ),
      );

      // No liveWeightGainKg on the underlying log, so the real controller's
      // fold (report_controller.dart) produces metrics.fcr == null — the
      // common, honest case (override #4: FCR needs a farmer-entered weight
      // sample that most daily logs won't carry).
      await tester.pumpWidget(
        MaterialApp(
          home: ReportsScreen(farms: Stream.value([fakeFarm('farm-1')]), cyclesFor: (_) async => const [], 
        farmId: const FarmId('farm-1'),
        farmName: 'مرغداری آزمون',
            controller: _controller(state),
            currencyUnit: CurrencyUnit.toman,
          ),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(
        find.textContaining(
          '${AppStrings.reportsFcrLabelPrefix}${AppStrings.insufficientData}',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets('shows a real FCR number when weight-gain data is present', (
    tester,
  ) async {
    final flock = Flock(
      farmId: const FarmId('farm-1'),
      id: const FlockId('flock-1'),
      name: 'گله نمونه',
      initialBirds: 100,
      arrivalDate: DateTime.now(),
      status: FlockStatus.active,
    );
    final state = ReportState(
      flock: flock,
      totalFeedKg: 500,
      financeSummary: const FinanceSummary(
        totalExpenses: MoneyRial(1000000),
        totalIncome: MoneyRial(0),
      ),
    );

    // totalFeedKg 500 / liveWeightGainKg 200 == fcr 2.5.
    await tester.pumpWidget(
      MaterialApp(
        home: ReportsScreen(farms: Stream.value([fakeFarm('farm-1')]), cyclesFor: (_) async => const [], 
        farmId: const FarmId('farm-1'),
        farmName: 'مرغداری آزمون',
          controller: _controller(state, liveWeightGainKg: 200),
          currencyUnit: CurrencyUnit.toman,
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(
      find.textContaining('${AppStrings.reportsFcrLabelPrefix}۲.۵'),
      findsOneWidget,
    );
    expect(
      find.textContaining(
        '${AppStrings.reportsFcrLabelPrefix}${AppStrings.insufficientData}',
      ),
      findsNothing,
    );
  });

  testWidgets('shows insufficient-data for both cost figures without a closeout', (
    tester,
  ) async {
    final flock = Flock(
      farmId: const FarmId('farm-1'),
      id: const FlockId('flock-1'),
      name: 'گله نمونه',
      initialBirds: 100,
      arrivalDate: DateTime.now(),
      status: FlockStatus.active,
    );
    final state = ReportState(
      flock: flock,
      financeSummary: const FinanceSummary(
        totalExpenses: MoneyRial(1000000),
        totalIncome: MoneyRial(0),
      ),
    );

    // The realistic "still active" case: the flock has no closeout yet, so
    // both cost figures must render the honest "insufficient data" string,
    // never a fabricated zero.
    await tester.pumpWidget(
      MaterialApp(
        home: ReportsScreen(farms: Stream.value([fakeFarm('farm-1')]), cyclesFor: (_) async => const [], 
        farmId: const FarmId('farm-1'),
        farmName: 'مرغداری آزمون',
          controller: _controller(state),
          currencyUnit: CurrencyUnit.toman,
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    // One more pump lets the nested FutureBuilder<FlockCloseout?> resolve.
    await tester.pump();

    expect(
      find.textContaining(
        '${AppStrings.reportsCostPerKgLabelPrefix}${AppStrings.insufficientData}',
      ),
      findsOneWidget,
    );
    expect(
      find.textContaining(
        '${AppStrings.reportsCostPerBirdLabelPrefix}${AppStrings.insufficientData}',
      ),
      findsOneWidget,
    );
  });

  testWidgets('shows real cost-per-kg and cost-per-bird once a closeout exists', (
    tester,
  ) async {
    final flock = Flock(
      farmId: const FarmId('farm-1'),
      id: const FlockId('flock-1'),
      name: 'گله نمونه',
      initialBirds: 100,
      arrivalDate: DateTime.now(),
      // Deliberately `active`, even though a closeout implies a completed
      // flock: this test proves the *rendering* path given a closeout, not
      // that a completed flock's data reaches this screen. Reaching it with a
      // genuinely completed flock is the out-of-scope work Ruling 5 describes
      // (ReportController only ever reports on the active flock).
      status: FlockStatus.active,
    );
    final state = ReportState(
      flock: flock,
      financeSummary: const FinanceSummary(
        totalExpenses: MoneyRial(1000000),
        totalIncome: MoneyRial(0),
      ),
    );

    // costPerKg = 1,000,000 / 500 == 2,000 rial/kg == ۲۰۰ تومان.
    // costPerBird = 1,000,000 / 250 == 4,000 rial/bird == ۴۰۰ تومان.
    await tester.pumpWidget(
      MaterialApp(
        home: ReportsScreen(farms: Stream.value([fakeFarm('farm-1')]), cyclesFor: (_) async => const [], 
        farmId: const FarmId('farm-1'),
        farmName: 'مرغداری آزمون',
          controller: _controller(
            state,
            closeout: FlockCloseout(
              flockId: flock.id,
              closedAt: DateTime.now(),
              soldBirds: 250,
              soldKg: 500,
            ),
          ),
          currencyUnit: CurrencyUnit.toman,
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    // One more pump lets the nested FutureBuilder<FlockCloseout?> resolve.
    await tester.pump();

    expect(
      find.textContaining('${AppStrings.reportsCostPerKgLabelPrefix}۲۰۰ تومان'),
      findsOneWidget,
    );
    expect(
      find.textContaining(
        '${AppStrings.reportsCostPerBirdLabelPrefix}۴۰۰ تومان',
      ),
      findsOneWidget,
    );
    expect(
      find.textContaining(
        '${AppStrings.reportsCostPerKgLabelPrefix}${AppStrings.insufficientData}',
      ),
      findsNothing,
    );
    expect(
      find.textContaining(
        '${AppStrings.reportsCostPerBirdLabelPrefix}${AppStrings.insufficientData}',
      ),
      findsNothing,
    );
  });

  testWidgets(
    'cost-per-unit divides cycle-wide expenses, not period-scoped ones',
    (tester) async {
      final flock = Flock(
        farmId: const FarmId('farm-1'),
        id: const FlockId('flock-1'),
        name: 'گله نمونه',
        initialBirds: 100,
        arrivalDate: DateTime.now(),
        status: FlockStatus.active,
      );
      // The period-scoped summary the finance section renders: only part of the
      // cycle's spend falls inside the report period.
      final state = ReportState(
        flock: flock,
        financeSummary: const FinanceSummary(
          totalExpenses: MoneyRial(1000000),
          totalIncome: MoneyRial(0),
        ),
      );

      // The closeout's soldKg/soldBirds are whole-cycle totals, so the numerator
      // must be the whole cycle's expenses (3,000,000) — not the period's
      // (1,000,000). Correct: 3,000,000 / 500 == 6,000 rial/kg == ۶۰۰ تومان and
      // 3,000,000 / 250 == 12,000 rial/bird == ۱,۲۰۰ تومان. The period-scoped
      // bug would render ۲۰۰ تومان / ۴۰۰ تومان instead.
      _widenViewportForFinanceSection(tester);
      await tester.pumpWidget(
        MaterialApp(
          home: ReportsScreen(farms: Stream.value([fakeFarm('farm-1')]), cyclesFor: (_) async => const [], 
        farmId: const FarmId('farm-1'),
        farmName: 'مرغداری آزمون',
            controller: _controller(
              state,
              cycleSummary: const FinanceSummary(
                totalExpenses: MoneyRial(3000000),
                totalIncome: MoneyRial(0),
              ),
              closeout: FlockCloseout(
                flockId: flock.id,
                closedAt: DateTime.now(),
                soldBirds: 250,
                soldKg: 500,
              ),
            ),
            currencyUnit: CurrencyUnit.toman,
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
      await tester.pump();

      expect(
        find.textContaining(
          '${AppStrings.reportsCostPerKgLabelPrefix}۶۰۰ تومان',
        ),
        findsOneWidget,
      );
      expect(
        find.textContaining(
          '${AppStrings.reportsCostPerBirdLabelPrefix}۱,۲۰۰ تومان',
        ),
        findsOneWidget,
      );
      // The period-scoped numerator must not be what reaches the screen.
      expect(
        find.textContaining(
          '${AppStrings.reportsCostPerKgLabelPrefix}۲۰۰ تومان',
        ),
        findsNothing,
      );
      expect(
        find.textContaining(
          '${AppStrings.reportsCostPerBirdLabelPrefix}۴۰۰ تومان',
        ),
        findsNothing,
      );
      // The finance section itself stays period-scoped and untouched.
      expect(find.textContaining('هزینه: ۱۰۰,۰۰۰ تومان'), findsOneWidget);
    },
  );

  testWidgets(
    'shows the "no chart data" message when there are no finance entries',
    (tester) async {
      final flock = Flock(
        farmId: const FarmId('farm-1'),
        id: const FlockId('flock-1'),
        name: 'گله نمونه',
        initialBirds: 100,
        arrivalDate: DateTime.now(),
        status: FlockStatus.active,
      );
      final state = ReportState(
        flock: flock,
        financeSummary: const FinanceSummary(
          totalExpenses: MoneyRial(0),
          totalIncome: MoneyRial(0),
        ),
      );

      _widenViewportForFinanceSection(tester);
      await tester.pumpWidget(
        MaterialApp(
          home: ReportsScreen(farms: Stream.value([fakeFarm('farm-1')]), cyclesFor: (_) async => const [], 
        farmId: const FarmId('farm-1'),
        farmName: 'مرغداری آزمون',
            controller: _controller(state),
            currencyUnit: CurrencyUnit.toman,
          ),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(find.byType(BarChart), findsNothing);
      expect(find.byType(LineChart), findsNothing);
      expect(
        find.text(AppStrings.reportsChartsNoDataMessage),
        findsNWidgets(2),
      );
      expect(
        find.text(AppStrings.reportsMortalityChartNoDataMessage),
        findsOneWidget,
      );
    },
  );

  testWidgets('renders the income/expense trend chart and category breakdown '
      'once finance entries exist', (tester) async {
    final flock = Flock(
      farmId: const FarmId('farm-1'),
      id: const FlockId('flock-1'),
      name: 'گله نمونه',
      initialBirds: 100,
      arrivalDate: DateTime.now(),
      status: FlockStatus.active,
    );
    final state = ReportState(
      flock: flock,
      totalMortality: 2,
      financeSummary: const FinanceSummary(
        totalExpenses: MoneyRial(300),
        totalIncome: MoneyRial(1000),
      ),
    );

    // The screen samples DateTime.now() itself (see _subscribe()), so these
    // fixtures must fall within *today's* period range, not a fixed date.
    final today = DateTime.now();
    _widenViewportForFinanceSection(tester);
    await tester.pumpWidget(
      MaterialApp(
        home: ReportsScreen(farms: Stream.value([fakeFarm('farm-1')]), cyclesFor: (_) async => const [], 
        farmId: const FarmId('farm-1'),
        farmName: 'مرغداری آزمون',
          controller: _controller(
            state,
            financeEntries: [
              FinancialEntry(
                id: 'e1',
                flockId: flock.id,
                category: 'فروش',
                amount: const MoneyRial(1000),
                direction: FinanceDirection.income,
                entryDate: today,
                paymentMethod: PaymentMethod.cash,
              ),
              FinancialEntry(
                id: 'e2',
                flockId: flock.id,
                category: 'دان',
                amount: const MoneyRial(300),
                direction: FinanceDirection.expense,
                entryDate: today,
                paymentMethod: PaymentMethod.cash,
              ),
            ],
          ),
          currencyUnit: CurrencyUnit.toman,
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.byType(BarChart), findsOneWidget);
    expect(find.byType(LineChart), findsOneWidget);
    expect(find.text(AppStrings.reportsChartsNoDataMessage), findsNothing);
    expect(find.text('دان'), findsOneWidget);
    expect(
      find.descendant(
        of: find.ancestor(
          of: find.text(AppStrings.reportsTrendChartTitle),
          matching: find.byType(ChartBlock),
        ),
        matching: find.text(AppStrings.reportsIncomeLegendLabel),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.ancestor(
          of: find.text(AppStrings.reportsTrendChartTitle),
          matching: find.byType(ChartBlock),
        ),
        matching: find.text(AppStrings.reportsExpenseLegendLabel),
      ),
      findsOneWidget,
    );
  });

  testWidgets('trend and category charts each carry a ChartBlock caption '
      'when finance entries exist', (tester) async {
    final flock = _activeFlock();
    final state = ReportState(
      flock: flock,
      financeSummary: const FinanceSummary(
        totalExpenses: MoneyRial(300),
        totalIncome: MoneyRial(1000),
      ),
    );

    _widenViewportForFinanceSection(tester);
    await _pumpReports(
      tester,
      _controller(
        state,
        financeEntries: [
          _financeEntry(
            id: 'e1',
            category: 'فروش',
            amount: 1000,
            direction: FinanceDirection.income,
          ),
          _financeEntry(id: 'e2', category: 'دان', amount: 300),
        ],
      ),
    );

    _expectCaptionedChart(
      AppStrings.reportsTrendChartTitle,
      AppStrings.reportsTrendChartDescription,
    );
    _expectCaptionedChart(
      AppStrings.reportsCategoryChartTitle,
      AppStrings.reportsCategoryChartDescription,
    );
  });

  testWidgets('trend and category captions still render when a chart has no '
      'data', (tester) async {
    final flock = _activeFlock();
    final state = ReportState(
      flock: flock,
      financeSummary: const FinanceSummary(
        totalExpenses: MoneyRial(0),
        totalIncome: MoneyRial(0),
      ),
    );

    _widenViewportForFinanceSection(tester);
    await _pumpReports(tester, _controller(state));

    _expectCaptionedChart(
      AppStrings.reportsTrendChartTitle,
      AppStrings.reportsTrendChartDescription,
    );
    _expectCaptionedChart(
      AppStrings.reportsCategoryChartTitle,
      AppStrings.reportsCategoryChartDescription,
    );
  });

  testWidgets('renders the mortality trend line chart with the period\'s '
      'mortality when daily logs exist', (tester) async {
    final flock = _activeFlock();
    final state = ReportState(
      flock: flock,
      dailyRecordCount: 1,
      totalMortality: 5,
      financeSummary: const FinanceSummary(
        totalExpenses: MoneyRial(0),
        totalIncome: MoneyRial(0),
      ),
    );

    _widenViewportForFinanceSection(tester);
    // The fake daily-log repository (see _controller) serves one log dated
    // today with mortalityCount == state.totalMortality, which falls inside the
    // default monthly range.
    await _pumpReports(tester, _controller(state));

    expect(find.byType(LineChart), findsOneWidget);
    final spots = tester
        .widget<LineChart>(find.byType(LineChart))
        .data
        .lineBarsData
        .single
        .spots;
    // Per-bucket values, summing back to the period's total mortality.
    expect(spots.fold<double>(0, (sum, spot) => sum + spot.y), 5);
    _expectCaptionedChart(
      AppStrings.reportsMortalityTrendChartTitle,
      AppStrings.reportsMortalityTrendChartDescription,
    );
  });

  testWidgets('mortality trend shows the no-data message and keeps its caption '
      'when no mortality was recorded', (tester) async {
    final flock = _activeFlock();
    final state = ReportState(
      flock: flock,
      totalMortality: 0,
      financeSummary: const FinanceSummary(
        totalExpenses: MoneyRial(0),
        totalIncome: MoneyRial(0),
      ),
    );

    _widenViewportForFinanceSection(tester);
    await _pumpReports(tester, _controller(state));

    expect(find.byType(LineChart), findsNothing);
    _expectCaptionedChart(
      AppStrings.reportsMortalityTrendChartTitle,
      AppStrings.reportsMortalityTrendChartDescription,
    );
    // The mortality block's own no-data message sits inside its ChartBlock,
    // and it is the mortality-specific one, not the finance wording.
    final mortalityBlock = find.ancestor(
      of: find.text(AppStrings.reportsMortalityTrendChartTitle),
      matching: find.byType(ChartBlock),
    );
    expect(
      find.descendant(
        of: mortalityBlock,
        matching: find.text(AppStrings.reportsMortalityChartNoDataMessage),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: mortalityBlock,
        matching: find.text(AppStrings.reportsChartsNoDataMessage),
      ),
      findsNothing,
    );
  });

  testWidgets('mortality trend chart sits in the flock performance section, '
      'above the performance section', (tester) async {
    final flock = _activeFlock();
    final state = ReportState(
      flock: flock,
      dailyRecordCount: 1,
      totalMortality: 3,
      financeSummary: const FinanceSummary(
        totalExpenses: MoneyRial(0),
        totalIncome: MoneyRial(0),
      ),
    );

    _widenViewportForFinanceSection(tester);
    await _pumpReports(tester, _controller(state));

    final mortalityTitleY = tester
        .getTopLeft(find.text(AppStrings.reportsMortalityTrendChartTitle))
        .dy;
    final mortalityLabelY = tester
        .getTopLeft(
          find.textContaining(AppStrings.reportsMortalityInPeriodLabelPrefix),
        )
        .dy;
    final performanceTitleY = tester
        .getTopLeft(find.text(AppStrings.reportsPerformanceSectionTitle))
        .dy;
    expect(mortalityTitleY, greaterThan(mortalityLabelY));
    expect(mortalityTitleY, lessThan(performanceTitleY));
  });

  testWidgets('mortality Y axis ends exactly on a labelled tick', (
    tester,
  ) async {
    final state = ReportState(
      flock: _activeFlock(),
      dailyRecordCount: 1,
      totalMortality: 9,
      financeSummary: const FinanceSummary(
        totalExpenses: MoneyRial(0),
        totalIncome: MoneyRial(0),
      ),
    );

    _widenViewportForFinanceSection(tester);
    // The fake daily-log repository serves one log dated today with
    // mortalityCount == 9, so the busiest bucket holds 9.
    await _pumpReports(tester, _controller(state));

    final data = tester.widget<LineChart>(find.byType(LineChart)).data;
    final interval = data.titlesData.leftTitles.sideTitles.interval!;
    // mortalityYAxis(9): interval 3, ticks 0,3,6,9,12 -> axis tops out at 12,
    // not at an unlabelled 11 that would crowd the 9 tick.
    expect(interval, 3);
    expect(data.maxY, 12);
    expect(data.maxY % interval, 0);
  });

  testWidgets('a single-bucket (daily) mortality chart centres its point', (
    tester,
  ) async {
    final state = ReportState(
      flock: _activeFlock(),
      dailyRecordCount: 1,
      totalMortality: 3,
      financeSummary: const FinanceSummary(
        totalExpenses: MoneyRial(0),
        totalIncome: MoneyRial(0),
      ),
    );

    _widenViewportForFinanceSection(tester);
    await _pumpReports(tester, _controller(state));
    await tester.ensureVisible(find.text(AppStrings.reportsPeriodDaily));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.reportsPeriodDaily));
    await tester.pumpAndSettle();

    final data = tester.widget<LineChart>(find.byType(LineChart)).data;
    expect(data.lineBarsData.single.spots.single.x, 0);
    // Padded equally on both sides so the lone point sits mid-chart.
    expect(data.minX, -1);
    expect(data.maxX, 1);
  });

  testWidgets('the yearly bar chart thins its X labels instead of crowding '
      'twelve month names', (tester) async {
    final state = ReportState(
      flock: _activeFlock(),
      totalMortality: 1,
      financeSummary: const FinanceSummary(
        totalExpenses: MoneyRial(300),
        totalIncome: MoneyRial(0),
      ),
    );

    _widenViewportForFinanceSection(tester);
    await _pumpReports(
      tester,
      _controller(
        state,
        financeEntries: [_financeEntry(id: 'e1', category: 'دان', amount: 300)],
      ),
    );
    await tester.ensureVisible(find.text(AppStrings.reportsPeriodYearly));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.reportsPeriodYearly));
    await tester.pumpAndSettle();

    final labels = find.descendant(
      of: find.byType(BarChart),
      matching: find.byType(Text),
    );
    expect(labels, findsWidgets);
    // Month buckets follow Gregorian boundaries (see report_chart_data.dart),
    // so a Jalali year spans 12 or 13 of them depending on today's date. Either
    // way the screen cap of 6 labels means a stride of 2 or 3, and exactly
    // ceil(buckets / stride) labels print.
    final bucketCount = tester
        .widget<BarChart>(find.byType(BarChart))
        .data
        .barGroups
        .length;
    expect(bucketCount, inInclusiveRange(12, 13));
    final stride = chartLabelStride(bucketCount, 6);
    expect(
      tester.widgetList(labels).length,
      (bucketCount + stride - 1) ~/ stride,
    );
  });

  testWidgets('the mortality line chart pins one X tick per bucket so label '
      'thinning follows the shared stride', (tester) async {
    final state = ReportState(
      flock: _activeFlock(),
      dailyRecordCount: 1,
      totalMortality: 4,
      financeSummary: const FinanceSummary(
        totalExpenses: MoneyRial(0),
        totalIncome: MoneyRial(0),
      ),
    );

    _widenViewportForFinanceSection(tester);
    await _pumpReports(tester, _controller(state));

    final data = tester.widget<LineChart>(find.byType(LineChart)).data;
    expect(data.titlesData.bottomTitles.sideTitles.interval, 1);
  });

  testWidgets('a long custom range prints exactly the strided X labels on '
      'the mortality line chart', (tester) async {
    final state = ReportState(
      flock: _activeFlock(),
      dailyRecordCount: 1,
      totalMortality: 4,
      financeSummary: const FinanceSummary(
        totalExpenses: MoneyRial(0),
        totalIncome: MoneyRial(0),
      ),
    );

    // Phone width, so fl_chart's own auto interval (about 5 here) would
    // disagree with the stride of 4 if the chart stopped pinning
    // `interval: 1`. The tall height is kept so the finance section mounts.
    _widenViewportForFinanceSection(tester);
    tester.view.physicalSize = const Size(360, 2400);
    await _pumpReports(tester, _controller(state));
    await tester.ensureVisible(find.text(AppStrings.reportsPeriodCustom));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.reportsPeriodCustom));
    await tester.pumpAndSettle();

    final today = DateTime.now();
    await _pickDateByTyping(
      tester,
      DateTime(today.year, today.month - 19, 1),
      buttonLabel: AppStrings.reportsCustomRangeDefaultLabel,
    );
    await _pickDateByTyping(
      tester,
      DateTime(today.year, today.month, today.day),
    );
    await tester.pumpAndSettle();

    final data = tester.widget<LineChart>(find.byType(LineChart)).data;
    final bucketCount = data.maxX.toInt() + 1;
    // About twenty Jalali month buckets: well past the screen cap of 6.
    expect(bucketCount, inInclusiveRange(19, 21));
    final starts = [
      for (var i = 0; i < bucketCount; i++) DateTime(2026, 1 + i, 1),
    ];
    final expectedLabels = [
      for (var i = 0; i < bucketCount; i++)
        if (chartBucketAxisLabel(ChartBucketUnit.month, starts, i).isNotEmpty)
          i,
    ];
    expect(expectedLabels, [
      for (var i = 0; i < bucketCount; i += chartLabelStride(bucketCount, 6)) i,
    ]);

    // Every Text under the chart is either a Y tick or a printed X label.
    final yTicks = mortalityYAxis(4).ticks.length;
    final texts = tester
        .widgetList(
          find.descendant(
            of: find.byType(LineChart),
            matching: find.byType(Text),
          ),
        )
        .length;
    expect(texts - yTicks, expectedLabels.length);
  });

  testWidgets('a single-bucket mortality chart still prints exactly one X '
      'label', (tester) async {
    final state = ReportState(
      flock: _activeFlock(),
      dailyRecordCount: 1,
      totalMortality: 4,
      financeSummary: const FinanceSummary(
        totalExpenses: MoneyRial(0),
        totalIncome: MoneyRial(0),
      ),
    );

    _widenViewportForFinanceSection(tester);
    await _pumpReports(tester, _controller(state));
    await tester.ensureVisible(find.text(AppStrings.reportsPeriodDaily));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.reportsPeriodDaily));
    await tester.pumpAndSettle();

    final yTicks = mortalityYAxis(4).ticks.length;
    final texts = tester
        .widgetList(
          find.descendant(
            of: find.byType(LineChart),
            matching: find.byType(Text),
          ),
        )
        .length;
    expect(texts - yTicks, 1);
  });

  testWidgets('each chart carries a Semantics label, and an empty chart '
      'does not hide its no-data message', (tester) async {
    final handle = tester.ensureSemantics();
    final state = ReportState(
      flock: _activeFlock(),
      dailyRecordCount: 1,
      totalMortality: 4,
      financeSummary: const FinanceSummary(
        totalExpenses: MoneyRial(300),
        totalIncome: MoneyRial(0),
      ),
    );

    _widenViewportForFinanceSection(tester);
    await _pumpReports(
      tester,
      _controller(
        state,
        financeEntries: [_financeEntry(id: 'e1', category: 'دان', amount: 300)],
      ),
    );

    expect(
      find.bySemanticsLabel(AppStrings.reportsTrendChartSemanticsLabel),
      findsOneWidget,
    );
    // The mortality chart sits inside the flock-performance section, which
    // merges its children into one node, so its label is matched as a part of
    // that node's text rather than as a node of its own.
    expect(
      find.bySemanticsLabel(
        RegExp(AppStrings.reportsMortalityTrendChartSemanticsLabel),
      ),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(AppStrings.reportsCategoryChartSemanticsLabel),
      findsOneWidget,
    );
    handle.dispose();
  });

  testWidgets('no chart Semantics label and a visible message when a chart '
      'has no data', (tester) async {
    final handle = tester.ensureSemantics();
    final state = ReportState(
      flock: _activeFlock(),
      totalMortality: 0,
      financeSummary: const FinanceSummary(
        totalExpenses: MoneyRial(0),
        totalIncome: MoneyRial(0),
      ),
    );

    _widenViewportForFinanceSection(tester);
    await _pumpReports(tester, _controller(state));

    expect(
      find.bySemanticsLabel(AppStrings.reportsTrendChartSemanticsLabel),
      findsNothing,
    );
    expect(
      find.bySemanticsLabel(
        RegExp(AppStrings.reportsMortalityTrendChartSemanticsLabel),
      ),
      findsNothing,
    );
    expect(
      find.text(AppStrings.reportsMortalityChartNoDataMessage),
      findsOneWidget,
    );
    handle.dispose();
  });

  testWidgets(
    'expense category chart shows a pie above the full category list',
    (tester) async {
      final flock = _activeFlock();
      final state = ReportState(
        flock: flock,
        totalMortality: 1,
        financeSummary: const FinanceSummary(
          totalExpenses: MoneyRial(500),
          totalIncome: MoneyRial(0),
        ),
      );

      _widenViewportForFinanceSection(tester);
      await _pumpReports(
        tester,
        _controller(
          state,
          financeEntries: [
            _financeEntry(id: 'e1', category: 'دان', amount: 300),
            _financeEntry(id: 'e2', category: 'دارو', amount: 200),
          ],
        ),
      );

      expect(find.byType(PieChart), findsOneWidget);
      final sections = tester
          .widget<PieChart>(find.byType(PieChart))
          .data
          .sections;
      expect(sections.map((s) => s.value).toList(), [300, 200]);
      expect(sections.map((s) => s.color).toList(), [
        AppColors.chartSeries1,
        AppColors.chartSeries2,
      ]);

      // The list below keeps the exact per-category rows, one text per name,
      // and nothing is folded when there are <= 6 categories.
      expect(find.text('دان'), findsOneWidget);
      expect(find.text('دارو'), findsOneWidget);
      expect(find.text(AppStrings.reportsOtherCategoryLabel), findsNothing);

      // The pie is above the list: it ends before the first category row.
      final pieBottom = tester.getBottomLeft(find.byType(PieChart)).dy;
      final firstRowTop = tester.getTopLeft(find.text('دان')).dy;
      expect(pieBottom, lessThanOrEqualTo(firstRowTop));
    },
  );

  testWidgets('with more than 6 categories the pie folds the tail into one '
      '"other" slice while the list keeps every category', (tester) async {
    final flock = _activeFlock();
    final state = ReportState(
      flock: flock,
      totalMortality: 1,
      financeSummary: const FinanceSummary(
        totalExpenses: MoneyRial(3600),
        totalIncome: MoneyRial(0),
      ),
    );
    const names = ['دان', 'دارو', 'واکسن', 'برق', 'آب', 'سوخت', 'کارگر', 'حمل'];
    const amounts = [800, 700, 600, 500, 400, 300, 200, 100];

    _widenViewportForFinanceSection(tester);
    await _pumpReports(
      tester,
      _controller(
        state,
        financeEntries: [
          for (var i = 0; i < names.length; i++)
            _financeEntry(id: 'e$i', category: names[i], amount: amounts[i]),
        ],
      ),
    );

    final sections = tester
        .widget<PieChart>(find.byType(PieChart))
        .data
        .sections;
    // 5 individually-coloured slices + 1 folded "other" slice (300+200+100).
    expect(sections.length, 6);
    expect(sections.last.value, 600);
    expect(sections.last.color, AppColors.chartSeries6);

    // The uncapped list still names all 8 categories, once each.
    for (final name in names) {
      expect(find.text(name), findsOneWidget);
    }
    // The shared "other" colour is explained by one legend row.
    expect(find.text(AppStrings.reportsOtherCategoryLabel), findsOneWidget);
  });

  testWidgets('exactly 6 categories fill six individual slices with nothing '
      'folded and no "other" legend row', (tester) async {
    final state = ReportState(
      flock: _activeFlock(),
      totalMortality: 1,
      financeSummary: const FinanceSummary(
        totalExpenses: MoneyRial(2100),
        totalIncome: MoneyRial(0),
      ),
    );
    const names = ['دان', 'دارو', 'واکسن', 'برق', 'آب', 'سوخت'];
    const amounts = [600, 500, 400, 300, 200, 100];

    _widenViewportForFinanceSection(tester);
    await _pumpReports(
      tester,
      _controller(
        state,
        financeEntries: [
          for (var i = 0; i < names.length; i++)
            _financeEntry(id: 'e$i', category: names[i], amount: amounts[i]),
        ],
      ),
    );

    final sections = tester
        .widget<PieChart>(find.byType(PieChart))
        .data
        .sections;
    expect(sections.map((s) => s.value).toList(), [
      600,
      500,
      400,
      300,
      200,
      100,
    ]);
    expect(sections.last.color, AppColors.chartSeries6);
    expect(find.text(AppStrings.reportsOtherCategoryLabel), findsNothing);
    // One dot per list row, each its slice's colour; no extra "other" dot.
    expect(_categoryDotColors(tester), chartSeriesPalette);
  });

  testWidgets('7 categories fold only the 6th and 7th into the last slice', (
    tester,
  ) async {
    final state = ReportState(
      flock: _activeFlock(),
      totalMortality: 1,
      financeSummary: const FinanceSummary(
        totalExpenses: MoneyRial(2300),
        totalIncome: MoneyRial(0),
      ),
    );
    const names = ['دان', 'دارو', 'واکسن', 'برق', 'آب', 'سوخت', 'کارگر'];
    const amounts = [700, 500, 400, 300, 200, 150, 50];

    _widenViewportForFinanceSection(tester);
    await _pumpReports(
      tester,
      _controller(
        state,
        financeEntries: [
          for (var i = 0; i < names.length; i++)
            _financeEntry(id: 'e$i', category: names[i], amount: amounts[i]),
        ],
      ),
    );

    final sections = tester
        .widget<PieChart>(find.byType(PieChart))
        .data
        .sections;
    expect(sections.length, 6);
    expect(sections.last.value, 200);
    expect(sections.last.color, AppColors.chartSeries6);
    expect(find.text(AppStrings.reportsOtherCategoryLabel), findsOneWidget);
  });

  testWidgets('list dots follow the slice colours, sharing the last colour '
      'past the palette, plus one "other" dot', (tester) async {
    final state = ReportState(
      flock: _activeFlock(),
      totalMortality: 1,
      financeSummary: const FinanceSummary(
        totalExpenses: MoneyRial(3600),
        totalIncome: MoneyRial(0),
      ),
    );
    const names = ['دان', 'دارو', 'واکسن', 'برق', 'آب', 'سوخت', 'کارگر', 'حمل'];
    const amounts = [800, 700, 600, 500, 400, 300, 200, 100];

    _widenViewportForFinanceSection(tester);
    await _pumpReports(
      tester,
      _controller(
        state,
        financeEntries: [
          for (var i = 0; i < names.length; i++)
            _financeEntry(id: 'e$i', category: names[i], amount: amounts[i]),
        ],
      ),
    );

    expect(_categoryDotColors(tester), [
      AppColors.chartSeries1,
      AppColors.chartSeries2,
      AppColors.chartSeries3,
      AppColors.chartSeries4,
      AppColors.chartSeries5,
      AppColors.chartSeries6, // 6th category
      AppColors.chartSeries6, // 7th (folded)
      AppColors.chartSeries6, // 8th (folded)
      AppColors.chartSeries6, // the "other" legend row
    ]);
  });

  testWidgets('a farmer category named «سایر» stays distinct from the folded '
      '"other" legend row', (tester) async {
    final state = ReportState(
      flock: _activeFlock(),
      totalMortality: 1,
      financeSummary: const FinanceSummary(
        totalExpenses: MoneyRial(3600),
        totalIncome: MoneyRial(0),
      ),
    );
    const names = [
      'سایر',
      'دارو',
      'واکسن',
      'برق',
      'آب',
      'سوخت',
      'کارگر',
      'حمل',
    ];
    const amounts = [800, 700, 600, 500, 400, 300, 200, 100];

    _widenViewportForFinanceSection(tester);
    await _pumpReports(
      tester,
      _controller(
        state,
        financeEntries: [
          for (var i = 0; i < names.length; i++)
            _financeEntry(id: 'e$i', category: names[i], amount: amounts[i]),
        ],
      ),
    );

    // One row for the farmer's own category, one for the synthetic fold.
    expect(find.text('سایر'), findsOneWidget);
    expect(find.text(AppStrings.reportsOtherCategoryLabel), findsOneWidget);
  });

  testWidgets("tapping a category row opens a sheet with only that category's "
      'expense entries', (tester) async {
    final handle = tester.ensureSemantics();
    try {
      final state = ReportState(
        flock: _activeFlock(),
        totalMortality: 1,
        financeSummary: const FinanceSummary(
          totalExpenses: MoneyRial(500),
          totalIncome: MoneyRial(999),
        ),
      );
      _widenViewportForFinanceSection(tester);
      await _pumpReports(
        tester,
        _controller(
          state,
          financeEntries: [
            _financeEntry(id: 'e1', category: 'دان', amount: 300),
            _financeEntry(id: 'e2', category: 'دارو', amount: 200),
            _financeEntry(
              id: 'e3',
              category: 'دان',
              amount: 999,
              direction: FinanceDirection.income,
            ),
          ],
        ),
      );

      await tester.ensureVisible(find.text('دان'));
      await tester.tap(find.text('دان'));
      await tester.pumpAndSettle();

      final sheet = find.byType(CategoryEntriesSheet);
      expect(sheet, findsOneWidget);
      expect(
        find.descendant(of: sheet, matching: find.byType(LedgerRow)),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(
          '${AppStrings.reportsCategorySheetTotalPrefix}'
          '${formatMoney(const MoneyRial(300), CurrencyUnit.toman)}',
        ),
        findsOneWidget,
      );
    } finally {
      handle.dispose();
    }
  });

  testWidgets('a category row is a 48 dp button with a hint', (tester) async {
    final handle = tester.ensureSemantics();
    try {
      final state = ReportState(
        flock: _activeFlock(),
        totalMortality: 1,
        financeSummary: const FinanceSummary(
          totalExpenses: MoneyRial(500),
          totalIncome: MoneyRial(0),
        ),
      );
      _widenViewportForFinanceSection(tester);
      await _pumpReports(
        tester,
        _controller(
          state,
          financeEntries: [
            _financeEntry(id: 'e1', category: 'دان', amount: 300),
            _financeEntry(id: 'e2', category: 'دارو', amount: 200),
          ],
        ),
      );

      final row = find.ancestor(
        of: find.text('دان'),
        matching: find.byType(InkWell),
      );
      expect(row, findsOneWidget);
      expect(
        tester.getSize(row).height,
        greaterThanOrEqualTo(AppSpacing.targetMin),
      );
      final semantics = find.ancestor(
        of: find.text('دان'),
        matching: find.byWidgetPredicate(
          (w) =>
              w is Semantics &&
              w.properties.hint == AppStrings.reportsCategoryRowHint,
        ),
      );
      expect(semantics, findsOneWidget);
      expect(
        tester.getSemantics(semantics),
        isSemantics(
          isButton: true,
          hasTapAction: true,
          hint: AppStrings.reportsCategoryRowHint,
        ),
      );
    } finally {
      handle.dispose();
    }
  });

  testWidgets('a farmer category named «سایر» opens its own entries', (
    tester,
  ) async {
    final state = ReportState(
      flock: _activeFlock(),
      totalMortality: 1,
      financeSummary: const FinanceSummary(
        totalExpenses: MoneyRial(3600),
        totalIncome: MoneyRial(0),
      ),
    );
    const names = [
      'سایر',
      'دارو',
      'واکسن',
      'برق',
      'آب',
      'سوخت',
      'کارگر',
      'حمل',
    ];
    const amounts = [800, 700, 600, 500, 400, 300, 200, 100];

    _widenViewportForFinanceSection(tester);
    await _pumpReports(
      tester,
      _controller(
        state,
        financeEntries: [
          for (var i = 0; i < names.length; i++)
            _financeEntry(id: 'e$i', category: names[i], amount: amounts[i]),
        ],
      ),
    );

    await tester.ensureVisible(find.text('سایر'));
    await tester.tap(find.text('سایر'));
    await tester.pumpAndSettle();

    final sheet = find.byType(CategoryEntriesSheet);
    expect(sheet, findsOneWidget);
    expect(tester.widget<CategoryEntriesSheet>(sheet).category, 'سایر');
    expect(
      find.descendant(of: sheet, matching: find.byType(LedgerRow)),
      findsOneWidget,
    );
  });

  testWidgets('expense category chart shows no pie and the no-data message '
      'when there are no expenses', (tester) async {
    final flock = _activeFlock();
    final state = ReportState(
      flock: flock,
      totalMortality: 1,
      financeSummary: const FinanceSummary(
        totalExpenses: MoneyRial(0),
        totalIncome: MoneyRial(1000),
      ),
    );

    _widenViewportForFinanceSection(tester);
    await _pumpReports(
      tester,
      _controller(
        state,
        financeEntries: [
          _financeEntry(
            id: 'e1',
            category: 'فروش',
            amount: 1000,
            direction: FinanceDirection.income,
          ),
        ],
      ),
    );

    expect(find.byType(PieChart), findsNothing);
    expect(
      find.descendant(
        of: find.ancestor(
          of: find.text(AppStrings.reportsCategoryChartTitle),
          matching: find.byType(ChartBlock),
        ),
        matching: find.text(AppStrings.reportsChartsNoDataMessage),
      ),
      findsOneWidget,
    );
    _expectCaptionedChart(
      AppStrings.reportsCategoryChartTitle,
      AppStrings.reportsCategoryChartDescription,
    );
  });

  testWidgets(
    'daily period shows a day-navigation row and that day\'s transactions',
    (tester) async {
      final flock = Flock(
        farmId: const FarmId('farm-1'),
        id: const FlockId('flock-1'),
        name: 'گله نمونه',
        initialBirds: 100,
        arrivalDate: DateTime.now(),
        status: FlockStatus.active,
      );
      final state = ReportState(
        flock: flock,
        financeSummary: const FinanceSummary(
          totalExpenses: MoneyRial(300),
          totalIncome: MoneyRial(0),
        ),
      );
      final today = DateTime.now();

      _widenViewportForFinanceSection(tester);
      await tester.pumpWidget(
        MaterialApp(
          home: ReportsScreen(farms: Stream.value([fakeFarm('farm-1')]), cyclesFor: (_) async => const [], 
        farmId: const FarmId('farm-1'),
        farmName: 'مرغداری آزمون',
            controller: _controller(
              state,
              financeEntries: [
                FinancialEntry(
                  id: 'e1',
                  flockId: flock.id,
                  category: 'دان',
                  amount: const MoneyRial(300),
                  direction: FinanceDirection.expense,
                  entryDate: today,
                  paymentMethod: PaymentMethod.cash,
                ),
              ],
            ),
            currencyUnit: CurrencyUnit.toman,
          ),
        ),
      );
      await tester.pump();
      await tester.pump();

      await tester.ensureVisible(find.text('روزانه'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('روزانه'));
      await tester.pumpAndSettle();

      expect(
        find.text(AppStrings.reportsDayTransactionsSectionTitle),
        findsOneWidget,
      );
      expect(find.text(AppStrings.reportsNoEntriesForDayMessage), findsNothing);
      // Appears twice while today's entry is in range: once in the day's
      // ledger list, once as the category-breakdown chart's bar label.
      expect(find.text('دان'), findsNWidgets(2));

      // Already on today: the "next day" arrow must not allow going into
      // the future, matching every other date picker in the app.
      final nextDayButton = tester.widget<IconButton>(
        find.widgetWithIcon(IconButton, Icons.chevron_right),
      );
      expect(nextDayButton.onPressed, isNull);

      // Stepping back a day moves the report off today, so today's entry
      // (and everything derived from it) drops out of range.
      await tester.tap(find.widgetWithIcon(IconButton, Icons.chevron_left));
      await tester.pumpAndSettle();

      expect(
        find.text(AppStrings.reportsNoEntriesForDayMessage),
        findsOneWidget,
      );
      expect(find.text('دان'), findsNothing);

      final nextDayButtonAfterStepBack = tester.widget<IconButton>(
        find.widgetWithIcon(IconButton, Icons.chevron_right),
      );
      expect(nextDayButtonAfterStepBack.onPressed, isNotNull);
    },
  );

  testWidgets(
    'weekly, monthly, and yearly periods show a Jalali range label and '
    'step by their own unit',
    (tester) async {
      // The navigation row renders before the "no active flock" branch, so
      // an empty ReportState is enough here — no flock/finance fixtures
      // needed, keeping this test focused on the label/stepping mechanics.
      await tester.pumpWidget(
        MaterialApp(
          home: ReportsScreen(farms: Stream.value([fakeFarm('farm-1')]), cyclesFor: (_) async => const [], 
        farmId: const FarmId('farm-1'),
        farmName: 'مرغداری آزمون',
            controller: _controller(const ReportState()),
            currencyUnit: CurrencyUnit.toman,
          ),
        ),
      );
      await tester.pump();
      await tester.pump();

      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);

      // --- Weekly ---
      await tester.ensureVisible(find.text('هفتگی'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('هفتگی'));
      await tester.pumpAndSettle();

      final week = ReportRange.forPeriod(ReportPeriod.weekly, now: today);
      final weekLabel = formatJalaliDayRange(
        week.start,
        week.end.subtract(const Duration(days: 1)),
      );
      expect(find.text(weekLabel), findsOneWidget);
      expect(
        tester
            .widget<IconButton>(
              find.widgetWithIcon(IconButton, Icons.chevron_right),
            )
            .onPressed,
        isNull,
      );

      await tester.tap(find.widgetWithIcon(IconButton, Icons.chevron_left));
      await tester.pumpAndSettle();

      final prevWeek = ReportRange.forPeriod(
        ReportPeriod.weekly,
        now: week.start.subtract(const Duration(days: 1)),
      );
      final prevWeekLabel = formatJalaliDayRange(
        prevWeek.start,
        prevWeek.end.subtract(const Duration(days: 1)),
      );
      expect(find.text(prevWeekLabel), findsOneWidget);
      expect(
        tester
            .widget<IconButton>(
              find.widgetWithIcon(IconButton, Icons.chevron_right),
            )
            .onPressed,
        isNotNull,
      );

      await tester.tap(find.widgetWithIcon(IconButton, Icons.chevron_right));
      await tester.pumpAndSettle();
      expect(find.text(weekLabel), findsOneWidget);

      // --- Monthly ---
      await tester.ensureVisible(find.text('ماهانه'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('ماهانه'));
      await tester.pumpAndSettle();

      final monthLabel = formatJalaliMonthYear(today);
      expect(find.text(monthLabel), findsOneWidget);
      expect(
        tester
            .widget<IconButton>(
              find.widgetWithIcon(IconButton, Icons.chevron_right),
            )
            .onPressed,
        isNull,
      );

      await tester.tap(find.widgetWithIcon(IconButton, Icons.chevron_left));
      await tester.pumpAndSettle();

      final prevMonth = Jalali.fromDateTime(today)
          .withDay(1)
          .addMonths(-1)
          .toDateTime();
      final prevMonthLabel = formatJalaliMonthYear(prevMonth);
      expect(find.text(prevMonthLabel), findsOneWidget);
      expect(
        tester
            .widget<IconButton>(
              find.widgetWithIcon(IconButton, Icons.chevron_right),
            )
            .onPressed,
        isNotNull,
      );

      await tester.tap(find.widgetWithIcon(IconButton, Icons.chevron_right));
      await tester.pumpAndSettle();
      expect(find.text(monthLabel), findsOneWidget);

      // --- Yearly ---
      await tester.ensureVisible(find.text('سالانه'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('سالانه'));
      await tester.pumpAndSettle();

      final yearLabel = formatJalaliYear(today);
      expect(find.text(yearLabel), findsOneWidget);
      expect(
        tester
            .widget<IconButton>(
              find.widgetWithIcon(IconButton, Icons.chevron_right),
            )
            .onPressed,
        isNull,
      );

      await tester.tap(find.widgetWithIcon(IconButton, Icons.chevron_left));
      await tester.pumpAndSettle();

      final prevYear = Jalali(
        Jalali.fromDateTime(today).year - 1,
        1,
        1,
      ).toDateTime();
      final prevYearLabel = formatJalaliYear(prevYear);
      expect(find.text(prevYearLabel), findsOneWidget);
      expect(
        tester
            .widget<IconButton>(
              find.widgetWithIcon(IconButton, Icons.chevron_right),
            )
            .onPressed,
        isNotNull,
      );

      await tester.tap(find.widgetWithIcon(IconButton, Icons.chevron_right));
      await tester.pumpAndSettle();
      expect(find.text(yearLabel), findsOneWidget);
    },
  );

  testWidgets('stepping the monthly period to last month brings last month\'s '
      'finance entry into range and drops this month\'s', (tester) async {
    final flock = Flock(
      farmId: const FarmId('farm-1'),
      id: const FlockId('flock-1'),
      name: 'گله نمونه',
      initialBirds: 100,
      arrivalDate: DateTime.now(),
      status: FlockStatus.active,
    );
    final state = ReportState(
      flock: flock,
      financeSummary: const FinanceSummary(
        totalExpenses: MoneyRial(300),
        totalIncome: MoneyRial(0),
      ),
    );
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final lastMonth = Jalali.fromDateTime(today)
        .withDay(1)
        .addMonths(-1)
        .toDateTime();

    _widenViewportForFinanceSection(tester);
    await tester.pumpWidget(
      MaterialApp(
        home: ReportsScreen(farms: Stream.value([fakeFarm('farm-1')]), cyclesFor: (_) async => const [], 
        farmId: const FarmId('farm-1'),
        farmName: 'مرغداری آزمون',
          controller: _controller(
            state,
            financeEntries: [
              FinancialEntry(
                id: 'e1',
                flockId: flock.id,
                category: 'دان',
                amount: const MoneyRial(300),
                direction: FinanceDirection.expense,
                entryDate: lastMonth,
                paymentMethod: PaymentMethod.cash,
              ),
            ],
          ),
          currencyUnit: CurrencyUnit.toman,
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    // This month (the default period): last month's entry is out of range.
    expect(find.text('دان'), findsNothing);

    await tester.tap(find.widgetWithIcon(IconButton, Icons.chevron_left));
    await tester.pumpAndSettle();

    // Stepped to last month: the entry is now in range (as a category-chart
    // bar label — the finance section has no day-transactions list outside
    // the daily period).
    expect(find.text('دان'), findsOneWidget);
  });

  testWidgets('export-PDF icon is disabled without an active flock', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ReportsScreen(farms: Stream.value([fakeFarm('farm-1')]), cyclesFor: (_) async => const [], 
        farmId: const FarmId('farm-1'),
        farmName: 'مرغداری آزمون',
          controller: _controller(const ReportState()),
          currencyUnit: CurrencyUnit.toman,
        ),
      ),
    );
    await tester.pump();

    final button = tester.widget<IconButton>(
      find.widgetWithIcon(IconButton, Icons.picture_as_pdf),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('export-PDF icon is enabled with an active flock', (
    tester,
  ) async {
    final flock = Flock(
      farmId: const FarmId('farm-1'),
      id: const FlockId('flock-1'),
      name: 'گله نمونه',
      initialBirds: 100,
      arrivalDate: DateTime.now(),
      status: FlockStatus.active,
    );
    // Realistic fixture: a non-null flock is always paired with a non-null
    // range and financeSummary by the real ReportController (see
    // report_controller.dart's `emit()`), which is exactly what the export
    // guard now checks and what buildReportPdf force-unwraps — so this
    // "enabled" state must actually be exportable, not just flock-non-null.
    final state = ReportState(
      flock: flock,
      range: ReportRange(
        start: DateTime.now(),
        end: DateTime.now().add(const Duration(days: 1)),
      ),
      financeSummary: const FinanceSummary(
        totalExpenses: MoneyRial(0),
        totalIncome: MoneyRial(0),
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: ReportsScreen(farms: Stream.value([fakeFarm('farm-1')]), cyclesFor: (_) async => const [], 
        farmId: const FarmId('farm-1'),
        farmName: 'مرغداری آزمون',
          controller: _controller(state),
          currencyUnit: CurrencyUnit.toman,
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    final button = tester.widget<IconButton>(
      find.widgetWithIcon(IconButton, Icons.picture_as_pdf),
    );
    expect(button.onPressed, isNotNull);
  });

  testWidgets(
    'tapping the export-PDF icon builds a real PDF and shares it with a non-null bounds',
    (tester) async {
      final fakePlatform = _FakePrintingPlatform();
      final originalPlatform = PrintingPlatform.instance;
      PrintingPlatform.instance = fakePlatform;
      addTearDown(() => PrintingPlatform.instance = originalPlatform);

      final flock = Flock(
        farmId: const FarmId('farm-1'),
        id: const FlockId('flock-1'),
        name: 'گله نمونه',
        initialBirds: 100,
        arrivalDate: DateTime.now(),
        status: FlockStatus.active,
      );
      final today = DateTime.now();
      final state = ReportState(
        flock: flock,
        dailyRecordCount: 1,
        totalMortality: 2,
        totalFeedKg: 10,
        totalWaterLiters: 20,
        financeSummary: const FinanceSummary(
          totalExpenses: MoneyRial(150),
          totalIncome: MoneyRial(400),
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: ReportsScreen(farms: Stream.value([fakeFarm('farm-1')]), cyclesFor: (_) async => const [], 
        farmId: const FarmId('farm-1'),
        farmName: 'مرغداری آزمون',
            controller: _controller(
              state,
              financeEntries: [
                FinancialEntry(
                  id: 'e1',
                  flockId: flock.id,
                  category: 'فروش',
                  amount: const MoneyRial(400),
                  direction: FinanceDirection.income,
                  entryDate: today,
                  paymentMethod: PaymentMethod.cash,
                ),
                FinancialEntry(
                  id: 'e2',
                  flockId: flock.id,
                  category: 'دان',
                  amount: const MoneyRial(150),
                  direction: FinanceDirection.expense,
                  entryDate: today,
                  paymentMethod: PaymentMethod.cash,
                ),
              ],
            ),
            currencyUnit: CurrencyUnit.toman,
          ),
        ),
      );
      await tester.pump();
      await tester.pump();

      await tester.tap(find.widgetWithIcon(IconButton, Icons.picture_as_pdf));
      await tester.pumpAndSettle();

      expect(fakePlatform.capturedBytes, isNotNull);
      final bytes = fakePlatform.capturedBytes!;
      expect(bytes.length, greaterThan(4));
      expect(String.fromCharCodes(bytes.take(4)), '%PDF');
      expect(fakePlatform.capturedFilename, 'report.pdf');

      // The iPad popover anchor: reports_screen.dart derives this from the
      // export button's own RenderBox, so it must reach Printing.sharePdf as
      // a real (non-null) Rect, not the library's zero-size fallback.
      expect(fakePlatform.capturedBounds, isNotNull);

      expect(find.text(AppStrings.reportsExportPdfError), findsNothing);
    },
  );

  group('karnameh summary line', () {
    final now = DateTime.now();
    final saleToday = ReportSale(
      flockId: const FlockId('flock-1'),
      date: DateTime.utc(now.year, now.month, now.day),
      birds: 10,
      amount: const MoneyRial(1000),
    );

    testWidgets('sits above the trend chart', (tester) async {
      _widenViewportForFinanceSection(tester);
      await _pumpReports(
        tester,
        _controller(
          ReportState(
            flock: _activeFlock(),
            financeSummary: const FinanceSummary(
              totalExpenses: MoneyRial(0),
              totalIncome: MoneyRial(0),
            ),
          ),
          allFarmsSource: FakeAllFarmsReportSource(sales: [saleToday]),
        ),
      );

      final line = find.byType(ReportKarnamehSummaryLine);
      expect(line, findsOneWidget);
      final trend = find.widgetWithText(
        ChartBlock,
        AppStrings.reportsTrendChartTitle,
      );
      expect(trend, findsOneWidget);
      expect(
        tester.getTopLeft(line).dy,
        lessThan(tester.getTopLeft(trend).dy),
      );
    });

    testWidgets('labels the recorded days per flock for all farms only', (
      tester,
    ) async {
      final farms = [
        fakeFarm('farm-1', name: 'مرغداری آزمون'),
        fakeFarm('farm-2', name: 'شمال'),
      ];
      final log = DailyLog(
        flockId: const FlockId('flock-1'),
        date: DateTime.now(),
        mortalityCount: 0,
        feedKg: 1,
        waterLiters: 1,
      );
      _widenViewportForFinanceSection(tester);
      await _pumpReports(
        tester,
        _controller(
          ReportState(
            flock: _activeFlock(),
            financeSummary: const FinanceSummary(
              totalExpenses: MoneyRial(0),
              totalIncome: MoneyRial(0),
            ),
          ),
          farms: farms,
          allFarmsSource: FakeAllFarmsReportSource(logs: [log]),
        ),
        farms: farms,
      );

      expect(
        find.textContaining(AppStrings.reportsRecordedDaysLabelPrefix),
        findsOneWidget,
      );
      expect(
        find.textContaining(AppStrings.reportsRecordedFlockDaysLabelPrefix),
        findsNothing,
      );

      await tester.tap(find.byKey(_farmChipKey));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.reportsAllFarms).last);
      await tester.pump();
      await tester.pump();
      await tester.pumpAndSettle();

      expect(
        find.textContaining(AppStrings.reportsRecordedFlockDaysLabelPrefix),
        findsOneWidget,
      );
      expect(
        find.textContaining(AppStrings.reportsRecordedDaysLabelPrefix),
        findsNothing,
      );
    });
  });

  group('karnameh event markers', () {
    final today = DateTime.now();
    final day = DateTime.utc(today.year, today.month, today.day);
    const flockId = FlockId('flock-1');

    FakeAllFarmsReportSource source() => FakeAllFarmsReportSource(
      sales: [
        ReportSale(
          flockId: flockId,
          date: day,
          birds: 10,
          amount: const MoneyRial(1000),
        ),
      ],
      medicationsDone: [
        ReportMedicationDone(
          flockId: flockId,
          title: 'واکسن',
          scheduledAt: day,
          completedAt: day,
        ),
      ],
      closeouts: [ReportCloseout(flockId: flockId, closedAt: day)],
    );

    ReportState state() => ReportState(
      flock: _activeFlock(),
      financeSummary: const FinanceSummary(
        totalExpenses: MoneyRial(0),
        totalIncome: MoneyRial(100),
      ),
    );

    ReportController withTrend({FakeAllFarmsReportSource? src}) => _controller(
      state(),
      financeEntries: [
        _financeEntry(
          id: 'i1',
          category: 'sale',
          amount: 100,
          direction: FinanceDirection.income,
        ),
      ],
      allFarmsSource: src ?? source(),
    );

    Finder row() => find.byType(ReportEventMarkerRow);

    testWidgets('event row sits under the trend chart with its glyphs', (
      tester,
    ) async {
      _widenViewportForFinanceSection(tester);
      await _pumpReports(tester, withTrend());

      expect(row(), findsOneWidget);
      final chart = find.byType(BarChart);
      expect(chart, findsOneWidget);
      expect(
        tester.getTopLeft(row()).dy,
        greaterThanOrEqualTo(tester.getBottomRight(chart).dy),
      );
      expect(tester.getSize(row()).width, tester.getSize(chart).width);
      for (final kind in [
        ReportEventKind.arrival,
        ReportEventKind.closeout,
        ReportEventKind.sale,
        ReportEventKind.medication,
      ]) {
        expect(
          find.descendant(
            of: row(),
            matching: find.text(reportEventLetter(kind)),
          ),
          findsOneWidget,
        );
      }
      expect(
        find.descendant(
          of: row(),
          matching: find.text(
            reportEventLetter(ReportEventKind.highMortality),
          ),
        ),
        findsNothing,
      );
    });

    testWidgets('event row tap opens the sheet at the tapped bucket', (
      tester,
    ) async {
      _widenViewportForFinanceSection(tester);
      await _pumpReports(tester, withTrend());

      final n = tester.widget<ReportEventMarkerRow>(row()).bucketCount;
      expect(n, greaterThan(2));
      const k = 1;
      final rect = tester.getRect(row());
      await tester.tapAt(
        Offset(rect.left + (k + 0.5) * rect.width / n, rect.top + 10),
      );
      await tester.pumpAndSettle();

      expect(
        find.byWidgetPredicate(
          (w) => w is ReportEventsSheet && w.initialBucket == k,
        ),
        findsOneWidget,
      );
      expect(find.byType(ReportEventsSheet), findsOneWidget);
    });

    testWidgets('event row shows with its labels when the chart is empty', (
      tester,
    ) async {
      _widenViewportForFinanceSection(tester);
      await _pumpReports(
        tester,
        _controller(
          ReportState(
            flock: _activeFlock(),
            financeSummary: const FinanceSummary(
              totalExpenses: MoneyRial(0),
              totalIncome: MoneyRial(0),
            ),
          ),
          allFarmsSource: FakeAllFarmsReportSource(),
        ),
      );

      expect(find.byType(BarChart), findsNothing);
      expect(
        find.text(AppStrings.reportsChartsNoDataMessage),
        findsWidgets,
      );
      expect(row(), findsOneWidget);
      final labels = find.byKey(const Key('report-event-row-labels'));
      expect(labels, findsOneWidget);
      expect(
        tester.getTopLeft(labels).dy,
        greaterThanOrEqualTo(tester.getBottomRight(row()).dy),
      );

      final rect = tester.getRect(row());
      await tester.tapAt(Offset(rect.center.dx, rect.top + 10));
      await tester.pumpAndSettle();
      expect(find.byType(ReportEventsSheet), findsOneWidget);
    });

    testWidgets('no event row without events', (tester) async {
      _widenViewportForFinanceSection(tester);
      await _pumpReports(
        tester,
        _controller(
          ReportState(
            flock: Flock(
              farmId: const FarmId('farm-1'),
              id: flockId,
              name: 'گله نمونه',
              initialBirds: 100,
              arrivalDate: DateTime.utc(2000, 1, 1),
              status: FlockStatus.active,
            ),
            financeSummary: const FinanceSummary(
              totalExpenses: MoneyRial(0),
              totalIncome: MoneyRial(100),
            ),
          ),
          financeEntries: [
            _financeEntry(
              id: 'i1',
              category: 'sale',
              amount: 100,
              direction: FinanceDirection.income,
            ),
          ],
        ),
      );

      expect(row(), findsNothing);
    });

    testWidgets('no Text shows a minus sign with events', (tester) async {
      _widenViewportForFinanceSection(tester);
      await _pumpReports(tester, withTrend());
      await tester.tapAt(tester.getCenter(row()));
      await tester.pumpAndSettle();

      final texts = tester
          .widgetList<Text>(find.byType(Text))
          .map((t) => t.data ?? t.textSpan?.toPlainText() ?? '');
      for (final text in texts) {
        expect(text.contains('-'), isFalse, reason: text);
        expect(text.contains('−'), isFalse, reason: text);
      }
    });

    testWidgets('fits 360 wide at scale 1.5 with row and sheet open', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 6000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final controller = withTrend();
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.5)),
            child: child!,
          ),
          home: ReportsScreen(
            farms: Stream.value([fakeFarm('farm-1', name: 'مرغداری آزمون')]),
            cyclesFor: (_) async => const [],
            farmId: const FarmId('farm-1'),
            farmName: 'مرغداری آزمون',
            controller: controller,
            currencyUnit: CurrencyUnit.toman,
          ),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(find.byType(ReportKarnamehSummaryLine), findsOneWidget);
      expect(row(), findsOneWidget);
      await tester.tapAt(tester.getCenter(row()));
      await tester.pumpAndSettle();
      expect(find.byType(ReportEventsSheet), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}

/// Drives Flutter's Gregorian `showDatePicker` headlessly through its text
/// entry mode. Taps [buttonLabel] first when given (the custom-range button
/// opens the first picker; the second opens by itself once the first closes).
Future<void> _pickDateByTyping(
  WidgetTester tester,
  DateTime date, {
  String? buttonLabel,
}) async {
  if (buttonLabel != null) {
    await tester.tap(find.text(buttonLabel));
    await tester.pumpAndSettle();
  }
  await tester.tap(find.byIcon(Icons.edit_outlined));
  await tester.pumpAndSettle();
  String two(int n) => n.toString().padLeft(2, '0');
  final normalised = DateTime(date.year, date.month, date.day);
  await tester.enterText(
    find.byType(TextField),
    '${two(normalised.month)}/${two(normalised.day)}/${normalised.year}',
  );
  await tester.pump();
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

/// Every non-custom period now shows a navigation row above the report
/// cards, which pushes the finance section (deep in a long ListView) past
/// the default 800x600 test viewport's sliver-mount range — widgets there
/// are never mounted, so `find` can't see them, with no exception thrown.
/// Widen the viewport so assertions on finance-section content don't need
/// to scroll the list to find their target (same pattern as
/// test/app/app_startup_test.dart).
void _widenViewportForFinanceSection(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

Flock _activeFlock() => Flock(
  farmId: const FarmId('farm-1'),
  id: const FlockId('flock-1'),
  name: 'گله نمونه',
  initialBirds: 100,
  arrivalDate: DateTime.now(),
  status: FlockStatus.active,
);

FinancialEntry _financeEntry({
  required String id,
  required String category,
  required int amount,
  FinanceDirection direction = FinanceDirection.expense,
  DateTime? entryDate,
}) => FinancialEntry(
  id: id,
  flockId: const FlockId('flock-1'),
  category: category,
  amount: MoneyRial(amount),
  direction: direction,
  entryDate: entryDate ?? DateTime.now(),
  paymentMethod: PaymentMethod.cash,
);

/// Pumps [ReportsScreen] for [controller] and lets its (fake, `Stream.value`
/// backed) streams deliver. Two `pump()`s match the existing tests in this file.
Future<void> _pumpReports(
  WidgetTester tester,
  ReportController controller, {
  List<Farm>? farms,
  List<Flock> cycles = const [],
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: ReportsScreen(farms: Stream.value(farms ?? [fakeFarm('farm-1', name: 'مرغداری آزمون')]), cyclesFor: (_) async => cycles, 
        farmId: const FarmId('farm-1'),
        farmName: 'مرغداری آزمون',
        controller: controller,
        currencyUnit: CurrencyUnit.toman,
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
}

const _farmChipKey = Key('report-farm-chip');
const _cycleChipKey = Key('report-cycle-chip');

/// The colours of the circular legend dots inside the expense-category
/// [ChartBlock], in tree order (list rows first, then the shared "other" row).
List<Color> _categoryDotColors(WidgetTester tester) {
  final block = find.ancestor(
    of: find.text(AppStrings.reportsCategoryChartTitle),
    matching: find.byType(ChartBlock),
  );
  final dots = find.descendant(
    of: block,
    matching: find.byWidgetPredicate(
      (widget) =>
          widget is Container &&
          widget.decoration is BoxDecoration &&
          (widget.decoration as BoxDecoration).shape == BoxShape.circle,
    ),
  );
  return [
    for (final dot in tester.widgetList<Container>(dots))
      (dot.decoration as BoxDecoration).color!,
  ];
}

/// Asserts [title] and [description] are both rendered inside the same
/// [ChartBlock] — i.e. the caption is structurally attached to its chart.
void _expectCaptionedChart(String title, String description) {
  expect(
    find.ancestor(of: find.text(title), matching: find.byType(ChartBlock)),
    findsOneWidget,
  );
  expect(
    find.ancestor(
      of: find.text(description),
      matching: find.byType(ChartBlock),
    ),
    findsOneWidget,
  );
  // Title and description share one ChartBlock: a single ChartBlock contains both.
  expect(
    find.descendant(
      of: find.ancestor(
        of: find.text(title),
        matching: find.byType(ChartBlock),
      ),
      matching: find.text(description),
    ),
    findsOneWidget,
  );
}

/// Captures the arguments `Printing.sharePdf` forwards to the platform, in
/// place of an actual platform channel — the seam `printing`'s own tests use
/// (see printing-5.14.3/test/printing_test.dart), imported the same way via
/// `package:printing/src/interface.dart` since `PrintingPlatform` isn't
/// re-exported from the package's public `printing.dart` library.
final class _FakePrintingPlatform extends PrintingPlatform {
  Uint8List? capturedBytes;
  String? capturedFilename;
  Rect? capturedBounds;

  @override
  Future<PrintingInfo> info() => throw UnimplementedError();

  @override
  Future<bool> layoutPdf(
    Printer? printer,
    LayoutCallback onLayout,
    String name,
    PdfPageFormat format,
    bool dynamicLayout,
    bool usePrinterSettings,
    OutputType outputType,
    bool forceCustomPrintPaper,
  ) => throw UnimplementedError();

  @override
  Future<List<Printer>> listPrinters() => throw UnimplementedError();

  @override
  Future<Printer?> pickPrinter(Rect bounds) => throw UnimplementedError();

  @override
  Future<bool> sharePdf(
    Uint8List bytes,
    String filename,
    Rect bounds,
    String? subject,
    String? body,
    List<String>? emails,
  ) async {
    capturedBytes = bytes;
    capturedFilename = filename;
    capturedBounds = bounds;
    return true;
  }

  @override
  Future<Uint8List> convertHtml(
    String html,
    String? baseUrl,
    PdfPageFormat format,
  ) => throw UnimplementedError();

  @override
  Stream<PdfRaster> raster(Uint8List document, List<int>? pages, double dpi) =>
      throw UnimplementedError();
}

ReportController _controller(
  ReportState state, {
  FlockCloseout? closeout,
  double? liveWeightGainKg,
  FinanceSummary? cycleSummary,
  List<FinancialEntry> financeEntries = const [],
  List<Farm>? farms,
  FakeAllFarmsReportSource? allFarmsSource,
  _FlockRepository? flocks,
}) => ReportController(
      stockRepository: FakeStockRepository(),
  farmRepository: FakeFarmRepository(farms ?? [fakeFarm('farm-1')]),
  allFarmsSource: allFarmsSource ?? FakeAllFarmsReportSource(),
  flockRepository: flocks ?? _FlockRepository(state.flock, closeout: closeout),
  dailyLogRepository: _DailyLogRepository(
    state.flock == null
        ? const []
        : [
            DailyLog(
              flockId: state.flock!.id,
              date: DateTime.now(),
              mortalityCount: state.totalMortality,
              feedKg: state.totalFeedKg,
              waterLiters: state.totalWaterLiters,
              liveWeightGainKg: liveWeightGainKg,
            ),
          ],
  ),
  financeRepository: _FinanceRepository(
    state.financeSummary,
    cycleSummary: cycleSummary,
    entries: financeEntries,
  ),
);

final class _FlockRepository implements FlockRepository {
  @override
  Future<Flock?> byId(FlockId id) async =>
      (await historyFor(const FarmId('farm-1'))).where((flock) => flock.id == id).firstOrNull;
  @override
  Stream<Flock?> watchById(FlockId id) {
    requestedFlocks.add(id);
    return Stream.fromFuture(byId(id));
  }
  _FlockRepository(this.flock, {this.closeout, this.history, this.closeouts = const {}});
  final Flock? flock;
  final FlockCloseout? closeout;
  final List<Flock>? history;
  final Map<FlockId, FlockCloseout> closeouts;
  final requestedFarms = <FarmId>[];
  final requestedFlocks = <FlockId>[];
  @override
  Future<Flock?> activeFor(FarmId farmId) async => flock;
  // A real (if single-valued) stream: ReportController.watchReport now
  // subscribes to this as its outer/primary source.
  @override
  Stream<Flock?> watchActiveFor(FarmId farmId) {
    requestedFarms.add(farmId);
    return Stream.value(flock);
  }
  @override
  Future<Flock> create(FlockDraft draft) async => flock!;
  @override
  Future<void> complete(FlockId flockId, DateTime closedAt) async {}
  @override
  Future<CloseoutPreview> closeoutPreview(FlockId flockId) async =>
      throw UnimplementedError();
  @override
  Future<void> updateArrivalDate(FlockId flockId, DateTime arrivalDate) async {}
  @override
  Future<void> updateInitialBirds(FlockId flockId, int initialBirds) async {}
  @override
  Future<List<Flock>> historyFor(FarmId farmId) async =>
      history ?? (flock == null ? const [] : [flock!]);
  @override
  Future<FlockCloseout?> closeoutFor(FlockId flockId) async =>
      closeouts[flockId] ?? closeout;
}

final class _DailyLogRepository implements DailyLogRepository {
  _DailyLogRepository(this.logs);
  final List<DailyLog> logs;
  @override
  Future<DailyLog?> forDate(FlockId flockId, DateTime date) async => null;
  @override
  Future<void> upsert(DailyLogDraft draft) async {}
  @override
  Stream<List<DailyLog>> watch(
    FlockId flockId, {
    DateTime? start,
    DateTime? end,
  }) => Stream.value(logs);
}

final class _FinanceRepository implements FinanceRepository {
  _FinanceRepository(
    this.summary, {
    this.cycleSummary,
    this.entries = const [],
  });
  final FinanceSummary? summary;
  final List<FinancialEntry> entries;

  /// Answers the *unscoped* read (no start/end) that the reports screen makes
  /// for cost-per-unit, so a test can make the cycle-wide expenses differ
  /// visibly from the period-scoped ones. Falls back to [summary] so every
  /// other test keeps its single-summary behaviour.
  final FinanceSummary? cycleSummary;
  @override
  Future<void> save(FinancialEntryDraft draft) async {}

  @override
  Future<void> saveAll(List<FinancialEntryDraft> drafts) async {}

  @override
  Future<void> update(String id, FinancialEntryDraft draft) async {}
  @override
  Stream<FinanceSummary> watchSummary(
    FlockId flockId, {
    DateTime? start,
    DateTime? end,
  }) => Stream.value(
    (start == null && end == null ? cycleSummary : null) ??
        summary ??
        const FinanceSummary(
          totalExpenses: MoneyRial(0),
          totalIncome: MoneyRial(0),
        ),
  );
  @override
  Stream<List<FinancialEntry>> watchEntries(FlockId flockId) =>
      Stream.value(entries);
  @override
  Future<void> delete(String id) async {}
}
