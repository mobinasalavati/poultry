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
}
