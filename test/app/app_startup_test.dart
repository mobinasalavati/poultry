import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/database/app_database.dart';
import 'package:poultryfarm/core/security/biometric_service.dart';
import 'package:poultryfarm/core/security/key_store.dart';
import 'package:poultryfarm/core/security/pin_service.dart';
import 'package:poultryfarm/features/onboarding/application/onboarding_controller.dart';
import 'package:poultryfarm/features/onboarding/presentation/onboarding_screen.dart';

void main() {
  testWidgets('shows farm setup on first launch', (tester) async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    final controller = OnboardingController(
      database: database,
      keyStore: _FakeKeyStore(),
      pinService: PinService(),
      biometricService: _FakeBiometricService(),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: OnboardingScreen(
          controller: controller,
          onCompleted: () {},
        ),
      ),
    );

    expect(find.text('راه‌اندازی مزرعه'), findsOneWidget);
    expect(find.text('نام مزرعه'), findsOneWidget);
    expect(find.text('ذخیره و شروع'), findsOneWidget);
    expect(find.text('واحد نمایش مبلغ'), findsNothing);
    expect(find.text('فعال‌سازی اثر انگشت'), findsNothing);
  });
}

final class _FakeKeyStore implements SecureKeyStore {
  final _values = <String, String>{};

  @override
  Future<void> delete(String key) async => _values.remove(key);

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> write(String key, String value) async => _values[key] = value;
}

final class _FakeBiometricService implements BiometricService {
  @override
  Future<bool> authenticate(String localizedReason) async => false;

  @override
  Future<bool> isAvailable() async => false;
}
