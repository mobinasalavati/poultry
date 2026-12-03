import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app_strings.dart';
import 'package:poultryfarm/core/backup/backup_crypto.dart';
import 'package:poultryfarm/core/backup/backup_service.dart';
import 'package:poultryfarm/features/backup/application/backup_controller.dart';
import 'package:poultryfarm/features/backup/presentation/backup_screen.dart';

/// A fake `.pfbackup` pick result wrapping bytes already in memory.
///
/// `PlatformFile` (from `file_picker_platform_interface`) is an abstract
/// `base class` with no usable constructor in the installed version, so a
/// concrete subclass is required for tests. `BackupScreen` only ever calls
/// `readAsBytes()` on the picked file — the other members are never invoked,
/// so they're stubbed out (their return types are inferred from the
/// overridden getters/methods, avoiding a direct `cross_file` import).
final class _FakePlatformFile extends PlatformFile {
  _FakePlatformFile({required this.name, required this.bytes});

  final Uint8List bytes;

  @override
  final String name;

  @override
  get uri => throw UnimplementedError('unused by BackupScreen');

  @override
  get xFile => throw UnimplementedError('unused by BackupScreen');

  @override
  length() async => bytes.length;

  @override
  lengthSync() => bytes.length;

  @override
  readAsBytes() async => bytes;

  @override
  readAsByteStream() => Stream.value(bytes);
}

/// The password used to produce the "real" encrypted bytes in tests 3-6 —
/// mirrors `test/core/backup/backup_service_test.dart`'s pattern of running
/// real `BackupCrypto` rather than a mock.
const _knownPassword = 'a-known-test-password';

/// Advances the test's fake clock and drains pending microtasks/timers —
/// enough for a real `BackupCrypto` operation to finish.
///
/// Two things rule out simpler alternatives here:
/// - `Pbkdf2`'s real (pure-Dart) implementation pauses every 2000 iterations
///   with `await Future.delayed(Duration(milliseconds: 1))` so it doesn't
///   block the UI thread; under `flutter test`'s fake clock, a bare
///   `pump()` (zero elapsed time) never lets that timer fire, so the
///   `inspect`/`restore` call it's part of would hang forever without an
///   explicit `pump(duration)`. One 200ms elapse is comfortably more than
///   the ~50ms (50 pauses x 1ms) the loop needs, and `FakeAsync`-style clock
///   advances fire every timer due within the window in one pass, so a
///   single call is enough — it doesn't need to be split into many steps.
/// - `BackupScreen` keeps its restore/export busy flag set for the *entire*
///   multi-dialog flow (see `_handleRestore`), which renders an
///   indeterminate `CircularProgressIndicator` the whole time. That rules
///   out `pumpAndSettle()` (it would spin until it times out, since the
///   spinner's ticker never stops on its own) — but it's also a reason to
///   keep this to one bounded elapse rather than many: pumping a large
///   virtual-time jump in a long loop while a dialog's exit transition is
///   still in flight was observed to crash with "A TextEditingController
///   was used after being disposed" (harness artifact of over-pumping,
///   reproduced while iterating on this test — not a reason to suspect
///   `_promptForText` itself, which disposes its controller in the
///   ordinary, correct place).
Future<void> _flush(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 200));
  await tester.pump();
}

/// Produces real encrypted bytes via [service] *before* any widget has been
/// pumped.
///
/// A plain `await service.exportBackup(...)` here would deadlock: it needs
/// the same fake-clock advance [_flush] relies on, but nothing can call
/// `tester.pump(duration)` until the test body reaches that line — and it
/// can't reach that line while stuck awaiting this call. `runAsync` steps
/// outside the fake clock so the real `Future.delayed` pauses inside really
/// fire, breaking the deadlock. (Once a dialog-driven `inspect`/`restore`
/// call is in flight instead — kicked off via `tester.tap()`, which returns
/// immediately without awaiting the handler — the test body *is* free to
/// call `pump(duration)` in a loop, which is what [_flush] does.)
Future<Uint8List> _prepareBytes(
  WidgetTester tester,
  BackupService service, {
  required String password,
}) async {
  final bytes = await tester.runAsync(
    () => service.exportBackup(password: password),
  );
  return bytes!;
}

