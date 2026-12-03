import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/design/section.dart';

Widget _wrap(Widget child) => Directionality(
  textDirection: TextDirection.rtl,
  child: Material(child: child),
);

void main() {
  testWidgets('a Section without onTitleTap renders as before', (tester) async {
    await tester.pumpWidget(
      _wrap(const Section(title: 'عنوان', children: [Text('محتوا')])),
    );

    expect(
      find.descendant(of: find.byType(Section), matching: find.byType(InkWell)),
      findsNothing,
    );
    expect(
      find.descendant(of: find.byType(Section), matching: find.byType(Icon)),
      findsNothing,
    );
  });

  testWidgets('a Section with onTitleTap calls it on tap and shows the '
      'chevron for its expanded state', (tester) async {
    var taps = 0;
    Future<void> pump({required bool expanded}) => tester.pumpWidget(
      _wrap(
        Section(
          title: 'عنوان',
          onTitleTap: () => taps++,
          expanded: expanded,
          children: const [Text('محتوا')],
        ),
      ),
    );

    await pump(expanded: false);
    expect(find.byIcon(Icons.expand_more), findsOneWidget);
    expect(find.byIcon(Icons.expand_less), findsNothing);

    await tester.tap(find.text('عنوان'));
    expect(taps, 1);

    await pump(expanded: true);
    expect(find.byIcon(Icons.expand_less), findsOneWidget);
    expect(find.byIcon(Icons.expand_more), findsNothing);

    final size = tester.getSize(
      find.ancestor(of: find.text('عنوان'), matching: find.byType(InkWell)),
    );
    expect(size.height, greaterThanOrEqualTo(48));
  });
}
