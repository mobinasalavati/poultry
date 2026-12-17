import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app_strings.dart';
import 'package:poultryfarm/app/app_update_prompt.dart';
import 'package:poultryfarm/app/app_updates.dart';

void main() {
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
