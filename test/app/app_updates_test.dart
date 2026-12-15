import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app.dart';
import 'package:poultryfarm/app/app_strings.dart';
import 'package:poultryfarm/app/app_update_banner.dart';
import 'package:poultryfarm/app/app_updates.dart';

void main() {
  testWidgets('unlicensed or failed startup keeps updater disabled', (
    tester,
  ) async {
    const updates = MethodChannel('ir.joojeh/app_updates');
    const storage = MethodChannel(
      'plugins.it_nomads.com/flutter_secure_storage',
    );
    final configuredUrls = <String?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(updates, (
      call,
    ) async {
      if (call.method == 'configure') {
        configuredUrls.add((call.arguments as Map)['manifestUrl'] as String?);
      }
      return {'state': 'disabled'};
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
    expect(configuredUrls, ['']);
    expect(find.text(AppStrings.updateReadyBanner), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'enabling updates after license activation preserves open route and offers install',
    (tester) async {
      const updates = MethodChannel('ir.joojeh/app_updates');
      var ready = false;
      var installs = 0;
      final configuredUrls = <String?>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(updates, (
        call,
      ) async {
        if (call.method == 'configure') {
          final url = (call.arguments as Map)['manifestUrl'] as String?;
          configuredUrls.add(url);
          if (url == null || url.isEmpty) {
            return {'state': 'disabled'};
          }
        }
        if (call.method == 'install') {
          installs++;
          return 'permissionRequired';
        }
        return {'state': ready ? 'ready' : 'waiting', 'versionName': '1.0.1'};
      });
      addTearDown(() {
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          updates,
          null,
        );
      });

      Widget buildApp({required bool enabled}) => AppUpdates(
        enabled: enabled,
        child: MaterialApp(
          builder: (context, child) =>
              AppUpdateBanner(child: child ?? const SizedBox.shrink()),
          home: const Scaffold(body: Text('خانه')),
        ),
      );

      await tester.pumpWidget(buildApp(enabled: false));
      await tester.pumpAndSettle();
      expect(configuredUrls, ['']);
      expect(find.text(AppStrings.updateReadyBanner), findsNothing);

      final navigation = Navigator.of(tester.element(find.text('خانه')))
          .push<void>(
            MaterialPageRoute(
              builder: (_) => const Scaffold(body: Text('مسیر باز کاربر')),
            ),
          );
      await tester.pumpAndSettle();

      ready = true;
      await tester.pumpWidget(buildApp(enabled: true));
      await tester.pumpAndSettle();
      expect(configuredUrls, ['', 'https://10.88.162.42/latest.json']);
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
