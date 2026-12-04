import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/features/farms/domain/farm_models.dart';
import 'package:poultryfarm/features/finance/domain/finance_models.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';
import 'package:poultryfarm/features/reports/domain/report_chart_data.dart';
import 'package:poultryfarm/features/reports/domain/report_financial_calculations.dart';
import 'package:poultryfarm/features/reports/domain/report_financial_models.dart';
import 'package:poultryfarm/features/reports/domain/report_models.dart';

DateTime _d(int y, int m, int d) => DateTime.utc(y, m, d);

final _january = ReportRange(
  start: DateTime(2026, 1, 1),
  end: DateTime(2026, 2, 1),
);

int _entrySeq = 0;

FinancialEntry _deal(
  int amount, {
  required DateTime date,
  FinanceDirection direction = FinanceDirection.income,
  DateTime? due,
  String flock = 'flock-1',
  String? id,
  bool tracked = true,
}) => FinancialEntry(
  id: id ?? 'e${_entrySeq++}',
  flockId: FlockId(flock),
  category: 'دسته',
  amount: MoneyRial(amount),
  direction: direction,
  entryDate: date,
  paymentMethod: PaymentMethod.cash,
  dueDate: due,
  settlementState: tracked
      ? EntrySettlementState.tracked
      : EntrySettlementState.unreviewed,
);

ReportAllocation _alloc(String entryId, DateTime date, int amount) =>
    ReportAllocation(entryId: entryId, date: date, amount: MoneyRial(amount));

ReportFinancials _build({
  required List<FinancialEntry> entries,
  List<ReportAllocation> allocations = const [],
  ReportRange? range,
  ChartBucketUnit unit = ChartBucketUnit.week,
  DateTime? asOf,
  List<ReportFlockFarm>? flockFarms,
}) => buildReportFinancials(
  entries: entries,
  allocations: allocations,
  range: range ?? _january,
  unit: unit,
  asOf: asOf ?? _d(2026, 1, 31),
  flockFarms: flockFarms,
);

DateTime _key(DateTime localMidnight) =>
    DateTime.utc(localMidnight.year, localMidnight.month, localMidnight.day);

