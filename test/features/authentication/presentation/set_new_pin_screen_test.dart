import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app_strings.dart';
import 'package:poultryfarm/core/security/biometric_service.dart';
import 'package:poultryfarm/core/security/key_store.dart';
import 'package:poultryfarm/core/security/pin_service.dart';
import 'package:poultryfarm/features/authentication/application/auth_controller.dart';
import 'package:poultryfarm/features/authentication/presentation/set_new_pin_screen.dart';

/// Bounded replacement for `pumpAndSettle()` after the async submit.
/// `SetNewPinScreen` flips `PrimaryAction.busy` true→false around its async
/// `configurePin`, and `busy: true` renders an indeterminate
/// `CircularProgressIndicator` whose ticker never idles — `pumpAndSettle()`
/// would spin to the 10-minute timeout. Mirrors the idiom in
/// `test/features/backup/presentation/backup_screen_test.dart`.
Future<void> _flush(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 200));
  await tester.pump();
}

void main() {
  AuthController buildController(_FakeKeyStore keyStore) {
    return AuthController(
      keyStore: keyStore,
      pinService: PinService(),
      biometricService: _FakeBiometricService(available: false),
    );
  }

  Future<void> pumpScreen(
    WidgetTester tester, {
    required AuthController authController,
    required VoidCallback onPinSet,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        home: SetNewPinScreen(
          authController: authController,
          onPinSet: onPinSet,
        ),
      ),
    );
  }

  Future<void> enterAndSubmit(
    WidgetTester tester, {
    required String pin,
    required String confirm,
  }) async {
    await tester.enterText(
      find.widgetWithText(TextField, AppStrings.setNewPinLabel),
      pin,
    );
    await tester.enterText(
      find.widgetWithText(TextField, AppStrings.setNewPinConfirmLabel),
      confirm,
    );
    await tester.tap(
      find.widgetWithText(FilledButton, AppStrings.setNewPinSubmitAction),
    );
    // NOT pumpAndSettle: `PrimaryAction(busy: true)` renders an indeterminate
    // `CircularProgressIndicator` whose ticker never idles while `_busy` is set
    // around the async configurePin, so pumpAndSettle would spin to the timeout.
    await _flush(tester);
  }

  testWidgets('a matching valid PIN calls onPinSet once and stores the hash',
      (tester) async {
    final keyStore = _FakeKeyStore();
    final controller = buildController(keyStore);

    var pinSetCount = 0;
    await pumpScreen(
      tester,
      authController: controller,
      onPinSet: () => pinSetCount++,
    );

    await enterAndSubmit(tester, pin: '4321', confirm: '4321');

    expect(pinSetCount, 1);
    final stored = await keyStore.read(AuthController.pinStorageKey);
    expect(stored, isNotNull);
    // Serialized StoredPin is `<saltBase64>.<hashBase64>`.
    expect(stored, contains('.'));
  });

  testWidgets('a mismatched confirmation shows the error and does not set the PIN',
      (tester) async {
    final keyStore = _FakeKeyStore();
    final controller = buildController(keyStore);

    var pinSetCount = 0;
    await pumpScreen(
      tester,
      authController: controller,
      onPinSet: () => pinSetCount++,
    );

    await enterAndSubmit(tester, pin: '1234', confirm: '5678');

    expect(find.text(AppStrings.setNewPinMismatchError), findsOneWidget);
    expect(pinSetCount, 0);
    expect(await keyStore.read(AuthController.pinStorageKey), isNull);
  });

  testWidgets('a too-short PIN shows the error and does not set the PIN',
      (tester) async {
    final keyStore = _FakeKeyStore();
    final controller = buildController(keyStore);

    var pinSetCount = 0;
    await pumpScreen(
      tester,
      authController: controller,
      onPinSet: () => pinSetCount++,
    );

    await enterAndSubmit(tester, pin: '12', confirm: '12');

    expect(find.text(AppStrings.setNewPinTooShortError), findsOneWidget);
    expect(pinSetCount, 0);
    expect(await keyStore.read(AuthController.pinStorageKey), isNull);
  });
}

/// Map-backed [SecureKeyStore], matching the private fake in
/// `test/app/app_startup_test.dart` (Dart private-class visibility prevents
/// importing it).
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
  _FakeBiometricService({required this.available});

  final bool available;

  @override
  Future<bool> authenticate(String localizedReason) async => available;

  @override
  Future<bool> isAvailable() async => available;
}
