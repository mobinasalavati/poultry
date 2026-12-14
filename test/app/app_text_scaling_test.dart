import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app.dart';
import 'package:poultryfarm/app/app_strings.dart';

void main() {
  testWidgets('system font size changes do not resize app text or dialogs', (
    tester,
  ) async {
    // Stop startup at the platform boundary, before opening a real database.
    const channel = MethodChannel(
      'plugins.it_nomads.com/flutter_secure_storage',
    );
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (_) async => throw PlatformException(code: 'storage-unavailable'),
    );
    addTearDown(() {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      );
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });

    tester.platformDispatcher.textScaleFactorTestValue = 1;
    await tester.pumpWidget(const App());
    await tester.pump();
    await tester.pump();

    final message = find.text(AppStrings.errorStartupFailed);
    expect(message, findsOneWidget);
    final paragraph = tester.renderObject<RenderParagraph>(
      find.descendant(of: message, matching: find.byType(RichText)),
    );
    final initialSize = paragraph.size;

    for (final systemScale in [0.8, 1.5, 2.0]) {
      tester.platformDispatcher.textScaleFactorTestValue = systemScale;
      await tester.pump();

      expect(paragraph.textScaler.scale(16), 16);
      expect(paragraph.size, initialSize);
      expect(Directionality.of(tester.element(message)), TextDirection.rtl);
    }

    final dialog = showDialog<void>(
      context: tester.element(message),
      builder: (_) => const AlertDialog(
        content: TextField(decoration: InputDecoration(labelText: 'آزمون')),
      ),
    );
    await tester.pumpAndSettle();

    final input = tester.state<EditableTextState>(find.byType(EditableText));
    expect(input.renderEditable.textScaler.scale(16), 16);
    expect(tester.takeException(), isNull);

    Navigator.of(tester.element(find.byType(TextField))).pop();
    await tester.pumpAndSettle();
    await dialog;
  });
}
