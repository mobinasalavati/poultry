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
}
