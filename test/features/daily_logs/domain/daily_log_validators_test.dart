import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/features/daily_logs/domain/daily_log_models.dart';
import 'package:poultryfarm/features/daily_logs/domain/daily_log_validators.dart';

void main() {
  test('rejects mortality greater than current live birds', () {
    final result = validateDailyLog(
      currentLiveBirds: 10,
      draft: const DailyLogDraft(
        mortalityCount: 11,
        feedKg: 1,
        waterLiters: 2,
      ),
    );

    expect(result.isValid, isFalse);
  });

  test('rejects negative quantities', () {
    final result = validateDailyLog(
      currentLiveBirds: 10,
      draft: const DailyLogDraft(
        mortalityCount: 0,
        feedKg: -1,
        waterLiters: 2,
      ),
    );

    expect(result.isValid, isFalse);
  });

  test('accepts physically plausible negative temperature', () {
    final result = validateDailyLog(
      currentLiveBirds: 10,
      draft: const DailyLogDraft(
        mortalityCount: 0,
        feedKg: 1,
        waterLiters: 2,
        temperatureCelsius: -2,
      ),
    );

    expect(result.isValid, isTrue);
  });
}
