import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app_strings.dart';
import 'package:poultryfarm/app/design/ledger_row.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/core/money/money_format.dart';
import 'package:poultryfarm/features/finance/domain/finance_models.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';
import 'package:poultryfarm/features/reports/presentation/report_category_sheet.dart';

import '../../../support/ui_preview.dart';

FinancialEntry _entry({
  required String id,
  required String category,
  required int amount,
  String? item,
  FinanceDirection direction = FinanceDirection.expense,
}) => FinancialEntry(
  id: id,
  flockId: const FlockId('flock-1'),
  category: category,
  item: item,
  amount: MoneyRial(amount),
  direction: direction,
  entryDate: DateTime(2026, 3, 2),
  paymentMethod: PaymentMethod.cash,
);

Future<void> _pump(
  WidgetTester tester,
  List<FinancialEntry> entries, {
  String category = 'دان',
  double width = 412,
  double textScale = 1,
}) => pumpUiPreview(
  tester,
  Scaffold(
    body: SingleChildScrollView(
      child: CategoryEntriesSheet(
        category: category,
        entries: entries,
        currencyUnit: CurrencyUnit.rial,
      ),
    ),
  ),
  'category-sheet',
  width: width,
  textScale: textScale,
);

void main() {
  testWidgets("lists only that category's expense entries and a total", (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    try {
      await _pump(tester, [
        _entry(id: 'a', category: 'دان', amount: 300, item: 'کیسه ۱'),
        _entry(id: 'b', category: 'دان', amount: 200),
        _entry(id: 'c', category: 'دارو', amount: 50),
        _entry(
          id: 'd',
          category: 'دان',
          amount: 999,
          direction: FinanceDirection.income,
        ),
      ]);

      expect(find.byType(LedgerRow), findsNWidgets(2));
      expect(find.text('کیسه ۱'), findsOneWidget);
      expect(find.text('دان'), findsWidgets);
      expect(
        find.bySemanticsLabel(
          '${AppStrings.reportsCategorySheetTotalPrefix}'
          '${formatMoney(const MoneyRial(500), CurrencyUnit.rial)}',
        ),
        findsOneWidget,
      );
    } finally {
      handle.dispose();
    }
  });

  testWidgets(
    'shows no minus sign and does not overflow at 360 wide, scale 1.5, '
    'with a huge amount',
    (tester) async {
      await _pump(
        tester,
        [_entry(id: 'a', category: 'دان', amount: 9999999999999)],
        width: 360,
        textScale: 1.5,
      );

      expect(tester.takeException(), isNull);
      for (final text in tester.widgetList<Text>(find.byType(Text))) {
        final data = text.data ?? text.textSpan?.toPlainText() ?? '';
        expect(data, isNot(contains('-')));
        expect(data, isNot(contains('−')));
      }
    },
  );
}
