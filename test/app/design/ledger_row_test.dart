import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/design/ledger_row.dart';
import 'package:poultryfarm/app/design/tokens.dart';
import 'package:poultryfarm/core/date/jalali_date_service.dart';

Widget _wrap(Widget child) {
  return Directionality(
    textDirection: TextDirection.rtl,
    child: Material(child: child),
  );
}

void main() {
  group('LedgerRow', () {
    testWidgets('renders the Jalali-formatted date via formatJalali', (tester) async {
      final date = DateTime.utc(2024, 3, 21);
      await tester.pumpWidget(
        _wrap(LedgerRow(date: date, cells: const ['۱۰۰'])),
      );

      expect(find.text(formatJalali(date)), findsOneWidget);
    });

    testWidgets('renders every cell value', (tester) async {
      final date = DateTime.utc(2024, 1, 1);
      await tester.pumpWidget(
        _wrap(LedgerRow(date: date, cells: const ['۱۰۰', '۲۰۰', '۳۰۰'])),
      );

      expect(find.text('۱۰۰'), findsOneWidget);
      expect(find.text('۲۰۰'), findsOneWidget);
      expect(find.text('۳۰۰'), findsOneWidget);
    });

    testWidgets('cells are right-aligned with tabular figures', (tester) async {
      final date = DateTime.utc(2024, 1, 1);
      await tester.pumpWidget(
        _wrap(LedgerRow(date: date, cells: const ['۴۲'])),
      );

      final cellText = tester.widget<Text>(find.text('۴۲'));
      expect(cellText.textAlign, TextAlign.right);
      expect(
        cellText.style!.fontFeatures,
        contains(const FontFeature.tabularFigures()),
      );
    });

    testWidgets('draws a hairline rule divider beneath the row', (tester) async {
      final date = DateTime.utc(2024, 1, 1);
      await tester.pumpWidget(
        _wrap(LedgerRow(date: date, cells: const ['۱۰'])),
      );

      final container = tester.widget<Container>(find.byType(Container).first);
      final decoration = container.decoration! as BoxDecoration;
      expect(decoration.border!.bottom.color, AppColors.rule);
      expect(decoration.border!.bottom.width, 1);
    });

    testWidgets('honours a passed cellColors entry for its cell', (tester) async {
      final date = DateTime.utc(2024, 1, 1);
      await tester.pumpWidget(
        _wrap(
          LedgerRow(
            date: date,
            cells: const ['دان', '۱۰۰'],
            cellColors: const [null, AppColors.rust],
          ),
        ),
      );

      final categoryText = tester.widget<Text>(find.text('دان'));
      expect(categoryText.style!.color, AppColors.ink);

      final amountText = tester.widget<Text>(find.text('۱۰۰'));
      expect(amountText.style!.color, AppColors.rust);
    });

    testWidgets('defaults every cell to ink when cellColors is omitted', (tester) async {
      final date = DateTime.utc(2024, 1, 1);
      await tester.pumpWidget(
        _wrap(LedgerRow(date: date, cells: const ['۵۰'])),
      );

      final cellText = tester.widget<Text>(find.text('۵۰'));
      expect(cellText.style!.color, AppColors.ink);
    });
  });
}
