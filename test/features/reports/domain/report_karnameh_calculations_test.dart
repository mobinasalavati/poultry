import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/features/daily_logs/domain/daily_log_models.dart';
import 'package:poultryfarm/features/farms/domain/farm_models.dart';
import 'package:poultryfarm/features/finance/domain/finance_models.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';
import 'package:poultryfarm/features/reports/domain/report_chart_data.dart';
import 'package:poultryfarm/features/reports/domain/report_days.dart';
import 'package:poultryfarm/features/reports/domain/report_event_models.dart';
import 'package:poultryfarm/features/reports/domain/report_financial_models.dart';
import 'package:poultryfarm/features/reports/domain/report_karnameh_calculations.dart';
import 'package:poultryfarm/features/reports/domain/report_models.dart';

final _range = ReportRange(
  start: DateTime.utc(2026, 1, 1),
  end: DateTime.utc(2026, 2, 1),
);
final _today = DateTime.utc(2026, 2, 15);

ReportFlockFarm _flock({
  String id = 'f1',
  DateTime? arrival,
  int birds = 1000,
  String farmName = '',
}) => ReportFlockFarm(
  flockId: FlockId(id),
  farmId: const FarmId('farm'),
  farmName: farmName,
  arrivalDate: arrival ?? DateTime.utc(2025, 12, 1),
  initialBirds: birds,
);

DailyLog _log(DateTime date, int dead, {String id = 'f1'}) => DailyLog(
  flockId: FlockId(id),
  date: date,
  mortalityCount: dead,
  feedKg: 1,
  waterLiters: 1,
);

ReportSale _sale(DateTime date, {String id = 'f1', int birds = 100}) =>
    ReportSale(
      flockId: FlockId(id),
      date: date,
      birds: birds,
      amount: const MoneyRial(5000),
    );

ReportMedicationDone _med(
  DateTime completed, {
  DateTime? scheduled,
  String id = 'f1',
}) => ReportMedicationDone(
  flockId: FlockId(id),
  title: 'واکسن',
  scheduledAt: scheduled ?? completed,
  completedAt: completed,
);

ReportCloseout _close(DateTime at, {String id = 'f1'}) =>
    ReportCloseout(flockId: FlockId(id), closedAt: at);

FinancialEntry _expense(DateTime date, {String id = 'f1'}) => FinancialEntry(
  id: 'e-${date.toIso8601String()}',
  flockId: FlockId(id),
  category: 'خوراک',
  amount: const MoneyRial(1000),
  direction: FinanceDirection.expense,
  entryDate: date,
  paymentMethod: PaymentMethod.cash,
);

ReportKarnameh _build({
  List<ReportFlockFarm>? flocks,
  List<DailyLog> logs = const [],
  List<ReportSale> sales = const [],
  List<ReportMedicationDone> medications = const [],
  List<ReportCloseout> closeouts = const [],
  List<FinancialEntry> entries = const [],
  int recordedDays = 0,
  ReportRange? range,
  DateTime? today,
}) => buildReportKarnameh(
  flocks: flocks ?? [_flock()],
  logs: logs,
  sales: sales,
  medications: medications,
  closeouts: closeouts,
  entries: entries,
  recordedDays: recordedDays,
  range: range ?? _range,
  unit: ChartBucketUnit.day,
  today: today ?? _today,
);

DateTime _local(int d) => DateTime(2026, 1, d);

