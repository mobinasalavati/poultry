import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/database/tables.dart';

void main() {
  test('profile currency accepts تومان and ریال storage values', () {
    expect(AppProfileCurrency.parse('toman'), AppProfileCurrency.toman);
    expect(AppProfileCurrency.parse('rial'), AppProfileCurrency.rial);
  });

  test('profile currency rejects unsupported values', () {
    expect(
      () => AppProfileCurrency.parse('dollar'),
      throwsFormatException,
    );
  });
}
