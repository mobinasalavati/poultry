import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app_strings.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';
import 'package:poultryfarm/features/reports/application/report_karnameh_text.dart';
import 'package:poultryfarm/features/reports/domain/report_event_models.dart';

KarnamehSummary summary({
  int recorded = 28,
  int active = 30,
  int sales = 3,
  int meds = 2,
  int expenses = 14,
}) => KarnamehSummary(
  recordedDays: recorded,
  activeDays: active,
  sales: sales,
  medications: meds,
  expenses: expenses,
);

String joined(List<KarnamehSegment> s) =>
    s.map((e) => e.text).join(AppStrings.reportsKarnamehSeparator);

ReportEvent event(
  ReportEventKind kind, {
  String? farmName,
  int? count,
  MoneyRial? amount,
  String? title,
  DateTime? scheduledDay,
}) => ReportEvent(
  kind: kind,
  day: DateTime(2026, 3, 21),
  bucket: 0,
  flockId: const FlockId('f1'),
  farmName: farmName,
  count: count,
  amount: amount,
  title: title,
  scheduledDay: scheduledDay,
);

void main() {
  group('summary segments', () {
    test('spec example', () {
      final s = karnamehSummarySegments(summary(), isAllFarms: false);
      expect(
        joined(s),
        '۲۸ از ۳۰ روز ثبت‌شده · ۲ روز بدون ثبت · ۳ فروش · '
        '۲ واکسن/دارو انجام‌شده · ۱۴ هزینه',
      );
      expect(s.map((e) => e.warning), [false, true, false, false, false]);
    });

    test('all farms uses the flock-day unit', () {
      final s = karnamehSummarySegments(summary(), isAllFarms: true);
      expect(s.first.text, '۲۸ از ۳۰ روزِ گله ثبت‌شده');
    });

    test('fully recorded has no missing segment', () {
      final s = karnamehSummarySegments(
        summary(recorded: 30),
        isAllFarms: false,
      );
      expect(s.any((e) => e.warning), isFalse);
      expect(s.first.text, '۳۰ از ۳۰ روز ثبت‌شده');
    });

    test('recorded above active is capped', () {
      final s = karnamehSummarySegments(
        summary(recorded: 31),
        isAllFarms: false,
      );
      expect(s.first.text, '۳۰ از ۳۰ روز ثبت‌شده');
      expect(s.any((e) => e.warning), isFalse);
    });

    test('no active days drops recorded and missing', () {
      final s = karnamehSummarySegments(
        summary(recorded: 0, active: 0, meds: 0, expenses: 0),
        isAllFarms: false,
      );
      expect(joined(s), '۳ فروش');
    });

    test('nothing at all', () {
      final s = karnamehSummarySegments(
        summary(recorded: 0, active: 0, sales: 0, meds: 0, expenses: 0),
        isAllFarms: false,
      );
      expect(s.map((e) => e.text), [AppStrings.reportsKarnamehNoActiveFlock]);
    });

    test('zero counts omitted', () {
      final s = karnamehSummarySegments(
        summary(sales: 0, meds: 0, expenses: 0),
        isAllFarms: false,
      );
      expect(s.length, 2);
    });

    test('large numbers are grouped', () {
      final s = karnamehSummarySegments(
        summary(recorded: 1234, active: 1234),
        isAllFarms: true,
      );
      expect(s.first.text, startsWith('۱,۲۳۴ از ۱,۲۳۴'));
    });

    test('no minus signs', () {
      final t = joined(karnamehSummarySegments(summary(), isAllFarms: false));
      expect(t.contains('-') || t.contains('−'), isFalse);
    });

    test('prefix', () {
      expect(karnamehSummaryPrefix(isDaily: true), 'این روز: ');
      expect(karnamehSummaryPrefix(isDaily: false), 'این بازه: ');
    });
  });

  group('event text', () {
    test('letters and names are distinct', () {
      expect(ReportEventKind.values.map(reportEventLetter).toSet().length, 5);
      expect(ReportEventKind.values.map(reportEventName).toSet().length, 5);
      expect(reportEventLetter(ReportEventKind.arrival), 'ج');
      expect(reportEventName(ReportEventKind.sale), 'فروش');
    });

    test('sale detail is unsigned money in both units', () {
      final e = event(
        ReportEventKind.sale,
        count: 1200,
        amount: const MoneyRial(500000),
      );
      expect(
        reportEventDetail(e, CurrencyUnit.toman),
        '۱,۲۰۰ پرنده · ۵۰,۰۰۰ تومان',
      );
      expect(
        reportEventDetail(e, CurrencyUnit.rial),
        '۱,۲۰۰ پرنده · ۵۰۰,۰۰۰ ریال',
      );
      final neg = event(
        ReportEventKind.sale,
        count: 1,
        amount: const MoneyRial(-500000),
      );
      expect(reportEventDetail(neg, CurrencyUnit.toman).contains('-'), isFalse);
    });

    test('medication detail with and without scheduled day', () {
      expect(
        reportEventDetail(
          event(ReportEventKind.medication, title: 'گامبورو'),
          CurrencyUnit.toman,
        ),
        'گامبورو',
      );
      final d = reportEventDetail(
        event(
          ReportEventKind.medication,
          title: 'گامبورو',
          scheduledDay: DateTime(2026, 3, 20),
        ),
        CurrencyUnit.toman,
      );
      expect(d, startsWith('گامبورو'));
      expect(d, contains('روز برنامه: '));
      expect(d, contains('۱۴۰۴/۱۲/۲۹'));
    });

    test('mortality, arrival, closeout', () {
      expect(
        reportEventDetail(
          event(ReportEventKind.highMortality, count: 40),
          CurrencyUnit.toman,
        ),
        '۴۰ قطعه تلفات',
      );
      expect(
        reportEventDetail(
          event(ReportEventKind.arrival, count: 5000),
          CurrencyUnit.toman,
        ),
        'تعداد اولیه: ۵,۰۰۰',
      );
      expect(
        reportEventDetail(event(ReportEventKind.closeout), CurrencyUnit.toman),
        'پایان دوره',
      );
    });

    test('semantics label includes farm only when asked', () {
      final e = event(
        ReportEventKind.arrival,
        count: 5000,
        farmName: 'مزرعه یک',
      );
      final with_ = reportEventSemanticsLabel(
        e,
        CurrencyUnit.toman,
        withFarm: true,
      );
      final without = reportEventSemanticsLabel(
        e,
        CurrencyUnit.toman,
        withFarm: false,
      );
      for (final l in [with_, without]) {
        expect(l, contains('۱۴۰۵/۰۱/۰۱'));
        expect(l, contains('جوجه‌ریزی'));
        expect(l, contains('تعداد اولیه: ۵,۰۰۰'));
      }
      expect(with_, contains('مزرعه یک'));
      expect(without, isNot(contains('مزرعه یک')));
    });
  });
}
