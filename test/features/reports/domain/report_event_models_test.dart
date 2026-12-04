import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';
import 'package:poultryfarm/features/reports/domain/report_event_models.dart';

void main() {
  final day = DateTime.utc(2026, 2, 1);

  test('ReportSale compares by value', () {
    ReportSale make({int birds = 10}) => ReportSale(
      flockId: const FlockId('f'),
      date: day,
      birds: birds,
      amount: const MoneyRial(100),
    );
    expect(make(), make());
    expect(make().hashCode, make().hashCode);
    expect(make(), isNot(make(birds: 11)));
  });

  test('ReportMedicationDone compares by value', () {
    ReportMedicationDone make({String title = 'واکسن'}) => ReportMedicationDone(
      flockId: const FlockId('f'),
      title: title,
      scheduledAt: day,
      completedAt: day,
    );
    expect(make(), make());
    expect(make().hashCode, make().hashCode);
    expect(make(), isNot(make(title: 'دارو')));
  });

  test('ReportCloseout compares by value', () {
    ReportCloseout make({DateTime? at}) =>
        ReportCloseout(flockId: const FlockId('f'), closedAt: at ?? day);
    expect(make(), make());
    expect(make().hashCode, make().hashCode);
    expect(make(), isNot(make(at: DateTime.utc(2026, 2, 2))));
  });
}
