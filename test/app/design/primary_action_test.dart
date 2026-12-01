import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app_theme.dart';
import 'package:poultryfarm/app/design/primary_action.dart';
import 'package:poultryfarm/app/design/tokens.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    theme: AppTheme.build(),
    home: Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(body: child),
    ),
  );
}

void main() {
  group('PrimaryAction', () {
    testWidgets('renders the label and the icon, and is at least 52dp tall', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(PrimaryAction(label: 'ثبت', icon: Icons.save, onPressed: () {})),
      );

      expect(find.text('ثبت'), findsOneWidget);
      expect(find.byIcon(Icons.save), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);

      final size = tester.getSize(find.byType(FilledButton));
      expect(size.height, greaterThanOrEqualTo(AppSpacing.targetPrimary));
    });

    testWidgets('tapping calls onPressed when not busy', (tester) async {
      var tapped = false;
      await tester.pumpWidget(
        _wrap(
          PrimaryAction(
            label: 'ثبت',
            icon: Icons.save,
            onPressed: () => tapped = true,
          ),
        ),
      );

      await tester.tap(find.byType(FilledButton));
      expect(tapped, isTrue);
    });

    testWidgets(
      'busy state shows a spinner instead of the icon and disables the button',
      (tester) async {
        var tapped = false;
        await tester.pumpWidget(
          _wrap(
            PrimaryAction(
              label: 'ثبت',
              icon: Icons.save,
              onPressed: () => tapped = true,
              busy: true,
            ),
          ),
        );

        expect(find.byIcon(Icons.save), findsNothing);
        expect(find.byType(CircularProgressIndicator), findsOneWidget);

        final button = tester.widget<FilledButton>(find.byType(FilledButton));
        expect(button.onPressed, isNull);

        await tester.tap(find.byType(FilledButton), warnIfMissed: false);
        expect(tapped, isFalse);
      },
    );
  });
}
