import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/design/chart_block.dart';
import 'package:poultryfarm/app/design/tokens.dart';

Widget _wrap(Widget child) {
  return Directionality(
    textDirection: TextDirection.rtl,
    child: Material(child: child),
  );
}

void main() {
  group('ChartBlock', () {
    testWidgets('renders title, chart, and description in order', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          const ChartBlock(
            title: 'روند تلفات',
            description: 'توضیح نمودار',
            chart: SizedBox(key: Key('chart'), height: 100, width: 100),
          ),
        ),
      );

      expect(find.text('روند تلفات'), findsOneWidget);
      expect(find.byKey(const Key('chart')), findsOneWidget);
      expect(find.text('توضیح نمودار'), findsOneWidget);

      final titleY = tester.getTopLeft(find.text('روند تلفات')).dy;
      final chartY = tester.getTopLeft(find.byKey(const Key('chart'))).dy;
      final descriptionY = tester.getTopLeft(find.text('توضیح نمودار')).dy;
      expect(titleY, lessThan(chartY));
      expect(chartY, lessThan(descriptionY));
    });

    testWidgets('draws no card/elevated surface (flat)', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const ChartBlock(
            title: 'عنوان',
            description: 'توضیح',
            chart: SizedBox(height: 50, width: 50),
          ),
        ),
      );

      expect(find.byType(Card), findsNothing);
    });

    testWidgets(
      'title uses AppTypography.label and description uses '
      'AppTypography.body with inkMuted colour',
      (tester) async {
        await tester.pumpWidget(
          _wrap(
            const ChartBlock(
              title: 'عنوان',
              description: 'توضیح',
              chart: SizedBox(height: 50, width: 50),
            ),
          ),
        );

        final titleWidget = tester.widget<Text>(find.text('عنوان'));
        expect(titleWidget.style, AppTypography.label);

        final descriptionWidget = tester.widget<Text>(find.text('توضیح'));
        expect(
          descriptionWidget.style,
          AppTypography.body.copyWith(color: AppColors.inkMuted),
        );
      },
    );
  });
}
