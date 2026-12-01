import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app_strings.dart';
import 'package:poultryfarm/app/app_theme.dart';
import 'package:poultryfarm/core/security/pin_service.dart';
import 'package:poultryfarm/features/authentication/application/auth_controller.dart';
import 'package:poultryfarm/features/authentication/presentation/lock_screen.dart';

import '../../../support/fakes.dart';
import '../../../support/ui_preview.dart';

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
    FakeKeyStore? keyStore,
    bool biometricAvailable = false,
    bool biometricSucceeds = false,
  }) {
    return AuthController(
      keyStore: keyStore ?? FakeKeyStore(),
      pinService: PinService(),
      biometricService: FakeBiometricService(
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

  testWidgets('unlock welcome panel renders with secure PIN input', (
    tester,
  ) async {
    await pumpUiPreview(
      tester,
      LockScreen(
        authController: buildController(),
        biometricEnabled: false,
        onUnlocked: () {},
      ),
      'unlock',
    );
    expect(find.text(AppStrings.lockWelcome), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField)).obscureText,
      isTrue,
    );
  });

  testWidgets(
    'unlock panel stays usable on a narrow screen with the keyboard open',
    (tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.build(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(1.5)),
            child: Directionality(
              textDirection: TextDirection.rtl,
              child: child!,
            ),
          ),
          home: LockScreen(
            authController: buildController(),
            biometricEnabled: false,
            onUnlocked: () {},
          ),
        ),
      );
      await tester.pump();
      expect(find.text(AppStrings.lockWelcome), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).obscureText,
        isTrue,
      );
      tester.view.viewInsets = const FakeViewPadding(bottom: 260);
      await tester.pump();
      final submit = find.widgetWithText(
        FilledButton,
        AppStrings.lockSubmitAction,
      );
      await tester.ensureVisible(submit);
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(tester.getRect(submit).bottom, lessThanOrEqualTo(480));
    },
  );

  testWidgets('correct PIN submission calls onUnlocked exactly once', (
    tester,
  ) async {
    final keyStore = FakeKeyStore();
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

  testWidgets('a wrong PIN shows the Persian error and does not unlock', (
    tester,
  ) async {
    final keyStore = FakeKeyStore();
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

  testWidgets('a Persian-digit PIN unlocks when the stored PIN is 1234', (
    tester,
  ) async {
    final keyStore = FakeKeyStore();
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
      final keyStore = FakeKeyStore();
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

  testWidgets('after 5 wrong submissions the action is disabled with a wait message, then '
      're-enables', (tester) async {
    final keyStore = FakeKeyStore();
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
  });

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

      final withStoredPin = buildController(keyStore: FakeKeyStore());
      await configurePin(tester, withStoredPin, '1234');
      final wrongPinMessage = await errorMessageFor(withStoredPin);

      // Empty key store: unlockWithPin returns false, same as a wrong PIN.
      final withoutStoredPin = buildController(keyStore: FakeKeyStore());
      final noPinMessage = await errorMessageFor(withoutStoredPin);

      expect(wrongPinMessage, AppStrings.lockWrongPinError);
      expect(noPinMessage, AppStrings.lockWrongPinError);
      expect(wrongPinMessage, noPinMessage);
    },
  );
}
