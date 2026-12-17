import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app_strings.dart';
import 'package:poultryfarm/app/app_update_prompt.dart';
import 'package:poultryfarm/app/app_updates.dart';

void main() {
  licenseUnknownTests();
  const channel = MethodChannel('ir.joojeh/app_updates');

  Widget buildApp() => AppUpdates(
    child: MaterialApp(
      home: const AppUpdatePrompt(child: Scaffold(body: Text('خانه'))),
    ),
  );

  void mockUpdates(WidgetTester tester, {required List<String> calls}) {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      calls.add(call.method);
      if (call.method == 'install') return 'installerOpened';
      return {'state': 'ready', 'versionName': '1.0.3'};
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      ),
    );
  }

  testWidgets('ready update asks once; confirming opens the installer', (
    tester,
  ) async {
    final calls = <String>[];
    mockUpdates(tester, calls: calls);

    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.updatePromptTitle), findsOneWidget);
    expect(find.textContaining('1.0.3'), findsOneWidget);

    await tester.tap(find.text(AppStrings.updateInstall));
    await tester.pumpAndSettle();
    expect(calls, contains('install'));
    expect(find.text(AppStrings.updatePromptTitle), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('"later" dismisses without installing and does not nag again', (
    tester,
  ) async {
    final calls = <String>[];
    mockUpdates(tester, calls: calls);

    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.updatePromptLater));
    await tester.pumpAndSettle();
    expect(calls, isNot(contains('install')));

    // Status polling keeps reporting the same ready version.
    await tester.pump(const Duration(seconds: 7));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.updatePromptTitle), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}

// Regression: before the license is known (cold start, session still opening)
// the updater must neither configure nor disable itself. Disabling clears the
// downloaded update, so every launch used to throw it away.
void licenseUnknownTests() {
  const channel = MethodChannel('ir.joojeh/app_updates');

  testWidgets('unknown license never touches the updater until decided', (
    tester,
  ) async {
    final configured = <String?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      if (call.method == 'configure') {
        configured.add((call.arguments as Map)['manifestUrl'] as String?);
      }
      return {'state': 'ready', 'versionName': '1.0.3'};
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      ),
    );

    Widget build(bool? enabled) => AppUpdates(
      enabled: enabled,
      child: const MaterialApp(home: Scaffold(body: Text('خانه'))),
    );

    await tester.pumpWidget(build(null));
    await tester.pumpAndSettle();
    expect(configured, isEmpty);

    await tester.pumpWidget(build(true));
    await tester.pumpAndSettle();
    expect(configured, ['https://10.88.162.42/latest.json']);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
