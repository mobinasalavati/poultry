import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app_strings.dart';
import 'package:poultryfarm/core/security/biometric_service.dart';
import 'package:poultryfarm/core/security/key_store.dart';
import 'package:poultryfarm/core/security/pin_service.dart';
import 'package:poultryfarm/features/authentication/application/auth_controller.dart';
import 'package:poultryfarm/features/authentication/presentation/change_pin_screen.dart';

/// Bounded replacement for `pumpAndSettle()`. `ChangePinScreen` flips
/// `PrimaryAction.busy` true→false around its async work, and `busy: true`
/// renders an indeterminate `CircularProgressIndicator` whose ticker never
/// idles — `pumpAndSettle()` would spin to the timeout. The 500ms elapse is
/// comfortably more than the two real PBKDF2 passes (verify + create) need:
/// `Pbkdf2`'s pure-Dart impl pauses ~50×1ms per pass, and a single
/// `pump(duration)` fires every timer due within the window in one sweep.
Future<void> _flush(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pump();
}

void main() {
  // A real PinService throughout so hashing / digit normalisation is genuinely
  // exercised end to end.
  AuthController buildController(_FakeKeyStore keyStore) => AuthController(
        keyStore: keyStore,
        pinService: PinService(),
        biometricService: _FakeBiometricService(),
      );

  // `PinService` runs a real PBKDF2 that pauses with `Future.delayed(1ms)`;
  // those timers only fire while the fake clock is advanced (inside a
  // `tester.pump(d)`). A bare `configurePin` before the first `pumpWidget`
  // would hang, so it is stepped outside the fake clock with `runAsync`.
  Future<void> seedPin(
    WidgetTester tester,
    AuthController controller,
    String pin,
  ) async {
    await tester.runAsync(() => controller.configurePin(pin));
  }

  Future<String?> readHash(WidgetTester tester, _FakeKeyStore keyStore) async {
    return tester.runAsync<String?>(
      () => keyStore.read(AuthController.pinStorageKey),
    );
  }

  Future<int> pumpChangePin(
    WidgetTester tester,
    AuthController controller, {
    VoidCallback? onChanged,
  }) async {
    var changedCount = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ChangePinScreen(
                    authController: controller,
                    onChanged: () {
                      changedCount++;
                      onChanged?.call();
                    },
                  ),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    return changedCount;
  }

  Future<void> enterFields(
    WidgetTester tester, {
    required String current,
    required String next,
    required String confirm,
  }) async {
    await tester.enterText(
      find.widgetWithText(TextField, AppStrings.changePinCurrentLabel),
      current,
    );
    await tester.enterText(
      find.widgetWithText(TextField, AppStrings.changePinNewLabel),
      next,
    );
    await tester.enterText(
      find.widgetWithText(TextField, AppStrings.changePinConfirmLabel),
      confirm,
    );
  }

  Future<void> tapSubmit(WidgetTester tester) async {
    await tester.tap(
      find.widgetWithText(FilledButton, AppStrings.changePinSubmitAction),
    );
    await _flush(tester);
  }

  testWidgets(
    'correct current PIN + matching valid new PIN changes the stored hash and '
    'pops with onChanged',
    (tester) async {
      final keyStore = _FakeKeyStore();
      final controller = buildController(keyStore);
      await seedPin(tester, controller, '1234');
      final before = await readHash(tester, keyStore);

      var changedCallbacks = 0;
      final changedCount = await pumpChangePin(
        tester,
        controller,
        onChanged: () => changedCallbacks++,
      );
      expect(changedCount, 0);

      await enterFields(
        tester,
        current: '1234',
        next: '5678',
        confirm: '5678',
      );
      await tapSubmit(tester);

      final after = await readHash(tester, keyStore);
      expect(after, isNotNull);
      expect(after, isNot(before));
      expect(changedCallbacks, 1);

      // The busy flow has resolved; let the pop transition + SnackBar slide-in
      // finish (no indeterminate spinner is left ticking, so this settles).
      await tester.pumpAndSettle();
      expect(find.byType(ChangePinScreen), findsNothing);
      expect(find.text(AppStrings.changePinSuccessSnackbar), findsOneWidget);

      // Fire the SnackBar's auto-dismiss timer and finish its slide-out so no
      // timer remains pending at teardown.
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'a wrong current PIN leaves the stored hash untouched and shows an error',
    (tester) async {
      final keyStore = _FakeKeyStore();
      final controller = buildController(keyStore);
      await seedPin(tester, controller, '1234');
      final before = await readHash(tester, keyStore);

      var changedCallbacks = 0;
      await pumpChangePin(
        tester,
        controller,
        onChanged: () => changedCallbacks++,
      );

      await enterFields(
        tester,
        current: '9999',
        next: '5678',
        confirm: '5678',
      );
      await tapSubmit(tester);

      final after = await readHash(tester, keyStore);
      expect(after, before);
      expect(changedCallbacks, 0);
      expect(find.byType(ChangePinScreen), findsOneWidget);
      expect(
        find.text(AppStrings.changePinWrongCurrentError),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'a mismatched confirmation is rejected before any verification or write',
    (tester) async {
      final keyStore = _FakeKeyStore();
      final controller = buildController(keyStore);
      await seedPin(tester, controller, '1234');
      final before = await readHash(tester, keyStore);

      await pumpChangePin(tester, controller);

      await enterFields(
        tester,
        current: '1234',
        next: '5678',
        confirm: '5679',
      );
      await tapSubmit(tester);

      final after = await readHash(tester, keyStore);
      expect(after, before);
      expect(find.byType(ChangePinScreen), findsOneWidget);
      expect(find.text(AppStrings.changePinMismatchError), findsOneWidget);
    },
  );

  testWidgets(
    'a too-short new PIN with a correct current PIN shows an error and leaves '
    'the stored hash untouched',
    (tester) async {
      final keyStore = _FakeKeyStore();
      final controller = buildController(keyStore);
      await seedPin(tester, controller, '1234');
      final before = await readHash(tester, keyStore);

      await pumpChangePin(tester, controller);

      await enterFields(
        tester,
        current: '1234',
        next: '12',
        confirm: '12',
      );
      await tapSubmit(tester);

      final after = await readHash(tester, keyStore);
      expect(after, before);
      expect(find.byType(ChangePinScreen), findsOneWidget);
      expect(find.text(AppStrings.changePinTooShortError), findsOneWidget);
    },
  );
}

/// Map-backed [SecureKeyStore], matching the private fake used across the
/// authentication and startup tests.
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
