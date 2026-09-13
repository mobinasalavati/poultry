import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/date/jalali_date_service.dart';

void main() {
  test('formats New Year 2026 as first day of 1405', () {
    expect(formatJalali(DateTime.utc(2026, 3, 21)), '۱۴۰۵/۰۱/۰۱');
  });

  test('formats January 1 2026 as 11 Dey 1404', () {
    expect(formatJalali(DateTime.utc(2026, 1, 1)), '۱۴۰۴/۱۰/۱۱');
  });

  test('formats a normal range with the two endpoints joined by " تا "', () {
    expect(
      formatJalaliRange(DateTime.utc(2026, 1, 1), DateTime.utc(2026, 3, 21)),
      '۱۴۰۴/۱۰/۱۱ تا ۱۴۰۵/۰۱/۰۱',
    );
  });

  test('formats a single-day range (start == end) with the day repeated', () {
    expect(
      formatJalaliRange(DateTime.utc(2026, 3, 21), DateTime.utc(2026, 3, 21)),
      '۱۴۰۵/۰۱/۰۱ تا ۱۴۰۵/۰۱/۰۱',
    );
  });

  test('parseJalali parses a valid Persian-digit date into a UTC DateTime', () {
    expect(parseJalali('۱۴۰۴/۱۰/۱۱'), DateTime.utc(2026, 1, 1));
  });

  test('parseJalali accepts ASCII digits too', () {
    expect(parseJalali('1404/10/11'), DateTime.utc(2026, 1, 1));
  });

  test('parseJalali returns null for an out-of-range day', () {
    expect(parseJalali('۱۴۰۴/۰۱/۳۲'), isNull);
  });

  test('parseJalali returns null for text with the wrong number of parts', () {
    expect(parseJalali('۱۴۰۴/۰۱'), isNull);
  });

  test('parseJalali returns null for non-numeric text', () {
    expect(parseJalali('نامعتبر'), isNull);
  });

  test('parseJalali returns null for an empty string', () {
    expect(parseJalali(''), isNull);
  });
}
