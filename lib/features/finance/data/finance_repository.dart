import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart' as db;
import '../../../core/messages.dart';
import '../../../core/money/money.dart';
import '../../flocks/domain/flock_models.dart';
import '../domain/finance_models.dart';

abstract interface class FinanceRepository {
  Future<void> save(FinancialEntryDraft draft);

  Stream<FinanceSummary> watchSummary(
    FlockId flockId, {
    DateTime? start,
    DateTime? end,
  });
}

final class DriftFinanceRepository implements FinanceRepository {
  DriftFinanceRepository(this.database, {Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  final db.AppDatabase database;
  final Uuid _uuid;

  @override
  Future<void> save(FinancialEntryDraft draft) {
    if (draft.amount.value < 0) {
      throw ArgumentError(CoreMessages.errorAmountNegative);
    }
    if (draft.category.trim().isEmpty) {
      throw ArgumentError(CoreMessages.errorCategoryRequired);
    }

    return database.into(database.financialEntries).insert(
          db.FinancialEntriesCompanion.insert(
            id: _uuid.v4(),
            flockId: draft.flockId.value,
            category: draft.category.trim(),
            amountRial: draft.amount.value,
            direction: draft.direction.name,
            entryDate: draft.entryDate.toUtc(),
            paymentMethod: draft.paymentMethod.name,
            dueDate: Value(draft.dueDate?.toUtc()),
            note: Value(
              [if (draft.item?.trim().isNotEmpty ?? false) 'خرید: ${draft.item!.trim()}', draft.note]
                  .whereType<String>()
                  .join(' | '),
            ),
            createdAt: DateTime.now().toUtc(),
          ),
        );
  }

  @override
  Stream<FinanceSummary> watchSummary(
    FlockId flockId, {
    DateTime? start,
    DateTime? end,
  }) {
    return (database.select(database.financialEntries)
          ..where((entry) => entry.flockId.equals(flockId.value))
          ..where((entry) {
            if (start != null && end != null) {
              return entry.entryDate.isBetweenValues(start.toUtc(), end.toUtc());
            }
            return const Constant(true);
          }))
        .watch()
        .map((rows) {
      var expenses = 0;
      var income = 0;
      for (final row in rows) {
        switch (row.direction) {
          case 'expense':
            expenses += row.amountRial;
          case 'income':
            income += row.amountRial;
          default:
            throw StateError('Unknown finance direction: ${row.direction}');
        }
      }
      return FinanceSummary(
        totalExpenses: MoneyRial(expenses),
        totalIncome: MoneyRial(income),
      );
    });
  }
}
