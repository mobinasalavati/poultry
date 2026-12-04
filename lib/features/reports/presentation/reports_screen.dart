import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:shamsi_date/shamsi_date.dart';

import '../../../app/app_strings.dart';
import '../../../app/design/chart_block.dart';
import '../../../app/design/date_navigation.dart';
import '../../../app/design/money_value.dart';
import 'report_overview.dart';
import '../../../app/design/chart_palette.dart';
import '../../../app/design/jalali_date_picker.dart';
import '../../../app/design/ledger_row.dart';
import '../../../app/design/section.dart';
import '../../../app/design/tokens.dart';
import '../../../core/date/jalali_date_service.dart';
import '../../../core/format/persian_numerals.dart';
import '../../../core/money/money.dart';
import '../../../core/money/money_format.dart';
import '../../finance/domain/finance_models.dart';
import '../../flocks/domain/flock_calculations.dart';
import '../../farms/domain/farm_models.dart';
import '../../flocks/domain/flock_models.dart';
import '../application/report_chart_labels.dart';
import '../application/report_controller.dart';
import '../domain/report_chart_data.dart';
import '../domain/report_chart_layout.dart';
import '../domain/report_event_models.dart';
import '../domain/report_models.dart';
import 'report_category_sheet.dart';
import 'report_financial_sections.dart';
import 'report_event_markers.dart';
import 'report_events_sheet.dart';
import 'report_karnameh_summary.dart';
import '../application/report_pdf_service.dart';

final class ReportsScreen extends StatefulWidget {
  const ReportsScreen({
    required this.controller,
    required this.currencyUnit,
    required this.farmId,
    required this.farmName,
    required this.farms,
    required this.cyclesFor,
    super.key,
  });

  final ReportController controller;
  final CurrencyUnit currencyUnit;
  final FarmId farmId;
  final String farmName;

  /// Every farm, archived ones included (their cycles stay reportable).
  final Stream<List<Farm>> farms;

  /// A farm's cycles: its active flock (if any) and its closed ones.
  final Future<List<Flock>> Function(FarmId farmId) cyclesFor;

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

final class _ReportsScreenState extends State<ReportsScreen> {
  ReportPeriod _period = ReportPeriod.monthly;
  DateTime? _customStart;
  DateTime? _customEnd;
  DateTime _selectedAnchor = _todayDate();
  late Stream<ReportState> _reportStream;
  late FarmId _farmId = widget.farmId;
  late String _farmLabel = widget.farmName;
  bool _allFarms = false;

  /// The closed cycle being reported, or null for the farm's active one.
  Flock? _cycle;

  /// The period to return to once a closed cycle (which forces a custom
  /// range) is left.
  _PeriodSnapshot? _saved;
  final _exportButtonKey = GlobalKey();
  String? _pdfError;

  @override
  void initState() {
    super.initState();
    _subscribe();
  }

