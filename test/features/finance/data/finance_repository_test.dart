import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/database/app_database.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/features/finance/data/finance_repository.dart';
import 'package:poultryfarm/features/finance/domain/finance_models.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';

void main() {
  late AppDatabase database;
  late FinanceRepository repository;
  const flockId = FlockId('flock-1');

  setUp(() async {
    database = AppDatabase(NativeDatabase.memory());
    repository = DriftFinanceRepository(database);
    await database.createActiveFlock(
      FlocksCompanion.insert(
        id: flockId.value,
        name: 'گله اول',
        initialBirds: 100,
        arrivalDate: DateTime.utc(2026, 1, 1),
        status: 'active',
        createdAt: DateTime.utc(2026, 1, 1),
        updatedAt: DateTime.utc(2026, 1, 1),
      ),
    );
  });

  tearDown(() => database.close());

  test('saves entries and aggregates income and expenses in rial', () async {
    await repository.save(
      FinancialEntryDraft(
        flockId: flockId,
        category: 'دان',
        amount: const MoneyRial(12500),
        direction: FinanceDirection.expense,
        entryDate: DateTime.utc(2026, 1, 2),
        paymentMethod: PaymentMethod.cash,
      ),
    );
    await repository.save(
      FinancialEntryDraft(
        flockId: flockId,
        category: 'فروش',
        amount: const MoneyRial(20000),
        direction: FinanceDirection.income,
        entryDate: DateTime.utc(2026, 1, 3),
        paymentMethod: PaymentMethod.cash,
      ),
    );

    final summary = await repository.watchSummary(flockId).first;
    expect(summary.totalExpenses.value, 12500);
    expect(summary.totalIncome.value, 20000);
    expect(summary.profit.value, 7500);
  });
}
