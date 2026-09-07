import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/features/finance/application/finance_controller.dart';
import 'package:poultryfarm/features/finance/data/finance_repository.dart';
import 'package:poultryfarm/features/finance/domain/finance_models.dart';
import 'package:poultryfarm/features/finance/presentation/finance_screen.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';

void main() {
  testWidgets('saves a Persian finance entry', (tester) async {
    final repository = _FakeFinanceRepository();
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: FinanceScreen(
            controller: FinanceController(repository),
            flockId: const FlockId('flock-1'),
            date: DateTime.utc(2026, 1, 2),
            currencyUnit: CurrencyUnit.toman,
          ),
        ),
      ),
    );

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'دان');
    await tester.enterText(fields.at(1), 'خوراک');
    await tester.enterText(fields.at(2), '۱۲۵۰');
    await tester.tap(find.text('ذخیره'));
    await tester.pump();

    expect(repository.saved?.item, 'دان');
    expect(repository.saved?.category, 'خوراک');
    expect(repository.saved?.amount.value, 12500);
  });

  testWidgets('converts the amount using the same unit that labels the field', (tester) async {
    final repository = _FakeFinanceRepository();
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: FinanceScreen(
            controller: FinanceController(repository),
            flockId: const FlockId('flock-1'),
            date: DateTime.utc(2026, 1, 2),
            currencyUnit: CurrencyUnit.rial,
          ),
        ),
      ),
    );

    expect(find.text('مبلغ (ریال)'), findsOneWidget);

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'دان');
    await tester.enterText(fields.at(1), 'خوراک');
    await tester.enterText(fields.at(2), '۵۰۰');
    await tester.tap(find.text('ذخیره'));
    await tester.pump();

    expect(repository.saved?.amount.value, 500);
  });
}

final class _FakeFinanceRepository implements FinanceRepository {
  FinancialEntryDraft? saved;

  @override
  Future<void> save(FinancialEntryDraft draft) async => saved = draft;

  @override
  Stream<FinanceSummary> watchSummary(FlockId flockId, {DateTime? start, DateTime? end}) => Stream.value(
        const FinanceSummary(
          totalExpenses: MoneyRial(0),
          totalIncome: MoneyRial(0),
        ),
      );

  @override
  Stream<List<FinancialEntry>> watchEntries(FlockId flockId) => Stream.value(const []);

  @override
  Future<void> delete(String id) async {}
}