void main() {
  testWidgets('export is blocked when the two password fields differ', (
    tester,
  ) async {
    var exportCalled = false;
    final controller = BackupController(
      service: BackupService(
        crypto: BackupCrypto(),
        exportData: () async {
          exportCalled = true;
          return <String, Object?>{
            'appProfiles': <Object?>[],
            'flockSales': <Object?>[],
            'counterparties': <Object?>[],
            'settlements': <Object?>[],
            'settlementAllocations': <Object?>[],
            'farms': <Object?>[],
            'flocks': <Object?>[],
          };
        },
        replaceData: (_) async {},
        verifyPin: (_) async => true,
      ),
    );

    await tester.pumpWidget(
      MaterialApp(home: BackupScreen(controller: controller)),
    );

    await tester.enterText(
      find.widgetWithText(TextField, AppStrings.backupPasswordLabel),
      'password-one',
    );
    await tester.enterText(
      find.widgetWithText(TextField, AppStrings.backupPasswordConfirmLabel),
      'password-two',
    );
    await tester.tap(find.text(AppStrings.backupExportAction));
    await _flush(tester);

    expect(find.text(AppStrings.backupPasswordMismatchError), findsOneWidget);
    expect(exportCalled, isFalse);
  });

  testWidgets(
    'export is blocked when the password is shorter than 8 characters',
    (tester) async {
      var exportCalled = false;
      final controller = BackupController(
        service: BackupService(
          crypto: BackupCrypto(),
          exportData: () async {
            exportCalled = true;
            return <String, Object?>{
              'appProfiles': <Object?>[],
              'flockSales': <Object?>[],
              'counterparties': <Object?>[],
              'settlements': <Object?>[],
              'settlementAllocations': <Object?>[],
              'farms': <Object?>[],
              'flocks': <Object?>[],
            };
          },
          replaceData: (_) async {},
          verifyPin: (_) async => true,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(home: BackupScreen(controller: controller)),
      );

      await tester.enterText(
        find.widgetWithText(TextField, AppStrings.backupPasswordLabel),
        'short1',
      );
      await tester.enterText(
        find.widgetWithText(TextField, AppStrings.backupPasswordConfirmLabel),
        'short1',
      );
      await tester.tap(find.text(AppStrings.backupExportAction));
      await _flush(tester);

      expect(find.text(AppStrings.backupPasswordTooShortError), findsOneWidget);
      expect(find.textContaining('at least 8 characters'), findsNothing);
      expect(exportCalled, isFalse);
    },
  );

  testWidgets('restore shows the summary before asking for the PIN', (
    tester,
  ) async {
    final service = BackupService(
      crypto: BackupCrypto(),
      exportData: () async => <String, Object?>{
        'appProfiles': <Object?>[],
        'flockSales': <Object?>[],
        'counterparties': <Object?>[],
        'settlements': <Object?>[],
        'settlementAllocations': <Object?>[],
        'farms': <Object?>[
          <String, Object?>{'id': 'farm-1'},
        ],
        'flocks': <Object?>[
          <String, Object?>{'farmId': 'farm-1', 'status': 'active'},
        ],
      },
      replaceData: (_) async {},
      verifyPin: (_) async => true,
    );
    final bytes = await _prepareBytes(
      tester,
      service,
      password: _knownPassword,
    );
    final controller = BackupController(service: service);

    await tester.pumpWidget(
      MaterialApp(
        home: BackupScreen(
          controller: controller,
          pickFile: ({required FileType type}) async {
            return _FakePlatformFile(name: 'test.pfbackup', bytes: bytes);
          },
        ),
      ),
    );

    await tester.tap(find.text(AppStrings.backupPickFileAction));
    await _flush(tester);

    expect(
      find.text(AppStrings.backupRestorePasswordDialogTitle),
      findsOneWidget,
    );
    await tester.enterText(find.byType(TextField).last, _knownPassword);
    await tester.tap(find.text(AppStrings.backupDialogConfirmAction));
    await _flush(tester);

    expect(find.text(AppStrings.backupRestoreSummaryTitle), findsOneWidget);
    expect(find.text(AppStrings.backupRestorePinDialogTitle), findsNothing);

    // Clean shutdown: dismiss the summary so the flow (and its busy spinner)
    // resolves before the test ends, rather than leaving a dialog open.
    await tester.tap(find.text(AppStrings.backupRestoreCancelAction));
    await _flush(tester);
  });

  testWidgets(
    'restore does NOT call restore(...) if the summary is dismissed',
    (tester) async {
      var restoreCalled = false;
      final service = BackupService(
        crypto: BackupCrypto(),
        exportData: () async => <String, Object?>{
          'appProfiles': <Object?>[],
          'flockSales': <Object?>[],
          'counterparties': <Object?>[],
          'settlements': <Object?>[],
          'settlementAllocations': <Object?>[],
          'farms': <Object?>[
            <String, Object?>{'id': 'farm-1'},
          ],
          'flocks': <Object?>[
            <String, Object?>{'farmId': 'farm-1', 'status': 'active'},
          ],
        },
        replaceData: (_) async {
          restoreCalled = true;
        },
        verifyPin: (_) async => true,
      );
      final bytes = await _prepareBytes(
        tester,
        service,
        password: _knownPassword,
      );
      final controller = BackupController(service: service);

      await tester.pumpWidget(
        MaterialApp(
          home: BackupScreen(
            controller: controller,
            pickFile: ({required FileType type}) async {
              return _FakePlatformFile(name: 'test.pfbackup', bytes: bytes);
            },
          ),
        ),
      );

      await tester.tap(find.text(AppStrings.backupPickFileAction));
      await _flush(tester);
      await tester.enterText(find.byType(TextField).last, _knownPassword);
      await tester.tap(find.text(AppStrings.backupDialogConfirmAction));
      await _flush(tester);

      expect(find.text(AppStrings.backupRestoreSummaryTitle), findsOneWidget);

      await tester.tap(find.text(AppStrings.backupRestoreCancelAction));
      await _flush(tester);

      expect(restoreCalled, isFalse);
      expect(find.text(AppStrings.backupRestorePinDialogTitle), findsNothing);
    },
  );

  testWidgets('a wrong PIN shows a Persian message and writes nothing', (
    tester,
  ) async {
    var replaceCalled = false;
    final service = BackupService(
      crypto: BackupCrypto(),
      exportData: () async => <String, Object?>{
        'appProfiles': <Object?>[],
        'flockSales': <Object?>[],
        'counterparties': <Object?>[],
        'settlements': <Object?>[],
        'settlementAllocations': <Object?>[],
        'farms': <Object?>[
          <String, Object?>{'id': 'farm-1'},
        ],
        'flocks': <Object?>[
          <String, Object?>{'farmId': 'farm-1', 'status': 'active'},
        ],
      },
      replaceData: (_) async {
        replaceCalled = true;
      },
      verifyPin: (_) async => false,
    );
    final bytes = await _prepareBytes(
      tester,
      service,
      password: _knownPassword,
    );
    final controller = BackupController(service: service);

    await tester.pumpWidget(
      MaterialApp(
        home: BackupScreen(
          controller: controller,
          pickFile: ({required FileType type}) async {
            return _FakePlatformFile(name: 'test.pfbackup', bytes: bytes);
          },
        ),
      ),
    );

    await tester.tap(find.text(AppStrings.backupPickFileAction));
    await _flush(tester);
    await tester.enterText(find.byType(TextField).last, _knownPassword);
    await tester.tap(find.text(AppStrings.backupDialogConfirmAction));
    await _flush(tester);

    await tester.tap(find.text(AppStrings.backupRestoreConfirmAction));
    await _flush(tester);

    expect(find.text(AppStrings.backupRestorePinDialogTitle), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, '1234');
    await tester.tap(find.text(AppStrings.backupDialogConfirmAction));
    await _flush(tester);

    expect(find.text(AppStrings.backupErrorWrongPin), findsOneWidget);
    expect(replaceCalled, isFalse);

    // Flush the SnackBar's pending auto-dismiss timer(s) so none remain
    // active when the test tears down. Safe now: the busy flow has resolved,
    // so no indeterminate spinner is left ticking.
    await tester.pumpAndSettle();
  });

  testWidgets(
    'a BackupRestoreException renders a Persian message, never English',
    (tester) async {
      final service = BackupService(
        crypto: BackupCrypto(),
        exportData: () async => <String, Object?>{
          'appProfiles': <Object?>[],
          'flockSales': <Object?>[],
          'counterparties': <Object?>[],
          'settlements': <Object?>[],
          'settlementAllocations': <Object?>[],
          'farms': <Object?>[
            <String, Object?>{'id': 'farm-1'},
          ],
          'flocks': <Object?>[
            <String, Object?>{'farmId': 'farm-1', 'status': 'active'},
          ],
        },
        replaceData: (_) async {},
        verifyPin: (_) async => true,
      );
      final bytes = await _prepareBytes(
        tester,
        service,
        password: _knownPassword,
      );
      final controller = BackupController(service: service);

      await tester.pumpWidget(
        MaterialApp(
          home: BackupScreen(
            controller: controller,
            pickFile: ({required FileType type}) async {
              return _FakePlatformFile(name: 'test.pfbackup', bytes: bytes);
            },
          ),
        ),
      );

      await tester.tap(find.text(AppStrings.backupPickFileAction));
      await _flush(tester);
      // Wrong password: `_decode`'s catch-all wraps the decrypt failure as
      // `BackupRestoreException('Unable to read backup: ...')`.
      await tester.enterText(find.byType(TextField).last, 'the-wrong-password');
      await tester.tap(find.text(AppStrings.backupDialogConfirmAction));
      await _flush(tester);

      expect(
        find.text(AppStrings.backupErrorUnreadableOrWrongPassword),
        findsOneWidget,
      );
      for (final englishFragment in const [
        'Unable to read backup',
        'Invalid backup document',
        'Backup flock data is invalid',
        'more than one active flock',
        'Current PIN verification failed',
      ]) {
        expect(find.textContaining(englishFragment), findsNothing);
      }

      // Flush the SnackBar's pending auto-dismiss timer(s) so none remain
      // active when the test tears down.
      await tester.pumpAndSettle();
    },
  );
}
