import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app_theme.dart';
import 'package:poultryfarm/app/design/empty_state.dart';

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
  group('EmptyState', () {
    testWidgets('renders the message and the action label', (tester) async {
      await tester.pumpWidget(
        _wrap(
          EmptyState(
            message: 'هنوز دوره‌ای ثبت نشده است.',
            actionLabel: 'ایجاد دوره جدید',
            onAction: () {},
          ),
        ),
      );

      expect(find.text('هنوز دوره‌ای ثبت نشده است.'), findsOneWidget);
      expect(find.text('ایجاد دوره جدید'), findsOneWidget);
    });

    testWidgets('tapping the action calls onAction', (tester) async {
      var tapped = false;
      await tester.pumpWidget(
        _wrap(
          EmptyState(
            message: 'پیام',
            actionLabel: 'اقدام',
            onAction: () => tapped = true,
          ),
        ),
      );

      await tester.tap(find.text('اقدام'));
      await tester.pump();

      expect(tapped, isTrue);
    });
  });
}
