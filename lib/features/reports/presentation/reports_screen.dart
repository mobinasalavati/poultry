import 'package:flutter/material.dart';

import '../../../app/app_strings.dart';
import '../../../app/design/section.dart';
import '../../../app/design/tokens.dart';
import '../../../core/date/jalali_date_service.dart';
import '../../../core/format/persian_numerals.dart';
import '../../../core/money/money.dart';
import '../../../core/money/money_format.dart';
import '../../flocks/domain/flock_calculations.dart';
import '../../flocks/domain/flock_models.dart';
import '../application/report_controller.dart';
import '../domain/report_models.dart';

final class ReportsScreen extends StatefulWidget {
  const ReportsScreen({
    required this.controller,
    required this.currencyUnit,
    super.key,
  });

  final ReportController controller;
  final CurrencyUnit currencyUnit;

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

final class _ReportsScreenState extends State<ReportsScreen> {
  ReportPeriod _period = ReportPeriod.monthly;
  DateTime? _customStart;
  DateTime? _customEnd;
  late Stream<ReportState> _reportStream;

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
      period: _period,
      customStart: _customStart,
      customEnd: _customEnd,
      now: DateTime.now(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.reportsTitle)),
      body: StreamBuilder<ReportState>(
        stream: _reportStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text(
                AppStrings.reportsFetchError,
                style: AppTypography.body,
              ),
            );
          }
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final report = snapshot.data!;
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            children: [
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
              else ..._reportCards(context, report),
            ],
          );
        },
      ),
    );
  }

  Widget _periodSelector(BuildContext context) {
    const labels = {
      ReportPeriod.daily: AppStrings.reportsPeriodDaily,
      ReportPeriod.weekly: AppStrings.reportsPeriodWeekly,
      ReportPeriod.monthly: AppStrings.reportsPeriodMonthly,
      ReportPeriod.yearly: AppStrings.reportsPeriodYearly,
      ReportPeriod.custom: AppStrings.reportsPeriodCustom,
    };
    // Five segments — including the two-word "بازه دلخواه" label — overflow a
    // typical phone width as a plain SegmentedButton row (it lays its segments
    // out like an unscrollable Row and throws a RenderFlex overflow). Wrapping
    // in a horizontally scrollable SingleChildScrollView keeps every label at
    // AppTypography's normal sizes (no shrinking the type scale) while still
    // making all five options reachable without a menu, as the plan requires.
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SegmentedButton<ReportPeriod>(
        showSelectedIcon: false,
        multiSelectionEnabled: false,
        style: SegmentedButton.styleFrom(
          minimumSize: const Size.fromHeight(AppSpacing.targetSecondary),
          textStyle: AppTypography.label,
        ),
        segments: labels.entries
            .map(
              (entry) => ButtonSegment(value: entry.key, label: Text(entry.value)),
            )
            .toList(),
        selected: {_period},
        onSelectionChanged: (selection) => setState(() {
          _period = selection.first;
          _subscribe();
        }),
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
        child: Text(_customStart == null ? AppStrings.reportsCustomRangeDefaultLabel : formatJalaliRange(_customStart!, _customEnd!)),
      ),
    );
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
  Future<_CycleCostInputs> _cycleCostInputs(FlockId flockId) async {
    final closeout = await widget.controller.flockRepository.closeoutFor(flockId);
    final cycleSummary =
        await widget.controller.financeRepository.watchSummary(flockId).first;
    return _CycleCostInputs(
      closeout: closeout,
      totalExpensesRial: cycleSummary.totalExpenses.value,
    );
  }

  List<Widget> _reportCards(BuildContext context, ReportState report) => [
        Section(
          title: AppStrings.reportsFlockPerformanceSectionTitle,
          children: [
            Text(
              '${AppStrings.reportsInitialBirdsLabelPrefix}${toPersianDigits('${report.flock!.initialBirds}')}',
              style: AppTypography.body.copyWith(color: AppColors.ink),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              '${AppStrings.reportsLiveBirdsLabelPrefix}${toPersianDigits('${report.flock!.initialBirds - report.totalMortality}')}',
              style: AppTypography.body.copyWith(color: AppColors.ink),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              '${AppStrings.reportsMortalityInPeriodLabelPrefix}${toPersianDigits('${report.totalMortality}')}',
              style: AppTypography.body.copyWith(color: AppColors.ink),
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
            FutureBuilder<_CycleCostInputs>(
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
                    '${AppStrings.reportsRecordedDaysLabelPrefix}${toPersianDigits('${report.dailyRecordCount}')}',
                    style: AppTypography.body.copyWith(color: AppColors.ink),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    '${AppStrings.reportsFeedConsumedLabelPrefix}${toPersianDigits(report.totalFeedKg.toStringAsFixed(1))}${AppStrings.reportsFeedConsumedUnitSuffix}',
                    style: AppTypography.body.copyWith(color: AppColors.ink),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    '${AppStrings.reportsWaterConsumedLabelPrefix}${toPersianDigits(report.totalWaterLiters.toStringAsFixed(1))}${AppStrings.reportsWaterConsumedUnitSuffix}',
                    style: AppTypography.body.copyWith(color: AppColors.ink),
                  ),
                ],
        ),
        Section(
          title: AppStrings.reportsFinanceSectionTitle,
          children: [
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
            Text(
              '${AppStrings.reportsProfitLossLabelPrefix}${formatMoney(report.financeSummary!.profit, widget.currencyUnit)}',
              style: AppTypography.body.copyWith(color: AppColors.ink),
            ),
          ],
        ),
      ];
}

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

/// One decimal place, Persian digits — or [AppStrings.insufficientData] when
/// the flock's weight-gain data is absent (the common, honest case: FCR needs
/// a farmer-entered weight sample that most daily logs won't carry).
String _formatFcr(double? fcr) {
  if (fcr == null) return AppStrings.insufficientData;
  return toPersianDigits(fcr.toStringAsFixed(1));
}

/// A rial-per-unit cost rendered through the same [formatMoney]/
/// [currencyLabel] machinery as every other money figure on this screen — or
/// [AppStrings.insufficientData] when the flock has no closeout yet (still
/// active) or its sold-birds/sold-kg denominator was missing or zero.
String _formatCost(double? costRial, CurrencyUnit unit) {
  if (costRial == null) return AppStrings.insufficientData;
  return formatMoney(MoneyRial(costRial.round()), unit);
}
