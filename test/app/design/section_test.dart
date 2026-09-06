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

    testWidgets('draws no card/elevated surface (flat)', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const Section(title: 'عنوان', children: [Text('محتوا')]),
        ),
      );

      expect(find.byType(Card), findsNothing);
    });
  });
}