void main() {
  test('receipts and payments count only documents dated inside the range', () {
    final deal = _deal(1000, date: _d(2026, 1, 5), id: 'a');
    final result = _build(
      entries: [deal],
      allocations: [
        _alloc('a', _d(2026, 1, 10), 400),
        _alloc('a', _d(2026, 2, 2), 100),
      ],
    );
    expect(result.receipts, const MoneyRial(400));
    expect(result.payments, const MoneyRial(0));
    expect(result.netFlowRial, 400);
  });

  test('net flow is negative when more was paid than received', () {
    final bill = _deal(
      250,
      date: _d(2026, 1, 5),
      direction: FinanceDirection.expense,
      id: 'x',
    );
    final result = _build(
      entries: [bill],
      allocations: [_alloc('x', _d(2026, 1, 6), 250)],
    );
    expect(result.payments, const MoneyRial(250));
    expect(result.netFlowRial, -250);
  });

  test('balances are as of the balance date and include deals older than the '
      'range', () {
    final old = _deal(1000, date: _d(2025, 11, 20), id: 'old');
    final untouched = _build(
      entries: [old],
      allocations: [_alloc('old', _d(2026, 2, 3), 300)], // after asOf
    );
    expect(untouched.receivable.remaining, const MoneyRial(1000));

    final reduced = _build(
      entries: [old],
      allocations: [
        _alloc('old', _d(2025, 12, 1), 300),
        _alloc('old', _d(2026, 1, 31), 200),
        _alloc('old', _d(2026, 2, 3), 100),
      ],
    );
    expect(reduced.receivable.remaining, const MoneyRial(500));
  });

  test('balance date is today for a range that ends in the future', () {
    final today = DateTime(2026, 1, 15, 14, 30);
    final asOf = reportAsOf(_january, today);
    expect(asOf, _d(2026, 1, 15));

    final later = _deal(700, date: _d(2026, 1, 20), id: 'later');
    final sooner = _deal(300, date: _d(2026, 1, 10), id: 'sooner');
    final result = _build(entries: [later, sooner], asOf: asOf);
    expect(result.receivable.remaining, const MoneyRial(300));
  });

  test('due on the balance date is not overdue', () {
    final onDay = _deal(100, date: _d(2026, 1, 2), due: _d(2026, 1, 31));
    final dayBefore = _deal(250, date: _d(2026, 1, 2), due: _d(2026, 1, 30));
    expect(_build(entries: [onDay]).receivable.overdueCount, 0);
    final result = _build(entries: [dayBefore]);
    expect(result.receivable.overdueCount, 1);
    expect(result.receivable.overdueAmount, const MoneyRial(250));
    expect(result.receivable.overdueAmount, result.receivable.remaining);
  });

  test('a fully settled deal is not a balance and not overdue', () {
    final deal = _deal(
      500,
      date: _d(2026, 1, 2),
      due: _d(2026, 1, 10),
      id: 'p',
    );
    final result = _build(
      entries: [deal],
      allocations: [_alloc('p', _d(2026, 1, 8), 500)],
    );
    expect(result.receivable.remaining, const MoneyRial(0));
    expect(result.receivable.overdueCount, 0);
    expect(result.receivable.overdueAmount, const MoneyRial(0));
  });

  test('unreviewed deals are counted in the range but not in any balance or '
      'flow', () {
    final result = _build(
      entries: [
        _deal(200, date: _d(2026, 1, 8), tracked: false),
        _deal(
          90,
          date: _d(2026, 1, 9),
          direction: FinanceDirection.expense,
          tracked: false,
        ),
        _deal(777, date: _d(2025, 12, 9), tracked: false),
      ],
    );
    expect(result.unreviewedIncomeCount, 1);
    expect(result.unreviewedIncome, const MoneyRial(200));
    expect(result.unreviewedExpenseCount, 1);
    expect(result.unreviewedExpense, const MoneyRial(90));
    expect(result.receipts, const MoneyRial(0));
    expect(result.receivable.remaining, const MoneyRial(0));
    expect(result.payable.remaining, const MoneyRial(0));
  });

  test('shared document is counted once for all farms and per share for one '
      'farm', () {
    final a = _deal(1000, date: _d(2026, 1, 5), id: 'a', flock: 'f1');
    final b = _deal(500, date: _d(2026, 1, 6), id: 'b', flock: 'f2');
    final shared = [
      _alloc('a', _d(2026, 1, 10), 300),
      _alloc('b', _d(2026, 1, 10), 200),
    ];
    expect(
      _build(entries: [a, b], allocations: shared).receipts,
      const MoneyRial(500),
    );
    expect(
      _build(entries: [a], allocations: shared).receipts,
      const MoneyRial(300),
    );
  });

  test('an instant-dated entry belongs to its local day', () {
    final range = ReportRange(
      start: DateTime(2026, 1, 12),
      end: DateTime(2026, 1, 13),
    );
    final instant = DateTime(2026, 1, 12, 9).toUtc();
    expect(range.contains(instant), isTrue);
    expect(reportDay(instant), _d(2026, 1, 12));

    final document = DateTime(2026, 1, 12, 0, 30).toUtc();
    expect(reportDay(document), _d(2026, 1, 12));

    final deal = _deal(100, date: instant, id: 'i');
    final result = _build(
      entries: [deal],
      allocations: [_alloc('i', document, 40)],
      range: range,
      unit: ChartBucketUnit.day,
      asOf: _d(2026, 1, 12),
    );
    expect(result.receipts, const MoneyRial(40));
    expect(result.cumulative, hasLength(1));
    expect(result.cumulative.single.recordsRial, 100);
    expect(result.cumulative.single.moneyRial, 40);
  });

  test('cumulative lines accumulate per bucket and each point is the '
      'end-of-bucket total', () {
    final range = ReportRange(
      start: DateTime(2026, 1, 1),
      end: DateTime(2026, 1, 5),
    );
    final entries = [
      _deal(1000, date: _d(2026, 1, 2), tracked: false), // unreviewed counts
      _deal(
        400,
        date: _d(2026, 1, 4),
        direction: FinanceDirection.expense,
        id: 'exp',
      ),
      _deal(600, date: _d(2026, 1, 3), id: 'inc'),
    ];
    final result = _build(
      entries: entries,
      allocations: [_alloc('inc', _d(2026, 1, 3), 600)],
      range: range,
      unit: ChartBucketUnit.day,
      asOf: _d(2026, 1, 4),
    );
    expect(result.cumulative, hasLength(4));
    expect(result.cumulative.map((p) => p.recordsRial), [0, 1000, 1600, 1200]);
    expect(result.cumulative.map((p) => p.moneyRial), [0, 0, 600, 600]);
  });

  test('cumulative drops buckets after the balance date', () {
    final deal = _deal(100, date: _d(2026, 1, 3));
    final asOf = _d(2026, 1, 10); // inside the second weekly bucket
    final result = _build(entries: [deal], asOf: asOf);
    final all = chartBucketStarts(_january, ChartBucketUnit.week);
    final kept = all.where((s) => !_key(s).isAfter(asOf)).length;
    expect(result.cumulative.length, kept);
    expect(result.cumulative.length, lessThan(all.length));
    for (final point in result.cumulative) {
      expect(_key(point.start).isAfter(asOf), isFalse);
    }
  });

  test('no entries and no documents in range gives no cumulative data', () {
    expect(_build(entries: const []).hasCumulativeData, isFalse);
    final future = _deal(100, date: _d(2026, 1, 25));
    final result = _build(entries: [future], asOf: _d(2026, 1, 10));
    expect(result.hasCumulativeData, isFalse);
  });

  test('farm results rank farms by result and skip farms without entries', () {
    final flockFarms = [
      ReportFlockFarm(
        flockId: FlockId('f1'),
        farmId: FarmId('farm-1'),
        farmName: 'الف',
        arrivalDate: DateTime.utc(2026, 1, 1),
        initialBirds: 1000,
      ),
      ReportFlockFarm(
        flockId: FlockId('f2'),
        farmId: FarmId('farm-2'),
        farmName: 'ب',
        arrivalDate: DateTime.utc(2026, 1, 1),
        initialBirds: 1000,
      ),
      ReportFlockFarm(
        flockId: FlockId('f3'),
        farmId: FarmId('farm-3'),
        farmName: 'ج',
        arrivalDate: DateTime.utc(2026, 1, 1),
        initialBirds: 1000,
      ),
      ReportFlockFarm(
        flockId: FlockId('f4'),
        farmId: FarmId('farm-4'),
        farmName: 'د',
        arrivalDate: DateTime.utc(2026, 1, 1),
        initialBirds: 1000,
      ),
    ];
    final entries = [
      _deal(1000, date: _d(2026, 1, 5), flock: 'f1'),
      _deal(
        300,
        date: _d(2026, 1, 6),
        flock: 'f1',
        direction: FinanceDirection.expense,
      ),
      _deal(
        900,
        date: _d(2026, 1, 6),
        flock: 'f2',
        direction: FinanceDirection.expense,
      ),
      _deal(1500, date: _d(2026, 1, 7), flock: 'f3', tracked: false),
      _deal(5000, date: _d(2025, 12, 7), flock: 'f4'), // outside the range
    ];
    final result = _build(entries: entries, flockFarms: flockFarms);
    expect(result.farmResults.map((r) => r.farmName), ['ج', 'الف', 'ب']);
    expect(result.farmResults.map((r) => r.resultRial), [1500, 700, -900]);
    expect(_build(entries: entries).farmResults, isEmpty);
  });

  test('an entry whose flock is unknown to flockFarms is skipped without '
      'error', () {
    final result = _build(
      entries: [
        _deal(100, date: _d(2026, 1, 5), flock: 'f1'),
        _deal(900, date: _d(2026, 1, 5), flock: 'ghost'),
      ],
      flockFarms: [
        ReportFlockFarm(
          flockId: FlockId('f1'),
          farmId: FarmId('farm-1'),
          farmName: 'الف',
          arrivalDate: DateTime.utc(2026, 1, 1),
          initialBirds: 1000,
        ),
      ],
    );
    expect(result.farmResults.map((r) => r.resultRial), [100]);
    expect(result.cumulative.last.recordsRial, 1000); // totals still count it
  });

  test("reportAsOf picks the earlier of the range's last day and today", () {
    expect(reportAsOf(_january, DateTime(2026, 3, 9, 8)), _d(2026, 1, 31));
    expect(
      reportAsOf(_january, DateTime(2026, 1, 31, 23, 59)),
      _d(2026, 1, 31),
    );
    expect(reportAsOf(_january, DateTime(2026, 1, 15)), _d(2026, 1, 15));
    expect(reportAsOf(_january, DateTime(2025, 12, 20)), _d(2025, 12, 20));
  });

  test('a part-paid overdue payable keeps only the remainder', () {
    final bill = _deal(
      1000,
      date: _d(2026, 1, 2),
      direction: FinanceDirection.expense,
      due: _d(2026, 1, 30),
      id: 'bill',
    );
    final result = _build(
      entries: [bill],
      allocations: [_alloc('bill', _d(2026, 1, 10), 300)],
    );
    expect(result.payable.remaining, const MoneyRial(700));
    expect(result.payable.overdueCount, 1);
    expect(result.payable.overdueAmount, const MoneyRial(700));
    expect(result.receivable.remaining, const MoneyRial(0));
  });

  test('a deal without a due date is never overdue', () {
    final result = _build(entries: [_deal(400, date: _d(2026, 1, 2))]);
    expect(result.receivable.remaining, const MoneyRial(400));
    expect(result.receivable.overdueCount, 0);
  });

  test(
    'an allocation pointing at an unreviewed or unknown entry is ignored',
    () {
      final loose = _deal(
        500,
        date: _d(2026, 1, 2),
        id: 'loose',
        tracked: false,
      );
      final result = _build(
        entries: [loose],
        allocations: [
          _alloc('loose', _d(2026, 1, 10), 500),
          _alloc('nowhere', _d(2026, 1, 10), 500),
        ],
      );
      expect(result.receipts, const MoneyRial(0));
      expect(result.payments, const MoneyRial(0));
    },
  );

  test(
    'value equality: two financials built from the same input are equal',
    () {
      ReportFinancials make() => _build(
        entries: [
          _deal(1000, date: _d(2026, 1, 5), id: 'a', flock: 'f1'),
          _deal(
            200,
            date: _d(2026, 1, 6),
            id: 'b',
            flock: 'f1',
            direction: FinanceDirection.expense,
            due: _d(2026, 1, 8),
          ),
        ],
        allocations: [_alloc('a', _d(2026, 1, 9), 400)],
        flockFarms: [
          ReportFlockFarm(
            flockId: FlockId('f1'),
            farmId: FarmId('farm-1'),
            farmName: 'الف',
            arrivalDate: DateTime.utc(2026, 1, 1),
            initialBirds: 1000,
          ),
        ],
      );
      final one = make();
      final two = make();
      expect(one, two);
      expect(one.hashCode, two.hashCode);
      expect(one.cumulative.first, two.cumulative.first);
      expect(one.farmResults.single, two.farmResults.single);
      expect(one.receivable, two.receivable);
      expect(one, isNot(_build(entries: [_deal(1, date: _d(2026, 1, 5))])));
    },
  );
}
