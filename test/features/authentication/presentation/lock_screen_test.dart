import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app_strings.dart';
import 'package:poultryfarm/core/security/biometric_service.dart';
import 'package:poultryfarm/core/security/key_store.dart';
import 'package:poultryfarm/core/security/pin_service.dart';
import 'package:poultryfarm/features/authentication/application/auth_controller.dart';
import 'package:poultryfarm/features/authentication/presentation/lock_screen.dart';

/// Bounded replacement for `pumpAndSettle()` after an async submit/biometric
/// action. `LockScreen` flips `PrimaryAction.busy` true→false around its async
/// `unlock`, and `busy: true` renders an indeterminate
/// `CircularProgressIndicator` whose ticker never idles — `pumpAndSettle()`
/// would spin to the 10-minute timeout. Mirrors the idiom in
/// `test/features/backup/presentation/backup_screen_test.dart`.
Future<void> _flush(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 200));
  await tester.pump();
}

void main() {
  // A real PinService is used throughout so Persian/Arabic digit normalisation
  // is genuinely exercised end to end (case 3).
  AuthController buildController({
    _FakeKeyStore? keyStore,
    bool biometricAvailable = false,
    bool biometricSucceeds = false,
  }) {
    return AuthController(
      keyStore: keyStore ?? _FakeKeyStore(),
      pinService: PinService(),
      biometricService: _FakeBiometricService(
        available: biometricAvailable,
        authenticateSucceeds: biometricSucceeds,
      ),
    );
  }

  // `PinService` runs a real PBKDF2 whose pure-Dart implementation pauses with
  // `await Future.delayed(1ms)` every 2000 iterations. Those timers only fire
  // while the fake clock is being advanced — i.e. inside a `tester.pump(d)`.
  // A bare `await controller.configurePin(...)` before the first `pumpWidget`
  // (or otherwise outside a pump) therefore hangs forever. `tester.runAsync`
  // steps outside the fake clock so the real delays fire, exactly as
  // `test/features/backup/presentation/backup_screen_test.dart` does for its
  // pre-pump crypto setup.
  Future<void> configurePin(
    WidgetTester tester,
    AuthController controller,
    String pin,
  ) async {
    await tester.runAsync(() => controller.configurePin(pin));
  }

  Future<void> pumpLockScreen(
    WidgetTester tester, {
    required AuthController authController,
    required bool biometricEnabled,
    required VoidCallback onUnlocked,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        home: LockScreen(
          authController: authController,
          biometricEnabled: biometricEnabled,
          onUnlocked: onUnlocked,
        ),
      ),
    );
  }

  Future<void> submitPin(WidgetTester tester, String pin) async {
    await tester.enterText(find.byType(TextField), pin);
    await tester.tap(
      find.widgetWithText(FilledButton, AppStrings.lockSubmitAction),
    );
    // NOT pumpAndSettle: `PrimaryAction(busy: true)` renders an indeterminate
    // `CircularProgressIndicator` whose ticker never idles while `_busy` is set
    // around the async unlock, so pumpAndSettle would spin to the timeout.
    await _flush(tester);
  }

  bool submitEnabled(WidgetTester tester) {
    return tester.widget<FilledButton>(find.byType(FilledButton)).onPressed !=
        null;
  }

  testWidgets('correct PIN submission calls onUnlocked exactly once',
      (tester) async {
    final keyStore = _FakeKeyStore();
    final controller = buildController(keyStore: keyStore);
    await configurePin(tester, controller, '1234');

    var unlockCount = 0;
    await pumpLockScreen(
      tester,
      authController: controller,
      biometricEnabled: false,
      onUnlocked: () => unlockCount++,
    );

    await submitPin(tester, '1234');
    expect(unlockCount, 1);

    // A subsequent pump must not fire the callback again.
    await _flush(tester);
    expect(unlockCount, 1);
  });

  testWidgets('a wrong PIN shows the Persian error and does not unlock',
      (tester) async {
    final keyStore = _FakeKeyStore();
    final controller = buildController(keyStore: keyStore);
    await configurePin(tester, controller, '1234');

    var unlockCount = 0;
    await pumpLockScreen(
      tester,
      authController: controller,
      biometricEnabled: false,
      onUnlocked: () => unlockCount++,
    );

    await submitPin(tester, '9999');

    expect(find.text(AppStrings.lockWrongPinError), findsOneWidget);
    expect(unlockCount, 0);
  });

  testWidgets('a Persian-digit PIN unlocks when the stored PIN is 1234',
      (tester) async {
    final keyStore = _FakeKeyStore();
    final controller = buildController(keyStore: keyStore);
    await configurePin(tester, controller, '1234');

    var unlockCount = 0;
    await pumpLockScreen(
      tester,
      authController: controller,
      biometricEnabled: false,
      onUnlocked: () => unlockCount++,
    );

    // Persian-Indic digits for 1234; PinService normalises them.
    await submitPin(tester, '۱۲۳۴');

    expect(unlockCount, 1);
  });

  testWidgets(
    'with biometricEnabled and a succeeding fake, onUnlocked fires with no PIN '
    'entry',
    (tester) async {
      final controller = buildController(
        biometricAvailable: true,
        biometricSucceeds: true,
      );

      var unlockCount = 0;
      await pumpLockScreen(
        tester,
        authController: controller,
        biometricEnabled: true,
        onUnlocked: () => unlockCount++,
      );

      // The post-frame `_attemptBiometric` toggles `_busy` (indeterminate
      // spinner), so pumpAndSettle would hang. Run the post-frame callback,
      // let its async result resolve, then a settle frame.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump();

      expect(unlockCount, 1);
    },
  );

  testWidgets(
    'with biometricEnabled and a failing fake, the PIN field still unlocks',
    (tester) async {
      final keyStore = _FakeKeyStore();
      final controller = buildController(
        keyStore: keyStore,
        biometricAvailable: true,
        biometricSucceeds: false,
      );
      await configurePin(tester, controller, '1234');

      var unlockCount = 0;
      await pumpLockScreen(
        tester,
        authController: controller,
        biometricEnabled: true,
        onUnlocked: () => unlockCount++,
      );
      // Post-frame biometric attempt toggles `_busy`; bounded flush, not
      // pumpAndSettle.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump();

      // Biometrics failed silently; the PIN path stays available.
      expect(unlockCount, 0);
      expect(
        find.widgetWithText(FilledButton, AppStrings.lockSubmitAction),
        findsOneWidget,
      );
      expect(submitEnabled(tester), isTrue);

      await submitPin(tester, '1234');
      expect(unlockCount, 1);
    },
  );

  testWidgets(
    'after 5 wrong submissions the action is disabled with a wait message, then '
    're-enables',
    (tester) async {
      final keyStore = _FakeKeyStore();
      final controller = buildController(keyStore: keyStore);
      await configurePin(tester, controller, '1234');

      var unlockCount = 0;
      await pumpLockScreen(
        tester,
        authController: controller,
        biometricEnabled: false,
        onUnlocked: () => unlockCount++,
      );

      // First four failures leave the action usable.
      for (var i = 0; i < 4; i++) {
        await submitPin(tester, '9999');
        expect(submitEnabled(tester), isTrue);
      }

      // Fifth failure: enter + tap, then let the async verify resolve without
      // advancing a full lockout second (the widget starts a real
      // Timer.periodic here).
      await tester.enterText(find.byType(TextField), '9999');
      await tester.tap(
        find.widgetWithText(FilledButton, AppStrings.lockSubmitAction),
      );
      await tester.pump(const Duration(milliseconds: 500));

      expect(
        find.textContaining(AppStrings.lockRateLimitedMessagePrefix),
        findsOneWidget,
      );
      expect(submitEnabled(tester), isFalse);
      expect(unlockCount, 0);

      // Elapse the full 30s lockout; the periodic timer cancels itself, so no
      // pending-timer error at test end.
      await tester.pump(const Duration(seconds: 30));
      expect(submitEnabled(tester), isTrue);
      expect(
        find.textContaining(AppStrings.lockRateLimitedMessagePrefix),
        findsNothing,
      );
    },
  );

  testWidgets(
    'the message for a wrong PIN and for no stored PIN are identical',
    (tester) async {
      Future<String> errorMessageFor(AuthController controller) async {
        var unlockCount = 0;
        await pumpLockScreen(
          tester,
          authController: controller,
          biometricEnabled: false,
          onUnlocked: () => unlockCount++,
        );
        await submitPin(tester, '9999');
        expect(unlockCount, 0);
        return tester
            .widget<Text>(find.text(AppStrings.lockWrongPinError))
            .data!;
      }

      final withStoredPin = buildController(keyStore: _FakeKeyStore());
      await configurePin(tester, withStoredPin, '1234');
      final wrongPinMessage = await errorMessageFor(withStoredPin);

      // Empty key store: unlockWithPin returns false, same as a wrong PIN.
      final withoutStoredPin = buildController(keyStore: _FakeKeyStore());
      final noPinMessage = await errorMessageFor(withoutStoredPin);

      expect(wrongPinMessage, AppStrings.lockWrongPinError);
      expect(noPinMessage, AppStrings.lockWrongPinError);
      expect(wrongPinMessage, noPinMessage);
    },
  );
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

/// Mirrors the extended fake in `test/app/app_startup_test.dart`:
/// [isAvailable] returns [available]; [authenticate] returns
/// `available && authenticateSucceeds`.
final class _FakeBiometricService implements BiometricService {
  _FakeBiometricService({
    required this.available,
    this.authenticateSucceeds = false,
  });

  final bool available;
  final bool authenticateSucceeds;

  @override
  Future<bool> authenticate(String localizedReason) async =>
      available && authenticateSucceeds;

  @override
  Future<bool> isAvailable() async => available;
}
