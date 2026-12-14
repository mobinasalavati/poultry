import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app.dart';
import 'package:poultryfarm/app/app_strings.dart';

void main() {
  testWidgets(
    'a completed background update preserves the open route and offers install',
    (tester) async {
      const updates = MethodChannel('ir.joojeh/app_updates');
      const storage = MethodChannel(
        'plugins.it_nomads.com/flutter_secure_storage',
      );
      var ready = false;
      var installs = 0;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(updates, (
        call,
      ) async {
        if (call.method == 'install') {
          installs++;
          return 'permissionRequired';
        }
        return {'state': ready ? 'ready' : 'waiting', 'versionName': '1.0.1'};
      });
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        storage,
        (_) async => throw PlatformException(code: 'unavailable'),
      );
      addTearDown(() {
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          updates,
          null,
        );
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          storage,
          null,
        );
      });
      await tester.pumpWidget(const App());
      await tester.pumpAndSettle();
      final navigation =
          Navigator.of(tester.element(find.text(AppStrings.errorStartupFailed)))
              .push<void>(
                MaterialPageRoute(
                  builder: (_) => const Scaffold(body: Text('مسیر باز کاربر')),
                ),
              );
      await tester.pumpAndSettle();
      ready = true;
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(find.text('مسیر باز کاربر'), findsOneWidget);
      expect(find.text(AppStrings.updateReadyBanner), findsOneWidget);
      await tester.tap(find.text(AppStrings.updateInstall));
      await tester.pumpAndSettle();
      expect(installs, 1);
      expect(find.text(AppStrings.updatePermissionRequired), findsOneWidget);
      expect(tester.takeException(), isNull);
      Navigator.of(tester.element(find.text('مسیر باز کاربر'))).pop();
      await tester.pumpAndSettle();
      await navigation;
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
