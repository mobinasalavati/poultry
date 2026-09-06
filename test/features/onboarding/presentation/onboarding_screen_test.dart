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
  Future<OnboardingController> buildController() async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    return OnboardingController(
      database: database,
      keyStore: _FakeKeyStore(),
      pinService: PinService(),
      biometricService: _FakeBiometricService(),
    );
  }

  testWidgets('renders the full-bleed amber header with the app name', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: OnboardingScreen(
          controller: await buildController(),
          onCompleted: () {},
        ),
      ),
    );

    expect(find.text('مرغداری'), findsOneWidget);
  });

  testWidgets('a successful save calls onCompleted', (tester) async {
    var completed = false;
    await tester.pumpWidget(
      MaterialApp(
        home: OnboardingScreen(
          controller: await buildController(),
          onCompleted: () => completed = true,
        ),
      ),
    );

    await tester.enterText(find.byType(TextField).at(0), 'مزرعه من');
    await tester.enterText(find.byType(TextField).at(1), '1234');
    await tester.tap(find.text('ذخیره و شروع'));
    await tester.pumpAndSettle();

    expect(completed, isTrue);
  });

  testWidgets('an invalid PIN shows an error and does not call onCompleted', (tester) async {
    var completed = false;
    await tester.pumpWidget(
      MaterialApp(
        home: OnboardingScreen(
          controller: await buildController(),
          onCompleted: () => completed = true,
        ),
      ),
    );

    await tester.enterText(find.byType(TextField).at(0), 'مزرعه من');
    // Fewer than the four digits PinService requires.
    await tester.enterText(find.byType(TextField).at(1), '12');
    await tester.tap(find.text('ذخیره و شروع'));
    await tester.pumpAndSettle();

    expect(find.text('PIN باید حداقل چهار رقم باشد'), findsOneWidget);
    expect(completed, isFalse);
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
