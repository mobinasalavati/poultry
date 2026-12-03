import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/date/day_key.dart';

void main() {
  test('truncates a morning timestamp to the start of its UTC day', () {
    expect(utcDayKey(DateTime.utc(2026, 1, 2, 9, 15)), DateTime.utc(2026, 1, 2));
  });

  test('truncates a moment just before midnight to the same UTC day', () {
    expect(
      utcDayKey(DateTime.utc(2026, 1, 2, 23, 59, 59)),
      DateTime.utc(2026, 1, 2),
    );
  });

  test('leaves an already-truncated UTC day unchanged', () {
    expect(utcDayKey(DateTime.utc(2026, 1, 2)), DateTime.utc(2026, 1, 2));
  });

  test('is idempotent', () {
    final x = DateTime.utc(2026, 1, 2, 14, 40);
    expect(utcDayKey(utcDayKey(x)), utcDayKey(x));
  });

  test('result is always UTC', () {
    expect(utcDayKey(DateTime.utc(2026, 1, 2, 9, 15)).isUtc, isTrue);
  });

  group('calendarDay', () {
    test('a local-midnight pick keeps its calendar day', () {
      // The Jalali picker returns local midnight, whatever the host zone.
      final picked = DateTime(2026, 12, 3);
      expect(calendarDay(picked), DateTime.utc(2026, 12, 3));
      expect(calendarDay(picked).isUtc, isTrue);
    });

    test('the time of day is ignored', () {
      expect(
        calendarDay(DateTime(2026, 12, 3, 23, 59)),
        DateTime.utc(2026, 12, 3),
      );
    });

    test(
      'utcDayKey would shift a local-midnight pick back one day on UTC+',
      () {
        final picked = DateTime(2026, 12, 3);
        expect(utcDayKey(picked), DateTime.utc(2026, 12, 2));
        expect(calendarDay(picked), DateTime.utc(2026, 12, 3));
      },
      skip: DateTime(2026, 12, 3).timeZoneOffset <= Duration.zero
          ? 'host time zone is not ahead of UTC'
          : false,
    );
  });

  group('shownDay', () {
    test('an entry picked as local midnight (the old way of saving it) shows '
        'on the day that was picked', () {
      expect(
        shownDay(DateTime(2026, 1, 12).toUtc()),
        DateTime.utc(2026, 1, 12),
      );
    });

    test('a saved calendar day (exact UTC midnight) shows as itself', () {
      expect(shownDay(DateTime.utc(2026, 1, 12)), DateTime.utc(2026, 1, 12));
    });

    test('result is always UTC', () {
      expect(shownDay(DateTime(2026, 1, 12, 15).toUtc()).isUtc, isTrue);
    });
  });
}
