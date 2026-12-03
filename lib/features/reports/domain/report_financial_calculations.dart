import '../../../core/date/day_key.dart';
import '../../../core/money/money.dart';
import '../../farms/domain/farm_models.dart';
import '../../finance/domain/finance_models.dart';
import 'report_chart_data.dart';
import 'report_financial_models.dart';
import 'report_models.dart';

/// The calendar day a stored date shows on the farmer's phone, as a UTC day
/// key (see [shownDay]).
DateTime reportDay(DateTime stored) => shownDay(stored);

/// The balance date: the earlier of the range's last local day and [today]
/// (the clock's value, never the screen's anchor day), as a UTC day key.
DateTime reportAsOf(ReportRange range, DateTime today) {
  final end = range.end;
  final lastDay = DateTime.utc(end.year, end.month, end.day - 1);
  final todayKey = calendarDay(today);
  return todayKey.isBefore(lastDay) ? todayKey : lastDay;
}

DateTime _dayKeyOf(DateTime local) =>
    DateTime.utc(local.year, local.month, local.day);

/// A UTC day key as the local midnight of the same y/m/d, which is what the
/// bucket helpers expect.
DateTime _localMidnightOf(DateTime key) =>
    DateTime(key.year, key.month, key.day);

/// Builds the money half of a report.
///
/// [entries] are every entry of the reported scope (not range-filtered);
/// [allocations] may include other scopes' shares and are sliced by entry id.
/// A non-null [flockFarms] additionally builds the per-farm results.
ReportFinancials buildReportFinancials({
  required List<FinancialEntry> entries,
  required List<ReportAllocation> allocations,
  required ReportRange range,
  required ChartBucketUnit unit,
  required DateTime asOf,
  List<ReportFlockFarm>? flockFarms,
}) {
  final rangeStart = _dayKeyOf(range.start);
  final rangeEnd = _dayKeyOf(range.end);

  final tracked = <String, FinancialEntry>{
    for (final entry in entries)
      if (entry.isTracked) entry.id: entry,
  };
  // Only shares of tracked deals the report holds count; everything else
  // (other scopes, unreviewed entries, unknown ids) is ignored.
  final sharesByEntry = <String, List<ReportAllocation>>{};
  for (final allocation in allocations) {
    if (!tracked.containsKey(allocation.entryId)) continue;
    (sharesByEntry[allocation.entryId] ??= []).add(allocation);
  }

  var receipts = 0;
  var payments = 0;
  for (final entry in tracked.values) {
    final shares = sharesByEntry[entry.id];
    if (shares == null) continue;
    for (final share in shares) {
      final day = reportDay(share.date);
      if (day.isBefore(rangeStart) || !day.isBefore(rangeEnd)) continue;
      if (entry.direction == FinanceDirection.income) {
        receipts += share.amount.value;
      } else {
        payments += share.amount.value;
      }
    }
  }

  var receivable = 0, receivableOverdue = 0, receivableOverdueCount = 0;
  var payable = 0, payableOverdue = 0, payableOverdueCount = 0;
  for (final entry in tracked.values) {
    if (reportDay(entry.entryDate).isAfter(asOf)) continue;
    var paid = 0;
    for (final share in sharesByEntry[entry.id] ?? const <ReportAllocation>[]) {
      if (!reportDay(share.date).isAfter(asOf)) paid += share.amount.value;
    }
    final remaining = entry.amount.value - paid;
    if (remaining <= 0) continue;
    final due = entry.dueDate;
    final overdue = due != null && reportDay(due).isBefore(asOf);
    if (entry.direction == FinanceDirection.income) {
      receivable += remaining;
      if (overdue) {
        receivableOverdue += remaining;
        receivableOverdueCount += 1;
      }
    } else {
      payable += remaining;
      if (overdue) {
        payableOverdue += remaining;
        payableOverdueCount += 1;
      }
    }
  }

  var unreviewedIncomeCount = 0, unreviewedIncome = 0;
  var unreviewedExpenseCount = 0, unreviewedExpense = 0;
  for (final entry in entries) {
    if (entry.isTracked || !range.contains(entry.entryDate)) continue;
    if (entry.direction == FinanceDirection.income) {
      unreviewedIncomeCount += 1;
      unreviewedIncome += entry.amount.value;
    } else {
      unreviewedExpenseCount += 1;
      unreviewedExpense += entry.amount.value;
    }
  }

  return ReportFinancials(
    asOf: asOf,
    receipts: MoneyRial(receipts),
    payments: MoneyRial(payments),
    receivable: DirectionBalance(
      remaining: MoneyRial(receivable),
      overdueCount: receivableOverdueCount,
      overdueAmount: MoneyRial(receivableOverdue),
    ),
    payable: DirectionBalance(
      remaining: MoneyRial(payable),
      overdueCount: payableOverdueCount,
      overdueAmount: MoneyRial(payableOverdue),
    ),
    unreviewedIncomeCount: unreviewedIncomeCount,
    unreviewedIncome: MoneyRial(unreviewedIncome),
    unreviewedExpenseCount: unreviewedExpenseCount,
    unreviewedExpense: MoneyRial(unreviewedExpense),
    cumulative: _buildCumulative(
      entries: entries,
      tracked: tracked,
      sharesByEntry: sharesByEntry,
      range: range,
      unit: unit,
      asOf: asOf,
      rangeStart: rangeStart,
      rangeEnd: rangeEnd,
    ),
    farmResults: flockFarms == null
        ? const []
        : _buildFarmResults(entries, range, flockFarms),
  );
}