  // Samples `DateTime.now()` once, when the selection actually changes, instead
  // of on every frame — a fresh stream per build made StreamBuilder re-subscribe
  // and flash the spinner continuously.
  void _subscribe() {
    _reportStream = widget.controller.watchReport(
      scope: _allFarms
          ? const AllFarmsReportScope()
          : FarmReportScope(_farmId, flockId: _cycle?.id),
      period: _period,
      customStart: _customStart,
      customEnd: _customEnd,
      // Every non-custom period reports on whatever day the farmer has
      // navigated to via the period-navigation row (_periodNavigationRow) —
      // ReportRange.forPeriod resolves that single day to the containing
      // week/month/year as needed. Custom ignores `now` entirely in favor
      // of customStart/customEnd.
      now: _period == ReportPeriod.custom ? DateTime.now() : _selectedAnchor,
    );
  }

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
                onPressed:
                    ((report?.flock == null && report?.isAllFarms != true) ||
                        report?.range == null)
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
        _filterRow(),
        const SizedBox(height: AppSpacing.md),
        if (report.flock != null || report.isAllFarms) ...[
          ReportOverview(
            flockName: report.isAllFarms
                ? AppStrings.reportsAllFarms
                : report.flock!.name,
            summary: report.financeSummary,
            currencyUnit: widget.currencyUnit,
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        _periodSelector(context),
        if (_period != ReportPeriod.custom) _periodNavigationRow(context),
        if (_period == ReportPeriod.custom) _customRangeButton(context),
        if (report.flock == null && !report.isAllFarms)
          const Padding(
            padding: EdgeInsets.all(AppSpacing.xl),
            child: Text(
              AppStrings.reportsNoFlockMessage,
              textAlign: TextAlign.center,
              style: AppTypography.body,
            ),
          )
        else
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: _reportCards(context, report),
          ),
      ],
    );
  }

  Widget _filterRow() => Wrap(
    spacing: AppSpacing.sm,
    runSpacing: AppSpacing.sm,
    children: [
      ActionChip(
        key: const Key('report-farm-chip'),
        avatar: const Icon(Icons.agriculture_outlined, size: 18),
        label: Text(_allFarms ? AppStrings.reportsAllFarms : _farmLabel),
        backgroundColor: AppColors.mint,
        side: BorderSide.none,
        labelStyle: AppTypography.label.copyWith(color: AppColors.ink),
        onPressed: _chooseFarm,
      ),
      ActionChip(
        key: const Key('report-cycle-chip'),
        avatar: const Icon(Icons.event_repeat_outlined, size: 18),
        label: Text(_cycle?.name ?? AppStrings.reportsCycleActive),
        backgroundColor: AppColors.mint,
        side: BorderSide.none,
        labelStyle: AppTypography.label.copyWith(color: AppColors.ink),
        onPressed: _allFarms ? null : _chooseCycle,
      ),
    ],
  );

  /// `null` result of the sheet means dismissed; a [_FarmPick] with a null
  /// farm means «همهٔ مرغداری‌ها».
  Future<void> _chooseFarm() async {
    final farms = await widget.farms.first;
    if (!mounted) return;
    // The shell's current farm first, then every other farm (archived ones
    // included, labelled), then all farms.
    final current = farms.where((farm) => farm.id == widget.farmId);
    final others = farms.where((farm) => farm.id != widget.farmId);
    final pick = await showModalBottomSheet<_FarmPick>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                AppStrings.farmSelectorTitle,
                style: AppTypography.title,
              ),
              const SizedBox(height: AppSpacing.md),
              for (final farm in [...current, ...others])
                ListTile(
                  title: Text(farm.name, style: AppTypography.body),
                  subtitle: farm.isActive
                      ? null
                      : const Text(AppStrings.farmStatusArchived),
                  selected: !_allFarms && farm.id == _farmId,
                  onTap: () => Navigator.pop(sheetContext, _FarmPick(farm)),
                ),
              ListTile(
                title: const Text(
                  AppStrings.reportsAllFarms,
                  style: AppTypography.body,
                ),
                selected: _allFarms,
                onTap: () => Navigator.pop(sheetContext, const _FarmPick(null)),
              ),
            ],
          ),
        ),
      ),
    );
    if (pick == null || !mounted) return;
    setState(() {
      _cycle = null;
      _restorePeriod();
      final farm = pick.farm;
      _allFarms = farm == null;
      if (farm != null) {
        _farmId = farm.id;
        _farmLabel = farm.name;
      }
      _subscribe();
    });
  }

  Future<void> _chooseCycle() async {
    final cycles = await widget.cyclesFor(_farmId);
    if (!mounted) return;
    final active = cycles.where((c) => c.status == FlockStatus.active);
    final closed = cycles.where((c) => c.status != FlockStatus.active).toList()
      ..sort((a, b) => b.arrivalDate.compareTo(a.arrivalDate));
    final pick = await showModalBottomSheet<_CyclePick>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                AppStrings.reportsFilterCycleTitle,
                style: AppTypography.title,
              ),
              const SizedBox(height: AppSpacing.md),
              ListTile(
                title: const Text(
                  AppStrings.reportsCycleActive,
                  style: AppTypography.body,
                ),
                subtitle: active.isEmpty ? null : Text(active.first.name),
                selected: _cycle == null,
                onTap: () =>
                    Navigator.pop(sheetContext, const _CyclePick(null)),
              ),
              for (final flock in closed)
                ListTile(
                  title: Text(flock.name, style: AppTypography.body),
                  subtitle: Text(formatJalali(flock.arrivalDate)),
                  selected: _cycle?.id == flock.id,
                  onTap: () => Navigator.pop(sheetContext, _CyclePick(flock)),
                ),
            ],
          ),
        ),
      ),
    );
    if (pick == null || !mounted) return;
    final flock = pick.flock;
    if (flock == null) {
      setState(() {
        _cycle = null;
        _restorePeriod();
        _subscribe();
      });
      return;
    }
    // A closed cycle's own dates: «now»-relative periods would show an empty
    // month for a cycle closed months ago.
    final closeout = await widget.controller.flockRepository.closeoutFor(
      flock.id,
    );
    if (!mounted) return;
    setState(() {
      _saved ??= _PeriodSnapshot(_period, _customStart, _customEnd);
      _cycle = flock;
      _period = ReportPeriod.custom;
      _customStart = flock.arrivalDate.toUtc();
      _customEnd = (closeout?.closedAt ?? DateTime.now()).toUtc();
      _subscribe();
    });
  }

  void _restorePeriod() {
    final saved = _saved;
    if (saved == null) return;
    _period = saved.period;
    _customStart = saved.start;
    _customEnd = saved.end;
    _saved = null;
  }

  Widget _periodSelector(BuildContext context) {
    const labels = {
      ReportPeriod.daily: AppStrings.reportsPeriodDaily,
      ReportPeriod.weekly: AppStrings.reportsPeriodWeekly,
      ReportPeriod.monthly: AppStrings.reportsPeriodMonthly,
      ReportPeriod.yearly: AppStrings.reportsPeriodYearly,
      ReportPeriod.custom: AppStrings.reportsPeriodCustom,
    };
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final entry in labels.entries)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: AppSpacing.sm),
              child: ChoiceChip(
                label: Text(entry.value),
                selected: _period == entry.key,
                showCheckmark: false,
                selectedColor: AppColors.pine,
                backgroundColor: AppColors.mint,
                labelStyle: AppTypography.label.copyWith(
                  color: _period == entry.key
                      ? AppColors.paperRaised
                      : AppColors.ink,
                ),
                side: BorderSide.none,
                onSelected: (_) => setState(() {
                  _period = entry.key;
                  _subscribe();
                }),
              ),
            ),
        ],
      ),
    );
  }

  Widget _customRangeButton(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: OutlinedButton(
        onPressed: () async {
          final pickerContext = context;
          // TODO(plan-008): Flutter's Material showDatePicker has no Jalali calendar; the
          // farmer still picks on a Gregorian grid. Proper fix is a Jalali picker
          // (package or custom on jalali_date_service). Deferred — see plan 008 maintenance notes.
          final start = await showDatePicker(
            context: pickerContext,
            firstDate: DateTime(2020),
            lastDate: DateTime(2100),
            initialDate: _customStart ?? DateTime.now(),
          );
          if (start == null || !mounted) return;
          if (!mounted) return;
          final end = await showDatePicker(
            context: this.context,
            firstDate: start,
            lastDate: DateTime(2100),
            initialDate: _customEnd ?? start,
          );
          if (end != null) {
            setState(() {
              _customStart = start;
              _customEnd = end;
              _subscribe();
            });
          }
        },
        child: Text(
          _customStart == null
              ? AppStrings.reportsCustomRangeDefaultLabel
              : formatJalaliRange(_customStart!, _customEnd!),
        ),
      ),
    );
  }

  /// `◀`/`▶` step [_selectedAnchor] by one unit of [_period] (a day, a week,
  /// a Jalali month, or a Jalali year); the calendar icon opens a full
  /// Jalali day-picker for a farther jump — whichever day the farmer picks,
  /// [ReportRange.forPeriod] resolves it to the week/month/year containing
  /// it. `▶` is disabled whenever the period currently shown already
  /// contains today — matching every other date picker in the app (finance
  /// entry, flock arrival date), reports never look into the future.
  Widget _periodNavigationRow(BuildContext context) {
    final range = ReportRange.forPeriod(_period, now: _selectedAnchor);
    final isCurrentPeriod = range.contains(DateTime.now());
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: DateNavigation(
        label: _periodLabel(range),
        previousTooltip: AppStrings.reportsPreviousPeriodTooltip,
        nextTooltip: AppStrings.reportsNextPeriodTooltip,
        onPrevious: _goToPreviousPeriod,
        onNext: isCurrentPeriod ? null : _goToNextPeriod,
        trailing: IconButton(
          tooltip: AppStrings.reportsPickPeriodTooltip,
          icon: const Icon(Icons.calendar_month_outlined),
          onPressed: () => _pickAnchorDate(context),
        ),
      ),
    );
  }

  String _periodLabel(ReportRange range) => switch (_period) {
    ReportPeriod.daily => formatJalali(range.start),
    ReportPeriod.weekly => formatJalaliDayRange(
      range.start,
      range.end.subtract(const Duration(days: 1)),
    ),
    ReportPeriod.monthly => formatJalaliMonthYear(range.start),
    ReportPeriod.yearly => formatJalaliYear(range.start),
    ReportPeriod.custom => '',
  };

  void _goToPreviousPeriod() {
    setState(() {
      _selectedAnchor = _stepAnchor(-1);
      _subscribe();
    });
  }

  void _goToNextPeriod() {
    setState(() {
      _selectedAnchor = _stepAnchor(1);
      _subscribe();
    });
  }

  /// Steps [_selectedAnchor] by [direction] (`-1` or `1`) units of
  /// [_period]. Monthly/yearly steps land on the 1st of the resulting
  /// month/year — the exact day within it doesn't matter, only which
  /// period it falls in — which also sidesteps `Jalali.addMonths`/
  /// constructing a year being unsafe for an out-of-range day (e.g.
  /// Esfand 30 in a common year).
  DateTime _stepAnchor(int direction) {
    final jalali = Jalali.fromDateTime(_selectedAnchor);
    return switch (_period) {
      ReportPeriod.daily => _selectedAnchor.add(Duration(days: direction)),
      ReportPeriod.weekly => _selectedAnchor.add(Duration(days: 7 * direction)),
      ReportPeriod.monthly =>
        jalali.withDay(1).addMonths(direction).toDateTime(),
      ReportPeriod.yearly => Jalali(jalali.year + direction, 1, 1).toDateTime(),
      ReportPeriod.custom => _selectedAnchor,
    };
  }

  Future<void> _pickAnchorDate(BuildContext context) async {
    final picked = await showJalaliDatePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: _todayDate(),
      initialDate: _selectedAnchor,
    );
    if (picked != null) {
      setState(() {
        _selectedAnchor = picked;
        _subscribe();
      });
    }
  }

  /// The two inputs cost-per-unit needs, both of which must be *cycle-wide*.
  ///
  /// `report.financeSummary` is deliberately period-scoped (it backs the
  /// درآمد/هزینه/سود lines below), but a closeout's `soldKg`/`soldBirds` are
  /// whole-cycle totals with no period concept — dividing one by the other
  /// would read a fraction of the true cost (roughly half on the default
  /// monthly period). So this reads the flock's expenses again with no
  /// `start`/`end`, purely for the cost-per-unit figures.
  ///
  /// `.first` keeps the unscoped read a bounded, one-shot query rather than
  /// an open subscription that would outlive this widget.
  Future<CycleCostInputs> _cycleCostInputs(FlockId flockId) async {
    final closeout = await widget.controller.flockRepository.closeoutFor(
      flockId,
    );
    final cycleSummary = await widget.controller.financeRepository
        .watchSummary(flockId)
        .first;
    return CycleCostInputs(
      closeout: closeout,
      totalExpensesRial: cycleSummary.totalExpenses.value,
    );
  }

  Future<void> _exportPdf(ReportState report) async {
    setState(() => _pdfError = null);
    try {
      // The all-farms report has no flock, hence no cycle-cost lookup.
      final flock = report.flock;
      final inputs = flock == null ? null : await _cycleCostInputs(flock.id);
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

  List<Widget> _reportCards(BuildContext context, ReportState report) => [
    Section(
      title: AppStrings.reportsRecordsSectionTitle,
      children: [
        Text(
          AppStrings.reportsRecordsSubtitle,
          style: AppTypography.body.copyWith(color: AppColors.inkMuted),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          '${AppStrings.reportsIncomeLabelPrefix}${formatMoney(report.financeSummary!.totalIncome, widget.currencyUnit)}',
          style: AppTypography.body.copyWith(color: AppColors.ink),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          '${AppStrings.reportsExpensesLabelPrefix}${formatMoney(report.financeSummary!.totalExpenses, widget.currencyUnit)}',
          style: AppTypography.body.copyWith(color: AppColors.ink),
        ),
        const SizedBox(height: AppSpacing.sm),
        MoneyValue(
          amount: report.financeSummary!.profit,
          unit: widget.currencyUnit,
          prefix: AppStrings.profitOrLossLabelPrefix(
            report.financeSummary!.profit.value < 0,
          ),
          style: AppTypography.compactMetric,
          color: report.financeSummary!.profit.value >= 0
              ? AppColors.pine
              : AppColors.rust,
        ),
        if (report.period == ReportPeriod.daily) ...[
          const SizedBox(height: AppSpacing.lg),
          Text(
            AppStrings.reportsDayTransactionsSectionTitle,
            style: AppTypography.label,
          ),
          const SizedBox(height: AppSpacing.sm),
          _dayTransactionsList(report),
        ],
      ],
    ),
    if (report.financials != null) ...[
      ReportCashFlowSection(
        financials: report.financials!,
        currencyUnit: widget.currencyUnit,
      ),
      ReportBalancesSection(
        financials: report.financials!,
        currencyUnit: widget.currencyUnit,
        isAllFarms: report.isAllFarms,
      ),
      ReportMoreChartsSection(
        financials: report.financials!,
        period: report.period,
        isAllFarms: report.isAllFarms,
        currencyUnit: widget.currencyUnit,
      ),
    ],
    Section(
      title: AppStrings.reportsTrendSectionTitle,
      children: [
        if (report.karnameh != null) ...[
          ReportKarnamehSummaryLine(
            summary: report.karnameh!.summary,
            isAllFarms: report.isAllFarms,
            isDaily: report.period == ReportPeriod.daily,
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        ChartBlock(
          title: AppStrings.reportsTrendChartTitle,
          description: AppStrings.reportsTrendChartDescription,
          chart: _financeTrendChart(report),
        ),
        const SizedBox(height: AppSpacing.xl),
        ChartBlock(
          title: AppStrings.reportsCategoryChartTitle,
          description: AppStrings.reportsCategoryChartDescription,
          chart: _expenseCategoryChart(report),
        ),
      ],
    ),
    if (report.isAllFarms) ...[
      Section(
        title: AppStrings.reportsAllFarmsMortalitySectionTitle,
        children: [
          Text(
            '${AppStrings.reportsMortalityInPeriodLabelPrefix}${toPersianDigits(groupThousands('${report.totalMortality}'))}',
            style: AppTypography.body.copyWith(color: AppColors.ink),
          ),
          const SizedBox(height: AppSpacing.lg),
          ChartBlock(
            title: AppStrings.reportsMortalityTrendChartTitle,
            description: AppStrings.reportsMortalityTrendChartDescription,
            chart: _mortalityTrendChart(report),
          ),
        ],
      ),
      Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: Text(
          AppStrings.reportsAllFarmsCycleNote,
          style: AppTypography.body.copyWith(color: AppColors.inkMuted),
        ),
      ),
    ] else ...[
      Section(
        title: AppStrings.reportsFlockPerformanceSectionTitle,
        children: [
          Text(
            '${AppStrings.reportsInitialBirdsLabelPrefix}${toPersianDigits(groupThousands('${report.flock!.initialBirds}'))}',
            style: AppTypography.body.copyWith(color: AppColors.ink),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            '${AppStrings.reportsLiveBirdsLabelPrefix}${toPersianDigits(groupThousands('${report.liveBirds ?? report.flock!.initialBirds - report.totalMortality}'))}',
            style: AppTypography.body.copyWith(color: AppColors.ink),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            '${AppStrings.reportsMortalityInPeriodLabelPrefix}${toPersianDigits(groupThousands('${report.totalMortality}'))}',
            style: AppTypography.body.copyWith(color: AppColors.ink),
          ),
          const SizedBox(height: AppSpacing.lg),
          ChartBlock(
            title: AppStrings.reportsMortalityTrendChartTitle,
            description: AppStrings.reportsMortalityTrendChartDescription,
            chart: _mortalityTrendChart(report),
          ),
        ],
      ),
      Section(
        title: AppStrings.reportsPerformanceSectionTitle,
        children: [
          Text(
            '${AppStrings.reportsFcrLabelPrefix}${_formatFcr(report.metrics?.fcr)}',
            style: AppTypography.body.copyWith(color: AppColors.ink),
          ),
          const SizedBox(height: AppSpacing.sm),
          // Cost-per-unit needs two values that aren't on the ReportState —
          // the flock's closeout and its *cycle-wide* expenses — so unlike
          // every other line on this screen it needs an async repository
          // read. The ValueKey gives this subtree a flock-scoped element
          // identity, so a rebuild that moves it (or swaps the reported
          // flock) doesn't carry the previous flock's FutureBuilder State
          // and its snapshot across. It does *not* de-duplicate the read:
          // `future:` is evaluated in this build, so a fresh Future is
          // created on every rebuild regardless of the key.
          FutureBuilder<CycleCostInputs>(
            key: ValueKey(report.flock!.id.value),
            future: _cycleCostInputs(report.flock!.id),
            builder: (context, snapshot) {
              final inputs = snapshot.data;
              final closeout = inputs?.closeout;
              final perKg = inputs == null || closeout == null
                  ? null
                  : costPerKg(
                      totalExpensesRial: inputs.totalExpensesRial,
                      soldKg: closeout.soldKg,
                    );
              final perBird = inputs == null || closeout == null
                  ? null
                  : costPerBird(
                      totalExpensesRial: inputs.totalExpensesRial,
                      soldBirds: closeout.soldBirds,
                    );
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${AppStrings.reportsCostPerKgLabelPrefix}${_formatCost(perKg, widget.currencyUnit)}',
                    style: AppTypography.body.copyWith(color: AppColors.ink),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    '${AppStrings.reportsCostPerBirdLabelPrefix}${_formatCost(perBird, widget.currencyUnit)}',
                    style: AppTypography.body.copyWith(color: AppColors.ink),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    ],
    Section(
      title: AppStrings.reportsDailySectionTitle,
      children: report.dailyRecordCount == 0
          ? [
              Text(
                AppStrings.reportsNoDailyRecordsMessage,
                style: AppTypography.body.copyWith(color: AppColors.ink),
              ),
            ]
          : [
              Text(
                '${report.isAllFarms ? AppStrings.reportsRecordedFlockDaysLabelPrefix : AppStrings.reportsRecordedDaysLabelPrefix}${toPersianDigits(groupThousands('${report.dailyRecordCount}'))}',
                style: AppTypography.body.copyWith(color: AppColors.ink),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                '${AppStrings.reportsFeedConsumedLabelPrefix}${toPersianDigits(groupThousands(report.totalFeedKg.toStringAsFixed(1)))}${AppStrings.reportsFeedConsumedUnitSuffix}',
                style: AppTypography.body.copyWith(color: AppColors.ink),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                '${AppStrings.reportsWaterConsumedLabelPrefix}${toPersianDigits(groupThousands(report.totalWaterLiters.toStringAsFixed(1)))}${AppStrings.reportsWaterConsumedUnitSuffix}',
                style: AppTypography.body.copyWith(color: AppColors.ink),
              ),
            ],
    ),
  ];

  /// A grouped bar chart of income vs. expense per calendar bucket (see
  /// [bucketUnitFor]) across the report's range. `report.range` is non-null
  /// here for the same reason `report.flock!` is used unguarded throughout
  /// this method: both are only ever set together by [ReportController].
  ///
  /// Mirrored by `buildFinanceTrendPdfBlock` in
  /// `application/report_pdf_charts.dart`: same buckets, same empty state, same
  /// thinned X labels. Change the two together.
  Widget _financeTrendChart(ReportState report) {
    final unit = bucketUnitFor(report.period);
    final buckets = buildFinanceTrend(
      entries: report.financeEntries,
      range: report.range!,
      unit: unit,
    );
    final hasData = buckets.any(
      (bucket) => bucket.incomeRial != 0 || bucket.expenseRial != 0,
    );
    final starts = [for (final bucket in buckets) bucket.start];
    final events = report.karnameh?.events ?? const <ReportEvent>[];
    Widget? markerRow;
    if (events.isNotEmpty) {
      markerRow = ReportEventMarkerRow(
        events: events,
        bucketCount: buckets.length,
        onTap: (bucket) => showReportEventsSheet(
          context: context,
          events: events,
          unit: unit,
          bucketStarts: starts,
          initialBucket: bucket,
          isAllFarms: report.isAllFarms,
          currencyUnit: widget.currencyUnit,
        ),
      );
    }
    if (!hasData) {
      if (markerRow == null) return _noChartData();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _noChartData(),
          const SizedBox(height: AppSpacing.sm),
          markerRow,
          _eventRowBucketLabels(unit, starts),
        ],
      );
    }

    final maxValue = buckets.fold<double>(
      0,
      (max, bucket) => [
        max,
        bucket.incomeRial.toDouble(),
        bucket.expenseRial.toDouble(),
      ].reduce((a, b) => a > b ? a : b),
    );
    // `budget` is the width one series (income, or expense) may spread across
    // ALL buckets, so each rod gets budget / bucketCount: twelve buckets keep
    // the design width of 10; a long custom range shrinks the bars instead of
    // overlapping them. Both series use the same width, so a group of the two
    // rods spans twice that. 120 is that per-series budget in logical px
    // (roughly a 290px-wide chart minus its axes), chosen so twelve buckets
    // keep the 10px design width.
    final rodWidth = chartBarRodWidth(
      buckets.length,
      maxWidth: 10,
      budget: 120,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _chartSemantics(
          AppStrings.reportsTrendChartSemanticsLabel,
          SizedBox(
            height: 180,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: maxValue * 1.2,
                barTouchData: const BarTouchData(enabled: false),
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 24,
                      getTitlesWidget: (value, meta) {
                        final label = chartBucketAxisLabel(
                          unit,
                          starts,
                          value.toInt(),
                        );
                        if (label.isEmpty) return const SizedBox.shrink();
                        return Padding(
                          padding: const EdgeInsets.only(top: AppSpacing.xs),
                          child: Text(
                            label,
                            style: AppTypography.label.copyWith(
                              color: AppColors.inkMuted,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                barGroups: [
                  for (var i = 0; i < buckets.length; i++)
                    BarChartGroupData(
                      x: i,
                      barRods: [
                        BarChartRodData(
                          toY: buckets[i].incomeRial.toDouble(),
                          color: AppColors.pine,
                          width: rodWidth,
                          borderRadius: BorderRadius.zero,
                        ),
                        BarChartRodData(
                          toY: buckets[i].expenseRial.toDouble(),
                          color: AppColors.rust,
                          width: rodWidth,
                          borderRadius: BorderRadius.zero,
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
        ?markerRow,
        const SizedBox(height: AppSpacing.sm),
        _chartLegend(),
      ],
    );
  }

  /// Axis labels under the event row when the chart itself is empty: the same
  /// equal slots as the row, so its markers stay readable.
  Widget _eventRowBucketLabels(ChartBucketUnit unit, List<DateTime> starts) {
    return Directionality(
      key: const Key('report-event-row-labels'),
      textDirection: TextDirection.ltr,
      child: Row(
        children: [
          for (var i = 0; i < starts.length; i++)
            Expanded(
              child: Text(
                chartBucketAxisLabel(unit, starts, i),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.clip,
                softWrap: false,
                style: AppTypography.label.copyWith(color: AppColors.inkMuted),
              ),
            ),
        ],
      ),
    );
  }

  /// A line chart of mortality per calendar bucket (see [bucketUnitFor]) across
  /// the report's range — the same buckets, in the same order, as
  /// [_financeTrendChart], so the two read consistently. Plots each bucket's
  /// own total (not a running total). Drawn in [AppColors.rust], the design
  /// system's mortality-alert colour. Returns [_noChartData] when no bucket
  /// recorded any mortality.
  ///
  /// Mirrored by `buildMortalityTrendPdfBlock` in
  /// `application/report_pdf_charts.dart`; both draw their Y ticks from
  /// [mortalityYAxis] and their X labels from [chartBucketAxisLabel]. Change
  /// the two together.
  Widget _mortalityTrendChart(ReportState report) {
    final unit = bucketUnitFor(report.period);
    final buckets = buildMortalityTrend(
      logs: report.dailyLogs,
      range: report.range!,
      unit: unit,
    );
    final maxCount = buckets.fold<int>(
      0,
      (max, bucket) =>
          bucket.mortalityCount > max ? bucket.mortalityCount : max,
    );
    if (maxCount == 0) {
      return _noChartData(AppStrings.reportsMortalityChartNoDataMessage);
    }

    // Whole-number Y axis shared with the PDF. The axis tops out on its last
    // tick, so no extra non-multiple label is squeezed in under the top one.
    final yAxis = mortalityYAxis(maxCount);
    final starts = [for (final bucket in buckets) bucket.start];
    final labelStyle = AppTypography.label.copyWith(color: AppColors.inkMuted);
    // A single bucket (daily period) is padded by one on each side: it would
    // otherwise be a zero-width X axis, and the lone point would hug the left
    // edge. A single value cannot be a line, but it can at least sit mid-chart.
    final singleBucket = buckets.length <= 1;

    return _chartSemantics(
      AppStrings.reportsMortalityTrendChartSemanticsLabel,
      SizedBox(
        height: 180,
        width: double.infinity,
        child: LineChart(
          LineChartData(
            minX: singleBucket ? -1 : 0,
            maxX: singleBucket ? 1 : (buckets.length - 1).toDouble(),
            minY: 0,
            maxY: yAxis.maxY.toDouble(),
            lineTouchData: const LineTouchData(enabled: false),
            gridData: const FlGridData(show: false),
            borderData: FlBorderData(show: false),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              rightTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 32,
                  interval: yAxis.interval.toDouble(),
                  getTitlesWidget: (value, meta) => Text(
                    toPersianDigits('${value.toInt()}'),
                    style: labelStyle,
                  ),
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 24,
                  // LineChart (unlike BarChart) otherwise picks its own tick
                  // spacing, which can disagree with chartBucketAxisLabel's
                  // stride and drop labels. One tick per bucket index; the
                  // stride then decides which of them print.
                  interval: 1,
                  getTitlesWidget: (value, meta) {
                    final index = value.toInt();
                    if (value != index.toDouble()) {
                      return const SizedBox.shrink();
                    }
                    final label = chartBucketAxisLabel(unit, starts, index);
                    if (label.isEmpty) return const SizedBox.shrink();
                    return Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.xs),
                      child: Text(label, style: labelStyle),
                    );
                  },
                ),
              ),
            ),
            lineBarsData: [
              LineChartBarData(
                spots: [
                  for (var i = 0; i < buckets.length; i++)
                    FlSpot(i.toDouble(), buckets[i].mortalityCount.toDouble()),
                ],
                color: AppColors.rust,
                barWidth: 2,
                isCurved: false,
                dotData: const FlDotData(show: true),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chartLegend() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _legendDot(AppColors.pine),
        const SizedBox(width: AppSpacing.xs),
        Text(
          AppStrings.reportsIncomeLegendLabel,
          style: AppTypography.label.copyWith(color: AppColors.inkMuted),
        ),
        const SizedBox(width: AppSpacing.md),
        _legendDot(AppColors.rust),
        const SizedBox(width: AppSpacing.xs),
        Text(
          AppStrings.reportsExpenseLegendLabel,
          style: AppTypography.label.copyWith(color: AppColors.inkMuted),
        ),
      ],
    );
  }

  Widget _legendDot(Color color) => Container(
    width: 10,
    height: 10,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );

  /// A doughnut pie of expense share by category (capped to the palette size,
  /// the tail folded into one "other" slice) above a sorted horizontal bar list
  /// of exact amounts for *every* category. The list stays a plain proportional
  /// bar rather than an [fl_chart] widget, since category names are free-text
  /// farmer input and a rotated/mirrored bar-chart axis would complicate RTL
  /// label layout for no real benefit; each row's colour dot ties it to its pie
  /// slice, so the pie needs no separate legend of repeated names.
  ///
  /// Mirrored by `buildExpenseCategoryPdfBlock` in
  /// `application/report_pdf_charts.dart` (same capping and slice colours);
  /// change the two together.
  Widget _expenseCategoryChart(ReportState report) {
    final categories = buildExpenseByCategory(report.financeEntries);
    if (categories.isEmpty) return _noChartData();

    final slices = capCategoriesForChart(
      categories: categories,
      otherLabel: AppStrings.reportsOtherCategoryLabel,
      maxSlices: chartSeriesPalette.length,
    );
    final totalAmount = categories.fold<int>(
      0,
      (total, category) => total + category.amountRial,
    );
    final maxAmount = categories.first.amountRial;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (totalAmount > 0) ...[
          _chartSemantics(
            AppStrings.reportsCategoryChartSemanticsLabel,
            SizedBox(
              height: 180,
              width: double.infinity,
              child: PieChart(
                PieChartData(
                  sectionsSpace: 2,
                  centerSpaceRadius: 40,
                  borderData: FlBorderData(show: false),
                  pieTouchData: PieTouchData(enabled: false),
                  sections: [
                    for (var i = 0; i < slices.length; i++)
                      PieChartSectionData(
                        value: slices[i].amountRial.toDouble(),
                        color: chartSeriesColor(i),
                        radius: 36,
                        showTitle: false,
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        for (var i = 0; i < categories.length; i++) ...[
          Semantics(
            button: true,
            hint: AppStrings.reportsCategoryRowHint,
            child: InkWell(
              onTap: () => showCategoryEntriesSheet(
                context: context,
                category: categories[i].category,
                entries: report.financeEntries,
                currencyUnit: widget.currencyUnit,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: AppSpacing.targetMin,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      children: [
                        _legendDot(chartSeriesColor(i)),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: Text(
                            categories[i].category,
                            style: AppTypography.label.copyWith(
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    SizedBox(
                      height: 8,
                      child: Stack(
                        children: [
                          Container(
                            width: double.infinity,
                            height: 8,
                            decoration: BoxDecoration(
                              color: AppColors.rule,
                              borderRadius: BorderRadius.circular(
                                AppSpacing.radius,
                              ),
                            ),
                          ),
                          FractionallySizedBox(
                            alignment: AlignmentDirectional.centerStart,
                            widthFactor: maxAmount == 0
                                ? 0
                                : categories[i].amountRial / maxAmount,
                            child: Container(
                              height: 8,
                              decoration: BoxDecoration(
                                color: AppColors.amber,
                                borderRadius: BorderRadius.circular(
                                  AppSpacing.radius,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      formatMoney(
                        MoneyRial(categories[i].amountRial),
                        widget.currencyUnit,
                      ),
                      style: AppTypography.label.copyWith(
                        color: AppColors.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        // Only when the pie folded categories together: explain the shared
        // colour of every list row from the palette's last index onward.
        if (totalAmount > 0 && slices.length < categories.length)
          Row(
            children: [
              _legendDot(chartSeriesColor(chartSeriesPalette.length - 1)),
              const SizedBox(width: AppSpacing.xs),
              Text(
                AppStrings.reportsOtherCategoryLabel,
                style: AppTypography.label.copyWith(color: AppColors.inkMuted),
              ),
            ],
          ),
      ],
    );
  }

  /// Read-only ledger of [report.financeEntries] for the selected day —
  /// editing/deleting an entry stays on the Finance screen, this is just a
  /// same-look preview so a farmer can see what made up the day's totals
  /// above without leaving Reports.
  Widget _dayTransactionsList(ReportState report) {
    if (report.financeEntries.isEmpty) {
      return Text(
        AppStrings.reportsNoEntriesForDayMessage,
        style: AppTypography.body.copyWith(color: AppColors.inkMuted),
      );
    }
    return Column(
      children: [
        for (final entry in report.financeEntries)
          LedgerRow(
            stacked: true,
            date: entry.entryDate,
            cells: [
              entry.category,
              formatMoney(entry.amount, widget.currencyUnit),
            ],
            cellSemanticLabels: [
              null,
              '${entry.direction == FinanceDirection.income ? AppStrings.reportsIncomeLegendLabel : AppStrings.reportsExpenseLegendLabel}: ${formatMoney(entry.amount, widget.currencyUnit)}',
            ],
            cellColors: [
              null,
              entry.direction == FinanceDirection.income
                  ? AppColors.pine
                  : AppColors.rust,
            ],
          ),
      ],
    );
  }

  /// Gives a drawn chart one plain-language Semantics label. `fl_chart`
  /// paints on a canvas and exposes nothing to a screen reader, so the label
  /// names the chart; the exact figures stay available as text (the category
  /// list, the totals above). Only wrap real charts — the no-data message is
  /// ordinary text and must stay readable.
  Widget _chartSemantics(String label, Widget chart) => Semantics(
    label: label,
    image: true,
    child: ExcludeSemantics(child: chart),
  );

  Widget _noChartData([
    String message = AppStrings.reportsChartsNoDataMessage,
  ]) => Text(
    message,
    style: AppTypography.body.copyWith(color: AppColors.inkMuted),
  );
}

/// One decimal place, Persian digits — or [AppStrings.insufficientData] when
/// the flock's weight-gain data is absent (the common, honest case: FCR needs
/// a farmer-entered weight sample that most daily logs won't carry).
String _formatFcr(double? fcr) {
  if (fcr == null) return AppStrings.insufficientData;
  return toPersianDigits(fcr.toStringAsFixed(1));
}

DateTime _todayDate() {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
}

/// A rial-per-unit cost rendered through the same [formatMoney]/
/// [currencyLabel] machinery as every other money figure on this screen — or
/// [AppStrings.insufficientData] when the flock has no closeout yet (still
/// active) or its sold-birds/sold-kg denominator was missing or zero.
String _formatCost(double? costRial, CurrencyUnit unit) {
  if (costRial == null) return AppStrings.insufficientData;
  return formatMoney(MoneyRial(costRial.round()), unit);
}

/// The period selection to return to after a closed cycle forced a custom one.
final class _PeriodSnapshot {
  const _PeriodSnapshot(this.period, this.start, this.end);

  final ReportPeriod period;
  final DateTime? start;
  final DateTime? end;
}

/// A farm chosen in the filter sheet; a null [farm] is «همهٔ مرغداری‌ها».
final class _FarmPick {
  const _FarmPick(this.farm);

  final Farm? farm;
}

/// A cycle chosen in the filter sheet; a null [flock] is the active cycle.
final class _CyclePick {
  const _CyclePick(this.flock);

  final Flock? flock;
}
