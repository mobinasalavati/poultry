import '../../../core/date/day_key.dart';
import '../../../core/money/money.dart';
import '../../daily_logs/domain/daily_log_models.dart';
import '../../finance/domain/finance_models.dart';
import '../../flocks/domain/flock_models.dart';
import 'report_chart_data.dart';
import 'report_days.dart';
import 'report_event_models.dart';
import 'report_financial_models.dart';
import 'report_models.dart';

/// A flock-day counts as high mortality from this share of the flock's initial
/// birds: 0.5 % per day.
const double highMortalityDailyFraction = 0.005;

/// Builds the karnameh summary and timeline events of a report.
///
/// Every source list is unscoped (everything of the report's scope); this
/// function keeps what falls inside [range] by calendar day. [recordedDays] is
/// the caller's own count of in-range daily logs and is passed through as is.
ReportKarnameh buildReportKarnameh({
  required List<ReportFlockFarm> flocks,
  required List<DailyLog> logs,
  required List<ReportSale> sales,
  required List<ReportMedicationDone> medications,
  required List<ReportCloseout> closeouts,
  required List<FinancialEntry> entries,
  required int recordedDays,
  required ReportRange range,
  required ChartBucketUnit unit,
  required DateTime today,
}) {
  final startDay = reportDay(range.start);
  final endDay = reportDay(range.end);
  final rangeLastDay = endDay.subtract(const Duration(days: 1));
  final todayKey = calendarDay(today);
  final byId = {for (final flock in flocks) flock.flockId: flock};

  bool inRange(DateTime day) => !day.isBefore(startDay) && day.isBefore(endDay);

  final events = <ReportEvent>[];

  ReportEvent make(
    ReportEventKind kind,
    DateTime day,
    ReportFlockFarm flock, {
    int? count,
    MoneyRial? amount,
    String? title,
    DateTime? scheduledDay,
  }) {
    final local = localMidnightOf(day);
    return ReportEvent(
      kind: kind,
      day: local,
      bucket: chartBucketIndex(local, range, unit),
      flockId: flock.flockId,
      farmName: flock.farmName.isEmpty ? null : flock.farmName,
      count: count,
      amount: amount,
      title: title,
      scheduledDay: scheduledDay == null ? null : localMidnightOf(scheduledDay),
    );
  }

  for (final flock in flocks) {
    final day = reportDay(flock.arrivalDate);
    if (inRange(day)) {
      events.add(
        make(ReportEventKind.arrival, day, flock, count: flock.initialBirds),
      );
    }
  }

  final latestClose = <FlockId, DateTime>{};
  for (final closeout in closeouts) {
    final flock = byId[closeout.flockId];
    if (flock == null) continue;
    final day = reportDay(closeout.closedAt);
    final known = latestClose[closeout.flockId];
    if (known == null || day.isAfter(known)) {
      latestClose[closeout.flockId] = day;
    }
    if (inRange(day)) {
      events.add(make(ReportEventKind.closeout, day, flock));
    }
  }

  var saleCount = 0;
  for (final sale in sales) {
    final flock = byId[sale.flockId];
    if (flock == null) continue;
    final day = reportDay(sale.date);
    if (!inRange(day)) continue;
    saleCount++;
    events.add(
      make(
        ReportEventKind.sale,
        day,
        flock,
        count: sale.birds,
        amount: sale.amount,
      ),
    );
  }

  var medicationCount = 0;
  for (final done in medications) {
    final flock = byId[done.flockId];
    if (flock == null) continue;
    final day = reportDay(done.completedAt);
    if (!inRange(day)) continue;
    medicationCount++;
    final scheduled = reportDay(done.scheduledAt);
    events.add(
      make(
        ReportEventKind.medication,
        day,
        flock,
        title: done.title,
        scheduledDay: scheduled == day ? null : scheduled,
      ),
    );
  }

  final dead = <(FlockId, DateTime), int>{};
  for (final log in logs) {
    if (!byId.containsKey(log.flockId)) continue;
    final day = reportDay(log.date);
    if (!inRange(day)) continue;
    dead.update(
      (log.flockId, day),
      (value) => value + log.mortalityCount,
      ifAbsent: () => log.mortalityCount,
    );
  }
  for (final item in dead.entries) {
    final flock = byId[item.key.$1]!;
    final count = item.value;
    if (count > 0 && count >= highMortalityDailyFraction * flock.initialBirds) {
      events.add(
        make(ReportEventKind.highMortality, item.key.$2, flock, count: count),
      );
    }
  }

  var expenseCount = 0;
  for (final entry in entries) {
    if (entry.direction != FinanceDirection.expense) continue;
    if (!byId.containsKey(entry.flockId)) continue;
    if (inRange(reportDay(entry.entryDate))) expenseCount++;
  }

  var activeDays = 0;
  for (final flock in flocks) {
    final arrival = reportDay(flock.arrivalDate);
    final from = arrival.isAfter(startDay) ? arrival : startDay;
    var to = latestClose[flock.flockId] ?? todayKey;
    if (rangeLastDay.isBefore(to)) to = rangeLastDay;
    if (todayKey.isBefore(to)) to = todayKey;
    if (!to.isBefore(from)) activeDays += to.difference(from).inDays + 1;
  }

  events.sort((a, b) {
    final byDay = a.day.compareTo(b.day);
    if (byDay != 0) return byDay;
    final byKind = a.kind.index.compareTo(b.kind.index);
    if (byKind != 0) return byKind;
    return a.flockId.value.compareTo(b.flockId.value);
  });

  return ReportKarnameh(
    summary: KarnamehSummary(
      recordedDays: recordedDays,
      activeDays: activeDays,
      sales: saleCount,
      medications: medicationCount,
      expenses: expenseCount,
    ),
    events: events,
  );
}
