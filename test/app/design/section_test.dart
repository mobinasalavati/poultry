import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/design/section.dart';

Widget _wrap(Widget child) {
  return Directionality(
    textDirection: TextDirection.rtl,
    child: Material(child: child),
  );
}

void main() {
  group('Section', () {
    testWidgets('renders the title and children in order', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const Section(
            title: 'خلاصه مالی',
            children: [Text('ردیف یک'), Text('ردیف دو')],
          ),
        ),
      );

      expect(find.text('خلاصه مالی'), findsOneWidget);
      expect(find.text('ردیف یک'), findsOneWidget);
      expect(find.text('ردیف دو'), findsOneWidget);

      final titleY = tester.getTopLeft(find.text('خلاصه مالی')).dy;
      final firstChildY = tester.getTopLeft(find.text('ردیف یک')).dy;
      final secondChildY = tester.getTopLeft(find.text('ردیف دو')).dy;
      expect(titleY, lessThan(firstChildY));
      expect(firstChildY, lessThan(secondChildY));
    });

    testWidgets('keeps content inset within the group surface', (tester) async {
      await tester.pumpWidget(
        _wrap(const Section(title: 'عنوان', children: [Text('محتوا')])),
      );

      final group = tester.getRect(find.byType(Section));
      final content = tester.getRect(find.text('محتوا'));
      expect(content.left - group.left, greaterThanOrEqualTo(16));
      expect(group.right - content.right, greaterThanOrEqualTo(16));
    });

    testWidgets('keeps the title above the last child', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const Section(
            title: 'عنوان',
            children: [Text('ردیف یک'), Text('ردیف دو')],
          ),
        ),
      );

      final lastChildY = tester.getBottomLeft(find.text('ردیف دو')).dy;
      expect(
        lastChildY,
        greaterThan(tester.getBottomLeft(find.text('عنوان')).dy),
      );
    });
  });
}