void main() {
  group('events', () {
    test('each kind lands on its day and bucket', () {
      final result = _build(
        flocks: [_flock(arrival: DateTime.utc(2026, 1, 3))],
        sales: [_sale(DateTime.utc(2026, 1, 10))],
        medications: [_med(DateTime.utc(2026, 1, 12))],
        closeouts: [_close(DateTime.utc(2026, 1, 20))],
        logs: [_log(DateTime.utc(2026, 1, 15), 5)],
      );
      final byKind = {for (final e in result.events) e.kind: e};
      expect(byKind[ReportEventKind.arrival]!.day, _local(3));
      expect(byKind[ReportEventKind.arrival]!.bucket, 2);
      expect(byKind[ReportEventKind.arrival]!.count, 1000);
      expect(byKind[ReportEventKind.sale]!.day, _local(10));
      expect(byKind[ReportEventKind.sale]!.bucket, 9);
      expect(byKind[ReportEventKind.sale]!.count, 100);
      expect(byKind[ReportEventKind.sale]!.amount, const MoneyRial(5000));
      expect(byKind[ReportEventKind.medication]!.bucket, 11);
      expect(byKind[ReportEventKind.medication]!.title, 'واکسن');
      expect(byKind[ReportEventKind.highMortality]!.bucket, 14);
      expect(byKind[ReportEventKind.highMortality]!.count, 5);
      expect(byKind[ReportEventKind.closeout]!.bucket, 19);
      expect(result.events.map((e) => e.kind), [
        ReportEventKind.arrival,
        ReportEventKind.sale,
        ReportEventKind.medication,
        ReportEventKind.highMortality,
        ReportEventKind.closeout,
      ]);
    });

    test('farmName is null for an unnamed flock, set otherwise', () {
      final one = _build(sales: [_sale(DateTime.utc(2026, 1, 10))]);
      expect(one.events.single.farmName, isNull);
      final many = _build(
        flocks: [_flock(farmName: 'الف')],
        sales: [_sale(DateTime.utc(2026, 1, 10))],
      );
      expect(many.events.single.farmName, 'الف');
    });

    test('high mortality threshold boundary', () {
      int count(int dead, {int birds = 1000}) => _build(
        flocks: [_flock(birds: birds)],
        logs: [_log(DateTime.utc(2026, 1, 5), dead)],
      ).events.where((e) => e.kind == ReportEventKind.highMortality).length;
      expect(count(5), 1);
      expect(count(4), 0);
      expect(count(0), 0);
      expect(count(0, birds: 0), 0);
    });

    test('mortality split across two flocks gets no event', () {
      final result = _build(
        flocks: [
          _flock(id: 'a'),
          _flock(id: 'b'),
        ],
        logs: [
          _log(DateTime.utc(2026, 1, 5), 3, id: 'a'),
          _log(DateTime.utc(2026, 1, 5), 2, id: 'b'),
        ],
      );
      expect(result.events, isEmpty);
    });

    test('two flocks over the threshold on one day give two events', () {
      final result = _build(
        flocks: [
          _flock(id: 'b'),
          _flock(id: 'a'),
        ],
        logs: [
          _log(DateTime.utc(2026, 1, 5), 6, id: 'a'),
          _log(DateTime.utc(2026, 1, 5), 7, id: 'b'),
        ],
      );
      expect(result.events.map((e) => e.flockId.value), ['a', 'b']);
      expect(result.events.map((e) => e.count), [6, 7]);
    });

    test('same-day mortality of one flock is summed', () {
      final result = _build(
        logs: [
          _log(DateTime.utc(2026, 1, 5), 3),
          _log(DateTime.utc(2026, 1, 5), 3),
        ],
      );
      expect(result.events.single.count, 6);
    });

    test('old closed cycle has no sale event', () {
      final result = _build(
        flocks: [_flock(arrival: DateTime.utc(2026, 1, 2))],
        closeouts: [_close(DateTime.utc(2026, 1, 25))],
        medications: [_med(DateTime.utc(2026, 1, 8))],
        logs: [_log(DateTime.utc(2026, 1, 9), 9)],
      );
      expect(result.events.map((e) => e.kind), [
        ReportEventKind.arrival,
        ReportEventKind.medication,
        ReportEventKind.highMortality,
        ReportEventKind.closeout,
      ]);
    });

    test('scheduledDay only when it differs from the done day', () {
      final other = _build(
        medications: [
          _med(DateTime.utc(2026, 1, 12), scheduled: DateTime.utc(2026, 1, 10)),
        ],
      );
      expect(other.events.single.scheduledDay, _local(10));
      final same = _build(medications: [_med(DateTime.utc(2026, 1, 12))]);
      expect(same.events.single.scheduledDay, isNull);
    });

    test('items of unknown flocks and out-of-range items are ignored', () {
      final result = _build(
        sales: [
          _sale(DateTime.utc(2026, 1, 10), id: 'zzz'),
          _sale(DateTime.utc(2026, 2, 1)),
          _sale(DateTime.utc(2025, 12, 31)),
        ],
      );
      expect(result.events, isEmpty);
      expect(result.summary.sales, 0);
    });
  });

  group('day key vs old instant', () {
    final key = DateTime.utc(2026, 1, 10);
    final old = DateTime.utc(2026, 1, 9, 20, 30);

    for (final stored in [key, old]) {
      final expectedBucket = reportDay(stored).day - 1;
      final expectedDay = DateTime(
        stored.toLocal().year,
        stored.toLocal().month,
        stored.toLocal().day,
      );
      final isKey = identical(stored, key);
      final expectedDayFinal = isKey ? _local(10) : expectedDay;
      final expectedBucketFinal = isKey ? 9 : expectedBucket;

      test('arrival $stored', () {
        final r = _build(flocks: [_flock(arrival: stored)]);
        expect(r.events.single.day, expectedDayFinal);
        expect(r.events.single.bucket, expectedBucketFinal);
      });
      test('closeout $stored', () {
        final r = _build(closeouts: [_close(stored)]);
        expect(r.events.single.day, expectedDayFinal);
        expect(r.events.single.bucket, expectedBucketFinal);
      });
      test('sale $stored', () {
        final r = _build(sales: [_sale(stored)]);
        expect(r.events.single.day, expectedDayFinal);
        expect(r.events.single.bucket, expectedBucketFinal);
        expect(r.summary.sales, 1);
      });
      test('medication completedAt $stored', () {
        final r = _build(medications: [_med(stored)]);
        expect(r.events.single.day, expectedDayFinal);
        expect(r.events.single.bucket, expectedBucketFinal);
        expect(r.summary.medications, 1);
      });
      test('high mortality log $stored', () {
        final r = _build(logs: [_log(stored, 9)]);
        expect(r.events.single.day, expectedDayFinal);
        expect(r.events.single.bucket, expectedBucketFinal);
      });
      test('expense entryDate $stored', () {
        final r = _build(entries: [_expense(stored)]);
        expect(r.summary.expenses, 1);
      });
    }

    test('expense counts only expenses inside the range', () {
      final r = _build(
        entries: [
          _expense(DateTime.utc(2026, 1, 31)),
          _expense(DateTime.utc(2026, 2, 1)),
          _expense(DateTime.utc(2025, 12, 31)),
        ],
      );
      expect(r.summary.expenses, 1);
    });
  });

  group('denominator', () {
    test('open flock arrived Jan 11, today after the range -> 21', () {
      final r = _build(flocks: [_flock(arrival: DateTime.utc(2026, 1, 11))]);
      expect(r.summary.activeDays, 21);
    });

    test('flock closed Jan 20 -> 10', () {
      final r = _build(
        flocks: [_flock(arrival: DateTime.utc(2026, 1, 11))],
        closeouts: [_close(DateTime.utc(2026, 1, 20))],
      );
      expect(r.summary.activeDays, 10);
    });

    test('two cycles with a gap count only their days', () {
      final r = _build(
        flocks: [
          _flock(id: 'a', arrival: DateTime.utc(2025, 12, 1)),
          _flock(id: 'b', arrival: DateTime.utc(2026, 1, 21)),
        ],
        closeouts: [_close(DateTime.utc(2026, 1, 10), id: 'a')],
      );
      expect(r.summary.activeDays, 10 + 11);
    });

    test('range after today -> 0, before arrival -> 0', () {
      final after = _build(today: DateTime.utc(2025, 12, 20));
      expect(after.summary.activeDays, 0);
      final before = _build(
        flocks: [_flock(arrival: DateTime.utc(2026, 3, 1))],
      );
      expect(before.summary.activeDays, 0);
    });

    test('today inside the range caps the interval', () {
      final r = _build(
        flocks: [_flock(arrival: DateTime.utc(2026, 1, 1))],
        today: DateTime.utc(2026, 1, 10),
      );
      expect(r.summary.activeDays, 10);
    });

    test('two simultaneous flocks sum to flock-days', () {
      final r = _build(
        flocks: [
          _flock(id: 'a', arrival: DateTime.utc(2025, 12, 1)),
          _flock(id: 'b', arrival: DateTime.utc(2025, 12, 1)),
        ],
      );
      expect(r.summary.activeDays, 62);
    });

    test('recordedDays is passed through; logs do not change activeDays', () {
      final flocks = [_flock(arrival: DateTime.utc(2026, 1, 11))];
      final without = _build(flocks: flocks, recordedDays: 7);
      final withLog = _build(
        flocks: flocks,
        recordedDays: 7,
        logs: [_log(DateTime.utc(2026, 1, 3), 0)],
      );
      expect(without.summary.recordedDays, 7);
      expect(withLog.summary.recordedDays, 7);
      expect(withLog.summary.activeDays, without.summary.activeDays);
    });

    test('closed cycle with old-instant bounds keeps its event and days', () {
      final closedAt = DateTime.utc(2026, 2, 10, 20, 30);
      final arrival = DateTime.utc(2026, 1, 1);
      final range = ReportRange(
        start: arrival,
        end: closedAt.add(const Duration(days: 1)),
      );
      final r = _build(
        flocks: [_flock(arrival: arrival)],
        closeouts: [_close(closedAt)],
        range: range,
      );
      final closeDay = reportDay(closedAt);
      final expected = closeDay.difference(DateTime.utc(2026, 1, 1)).inDays + 1;
      expect(
        r.events.where((e) => e.kind == ReportEventKind.closeout),
        hasLength(1),
      );
      expect(r.summary.activeDays, expected);
    });

    test('a flock with two closeouts uses the later one', () {
      final r = _build(
        flocks: [_flock(arrival: DateTime.utc(2026, 1, 11))],
        closeouts: [
          _close(DateTime.utc(2026, 1, 15)),
          _close(DateTime.utc(2026, 1, 20)),
        ],
      );
      expect(r.summary.activeDays, 10);
    });
  });

  test('events sort by day, kind, then flock id', () {
    final r = _build(
      flocks: [
        _flock(id: 'b'),
        _flock(id: 'a'),
      ],
      sales: [
        _sale(DateTime.utc(2026, 1, 10), id: 'b'),
        _sale(DateTime.utc(2026, 1, 10), id: 'a'),
        _sale(DateTime.utc(2026, 1, 9), id: 'b'),
      ],
      medications: [_med(DateTime.utc(2026, 1, 10), id: 'a')],
    );
    expect(
      r.events.map((e) => '${e.day.day}${e.kind.name}${e.flockId.value}'),
      ['9saleb', '10salea', '10saleb', '10medicationa'],
    );
  });
}
