import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app.dart';
import 'package:poultryfarm/app/app_strings.dart';

void main() {
  testWidgets(
    'StartupError shows the Persian message and never leaks the raw exception',
    (tester) async {
      final error = StateError('boom at SECRET-PATH-TOKEN/database.sqlite');

      await tester.pumpWidget(
        MaterialApp(home: StartupError(error: error)),
      );

      expect(find.text(AppStrings.errorStartupFailed), findsOneWidget);
      expect(find.text(AppStrings.errorStartupHint), findsOneWidget);
      expect(find.textContaining('SECRET-PATH-TOKEN'), findsNothing);
    },
  );
}