List<CumulativePoint> _buildCumulative({
  required List<FinancialEntry> entries,
  required Map<String, FinancialEntry> tracked,
  required Map<String, List<ReportAllocation>> sharesByEntry,
  required ReportRange range,
  required ChartBucketUnit unit,
  required DateTime asOf,
  required DateTime rangeStart,
  required DateTime rangeEnd,
}) {
  final starts = [
    for (final start in chartBucketStarts(range, unit))
      if (!_dayKeyOf(start).isAfter(asOf)) start,
  ];
  if (starts.isEmpty) return const [];
  final records = List<int>.filled(starts.length, 0);
  final money = List<int>.filled(starts.length, 0);
  var counted = false;

  void add(List<int> series, DateTime day, int delta) {
    final index = chartBucketIndex(_localMidnightOf(day), range, unit);
    if (index < 0 || index >= series.length) return;
    series[index] += delta;
    counted = true;
  }

  for (final entry in entries) {
    if (!range.contains(entry.entryDate)) continue;
    final day = reportDay(entry.entryDate);
    if (day.isAfter(asOf)) continue;
    final signed = entry.direction == FinanceDirection.income
        ? entry.amount.value
        : -entry.amount.value;
    add(records, day, signed);
  }
  for (final entry in tracked.values) {
    final shares = sharesByEntry[entry.id];
    if (shares == null) continue;
    for (final share in shares) {
      final day = reportDay(share.date);
      if (day.isBefore(rangeStart) || !day.isBefore(rangeEnd)) continue;
      if (day.isAfter(asOf)) continue;
      final signed = entry.direction == FinanceDirection.income
          ? share.amount.value
          : -share.amount.value;
      add(money, day, signed);
    }
  }
  if (!counted) return const [];

  var runningRecords = 0;
  var runningMoney = 0;
  return [
    for (var i = 0; i < starts.length; i++)
      CumulativePoint(
        start: starts[i],
        recordsRial: runningRecords += records[i],
        moneyRial: runningMoney += money[i],
      ),
  ];
}

List<FarmResult> _buildFarmResults(
  List<FinancialEntry> entries,
  ReportRange range,
  List<ReportFlockFarm> flockFarms,
) {
  final farmOfFlock = {for (final item in flockFarms) item.flockId: item};
  final results = <FarmId, int>{};
  final names = <FarmId, String>{};
  for (final entry in entries) {
    if (!range.contains(entry.entryDate)) continue;
    final farm = farmOfFlock[entry.flockId];
    if (farm == null) continue;
    final signed = entry.direction == FinanceDirection.income
        ? entry.amount.value
        : -entry.amount.value;
    results.update(farm.farmId, (v) => v + signed, ifAbsent: () => signed);
    names[farm.farmId] = farm.farmName;
  }
  final list = [
    for (final item in results.entries)
      FarmResult(
        farmId: item.key,
        farmName: names[item.key]!,
        resultRial: item.value,
      ),
  ];
  list.sort((a, b) {
    final byResult = b.resultRial.compareTo(a.resultRial);
    return byResult != 0 ? byResult : a.farmName.compareTo(b.farmName);
  });
  return list;
}
