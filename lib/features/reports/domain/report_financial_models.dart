import '../../../core/money/money.dart';
import '../../farms/domain/farm_models.dart';
import '../../flocks/domain/flock_models.dart';

bool _listEquals<T>(List<T> a, List<T> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// One share of a settlement document: how much of which deal it paid, on the
/// document's date. The deal's direction and flock come from the entry itself.
final class ReportAllocation {
  const ReportAllocation({
    required this.entryId,
    required this.date,
    required this.amount,
  });

  final String entryId;

  /// The settlement document's date.
  final DateTime date;
  final MoneyRial amount;

  @override
  bool operator ==(Object other) =>
      other is ReportAllocation &&
      other.entryId == entryId &&
      other.date == date &&
      other.amount == amount;

  @override
  int get hashCode => Object.hash(entryId, date, amount);
}

/// Which farm a flock belongs to, with the farm's name (archived farms
/// included), plus the flock's arrival day and starting birds. Feeds the
/// all-farms comparison and the karnameh.
final class ReportFlockFarm {
  const ReportFlockFarm({
    required this.flockId,
    required this.farmId,
    required this.farmName,
    required this.arrivalDate,
    required this.initialBirds,
  });

  final FlockId flockId;
  final FarmId farmId;
  final String farmName;
  final DateTime arrivalDate;
  final int initialBirds;

  @override
  bool operator ==(Object other) =>
      other is ReportFlockFarm &&
      other.flockId == flockId &&
      other.farmId == farmId &&
      other.farmName == farmName &&
      other.arrivalDate == arrivalDate &&
      other.initialBirds == initialBirds;

  @override
  int get hashCode =>
      Object.hash(flockId, farmId, farmName, arrivalDate, initialBirds);
}

/// One direction's open position at the balance date.
final class DirectionBalance {
  const DirectionBalance({
    required this.remaining,
    required this.overdueCount,
    required this.overdueAmount,
  });

  final MoneyRial remaining;
  final int overdueCount;
  final MoneyRial overdueAmount;

  @override
  bool operator ==(Object other) =>
      other is DirectionBalance &&
      other.remaining == remaining &&
      other.overdueCount == overdueCount &&
      other.overdueAmount == overdueAmount;

  @override
  int get hashCode => Object.hash(remaining, overdueCount, overdueAmount);
}

/// One bucket of the cumulative chart; both values are signed rials running
/// from the start of the range to the end of the bucket (display unsigned).
final class CumulativePoint {
  const CumulativePoint({
    required this.start,
    required this.recordsRial,
    required this.moneyRial,
  });

  final DateTime start;
  final int recordsRial;
  final int moneyRial;

  @override
  bool operator ==(Object other) =>
      other is CumulativePoint &&
      other.start == start &&
      other.recordsRial == recordsRial &&
      other.moneyRial == moneyRial;

  @override
  int get hashCode => Object.hash(start, recordsRial, moneyRial);
}

/// A farm's result in the range by records (income − expense, signed).
final class FarmResult {
  const FarmResult({
    required this.farmId,
    required this.farmName,
    required this.resultRial,
  });

  final FarmId farmId;
  final String farmName;
  final int resultRial;

  @override
  bool operator ==(Object other) =>
      other is FarmResult &&
      other.farmId == farmId &&
      other.farmName == farmName &&
      other.resultRial == resultRial;

  @override
  int get hashCode => Object.hash(farmId, farmName, resultRial);
}

/// The money half of a report: cash flow in the range, open balances at the
/// balance date, unreviewed deals, and the two extra charts' data.
final class ReportFinancials {
  const ReportFinancials({
    required this.asOf,
    required this.receipts,
    required this.payments,
    required this.receivable,
    required this.payable,
    required this.unreviewedIncomeCount,
    required this.unreviewedIncome,
    required this.unreviewedExpenseCount,
    required this.unreviewedExpense,
    required this.cumulative,
    required this.farmResults,
  });

  /// UTC day key of the balance date.
  final DateTime asOf;

  /// Documents dated inside the range.
  final MoneyRial receipts;
  final MoneyRial payments;
  final DirectionBalance receivable;
  final DirectionBalance payable;
  final int unreviewedIncomeCount;
  final MoneyRial unreviewedIncome;
  final int unreviewedExpenseCount;
  final MoneyRial unreviewedExpense;

  /// One point per bucket up to [asOf]; empty when nothing was counted.
  final List<CumulativePoint> cumulative;

  /// Empty unless the report was built with flock→farm names.
  final List<FarmResult> farmResults;

  /// Receipts minus payments (signed).
  int get netFlowRial => receipts.value - payments.value;

  bool get hasCumulativeData => cumulative.isNotEmpty;

  @override
  bool operator ==(Object other) =>
      other is ReportFinancials &&
      other.asOf == asOf &&
      other.receipts == receipts &&
      other.payments == payments &&
      other.receivable == receivable &&
      other.payable == payable &&
      other.unreviewedIncomeCount == unreviewedIncomeCount &&
      other.unreviewedIncome == unreviewedIncome &&
      other.unreviewedExpenseCount == unreviewedExpenseCount &&
      other.unreviewedExpense == unreviewedExpense &&
      _listEquals(other.cumulative, cumulative) &&
      _listEquals(other.farmResults, farmResults);

  @override
  int get hashCode => Object.hash(
    asOf,
    receipts,
    payments,
    receivable,
    payable,
    unreviewedIncomeCount,
    unreviewedIncome,
    unreviewedExpenseCount,
    unreviewedExpense,
    Object.hashAll(cumulative),
    Object.hashAll(farmResults),
  );
}
