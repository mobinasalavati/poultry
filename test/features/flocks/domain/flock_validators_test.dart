import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/features/farms/domain/farm_models.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';
import 'package:poultryfarm/features/flocks/domain/flock_validators.dart';

void main() {
  test('allows creating a flock when none is active', () {
    expect(validateActiveFlockCount(0).isValid, isTrue);
  });

  test('rejects creating a flock when one is active', () {
    expect(validateActiveFlockCount(1).isValid, isFalse);
  });

  test('rejects invalid flock draft values', () {
    final result = validateFlockDraft(
      const FlockDraft(
        farmId: FarmId('farm-1'),
        name: 'گله',
        initialBirds: 0,
      ),
    );

    expect(result.isValid, isFalse);
  });
}
