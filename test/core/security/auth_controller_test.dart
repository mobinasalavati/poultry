import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/security/pin_service.dart';
import 'package:poultryfarm/features/authentication/application/auth_controller.dart';
import '../../support/fakes.dart';

void main() {
  test('biometric failure does not remove PIN fallback', () async {
    final keyStore = FakeKeyStore();
    final controller = AuthController(
      keyStore: keyStore,
      pinService: PinService(),
      biometricService: FakeBiometricService(available: true, authenticateSucceeds: false),
    );

    await controller.configurePin('۱۲۳۴');

    expect(await controller.unlockWithBiometrics(), isFalse);
    expect(await controller.unlockWithPin('۱۲۳۴'), isTrue);
  });
}
