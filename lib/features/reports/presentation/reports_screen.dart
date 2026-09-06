import 'package:flutter/material.dart';

import '../../../app/design/section.dart';
import '../../../app/design/tokens.dart';
import '../../../core/date/jalali_date_service.dart';
import '../../../core/format/persian_numerals.dart';
import '../../../core/money/money.dart';
import '../../../core/money/money_format.dart';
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
      appBar: AppBar(title: const Text('گزارش‌ها')),
      body: StreamBuilder<ReportState>(
        stream: _reportStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('خطا در دریافت گزارش‌ها', style: AppTypography.body),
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
                    'برای مشاهده گزارش، ابتدا یک گله ایجاد کنید.',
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
      ReportPeriod.daily: 'روزانه',
      ReportPeriod.weekly: 'هفتگی',
      ReportPeriod.monthly: 'ماهانه',
      ReportPeriod.yearly: 'سالانه',
      ReportPeriod.custom: 'بازه دلخواه',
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
        child: Text(_customStart == null ? 'انتخاب بازه' : formatJalaliRange(_customStart!, _customEnd!)),
      ),
    );
  }

  List<Widget> _reportCards(BuildContext context, ReportState report) => [
        Section(
          title: 'عملکرد گله',
          children: [
            Text(
              'پرندگان اولیه: ${toPersianDigits('${report.flock!.initialBirds}')}',
              style: AppTypography.body.copyWith(color: AppColors.ink),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'پرندگان زنده: ${toPersianDigits('${report.flock!.initialBirds - report.totalMortality}')}',
              style: AppTypography.body.copyWith(color: AppColors.ink),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'تلفات در دوره: ${toPersianDigits('${report.totalMortality}')}',
              style: AppTypography.body.copyWith(color: AppColors.ink),
            ),
          ],
        ),
        Section(
          title: 'گزارش روزانه',
          children: report.dailyRecordCount == 0
              ? [
                  Text(
                    'در این دوره گزارش روزانه‌ای ثبت نشده است.',
                    style: AppTypography.body.copyWith(color: AppColors.ink),
                  ),
                ]
              : [
                  Text(
                    'تعداد روزهای ثبت‌شده: ${toPersianDigits('${report.dailyRecordCount}')}',
                    style: AppTypography.body.copyWith(color: AppColors.ink),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'مصرف دان: ${toPersianDigits(report.totalFeedKg.toStringAsFixed(1))} کیلوگرم',
                    style: AppTypography.body.copyWith(color: AppColors.ink),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'مصرف آب: ${toPersianDigits(report.totalWaterLiters.toStringAsFixed(1))} لیتر',
                    style: AppTypography.body.copyWith(color: AppColors.ink),
                  ),
                ],
        ),
        Section(
          title: 'گزارش مالی',
          children: [
            Text(
              'درآمد: ${formatMoney(report.financeSummary!.totalIncome, widget.currencyUnit)}',
              style: AppTypography.body.copyWith(color: AppColors.ink),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'هزینه: ${formatMoney(report.financeSummary!.totalExpenses, widget.currencyUnit)}',
              style: AppTypography.body.copyWith(color: AppColors.ink),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'سود/زیان: ${formatMoney(report.financeSummary!.profit, widget.currencyUnit)}',
              style: AppTypography.body.copyWith(color: AppColors.ink),
            ),
          ],
        ),
      ];
}
