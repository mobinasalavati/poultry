import 'package:flutter/material.dart';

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
          if (snapshot.hasError) return const Center(child: Text('خطا در دریافت گزارش‌ها'));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final report = snapshot.data!;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _periodSelector(context),
              if (_period == ReportPeriod.custom) _customRangeButton(context),
              if (report.flock == null)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('برای مشاهده گزارش، ابتدا یک گله ایجاد کنید.', textAlign: TextAlign.center),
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
    return DropdownButtonFormField<ReportPeriod>(
      initialValue: _period,
      decoration: const InputDecoration(labelText: 'دوره گزارش'),
      items: labels.entries
          .map((entry) => DropdownMenuItem(value: entry.key, child: Text(entry.value)))
          .toList(),
      onChanged: (value) => setState(() {
        _period = value ?? ReportPeriod.yearly;
        _subscribe();
      }),
    );
  }

  Widget _customRangeButton(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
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
        _card(context, 'عملکرد گله', [
          Text('پرندگان اولیه: ${toPersianDigits('${report.flock!.initialBirds}')}'),
          Text('پرندگان زنده: ${toPersianDigits('${report.flock!.initialBirds - report.totalMortality}')}'),
          Text('تلفات در دوره: ${toPersianDigits('${report.totalMortality}')}'),
        ]),
        _card(context, 'گزارش روزانه', report.dailyRecordCount == 0
            ? [const Text('در این دوره گزارش روزانه‌ای ثبت نشده است.')]
            : [
                Text('تعداد روزهای ثبت‌شده: ${toPersianDigits('${report.dailyRecordCount}')}'),
                Text('مصرف دان: ${toPersianDigits(report.totalFeedKg.toStringAsFixed(1))} کیلوگرم'),
                Text('مصرف آب: ${toPersianDigits(report.totalWaterLiters.toStringAsFixed(1))} لیتر'),
              ]),
        _card(context, 'گزارش مالی', [
          Text('درآمد: ${formatMoney(report.financeSummary!.totalIncome, widget.currencyUnit)}'),
          Text('هزینه: ${formatMoney(report.financeSummary!.totalExpenses, widget.currencyUnit)}'),
          Text('سود/زیان: ${formatMoney(report.financeSummary!.profit, widget.currencyUnit)}'),
        ]),
      ];

  Widget _card(BuildContext context, String title, List<Widget> children) => Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            ...children.map((child) => Padding(padding: const EdgeInsets.only(bottom: 4), child: child)),
          ]),
        ),
      );
}
