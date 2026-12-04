import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/features/reports/domain/report_days.dart';

void main() {
  test('reportDay keeps a UTC day key', () {
    expect(reportDay(DateTime.utc(2026, 1, 5)), DateTime.utc(2026, 1, 5));
  });

  test('reportDay maps an instant to its local calendar day key', () {
    final instant = DateTime.utc(2026, 1, 5, 20, 30);
    final local = instant.toLocal();
    expect(
      reportDay(instant),
      DateTime.utc(local.year, local.month, local.day),
    );
  });

  test('dayKeyOf is the UTC key of the local y/m/d', () {
    expect(dayKeyOf(DateTime(2026, 3, 2, 23, 59)), DateTime.utc(2026, 3, 2));
  });

  test('localMidnightOf is local midnight of the key y/m/d', () {
    final result = localMidnightOf(DateTime.utc(2026, 3, 2));
    expect(result, DateTime(2026, 3, 2));
    expect(result.isUtc, isFalse);
  });
}
