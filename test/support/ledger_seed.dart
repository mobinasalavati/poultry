import 'package:drift/drift.dart' show Value;
import 'package:poultryfarm/core/database/app_database.dart' as db;
import 'package:poultryfarm/features/finance/domain/finance_models.dart';

int _seq = 0;

/// Inserts a bare `financial_entries` row (no guard, no document) and returns
/// its id. `tracked` by default, which is what balance tests want.
Future<String> seedDeal(
  db.AppDatabase database, {
  required String flockId,
  int amountRial = 1000,
  FinanceDirection direction = FinanceDirection.income,
  DateTime? entryDate,
  DateTime? dueDate,
  String? counterpartyId,
  EntrySettlementState state = EntrySettlementState.tracked,
  String? id,
}) async {
  final entryId = id ?? 'deal-${_seq++}';
  await database.into(database.financialEntries).insert(
        db.FinancialEntriesCompanion.insert(
          id: entryId,
          flockId: flockId,
          category: direction == FinanceDirection.income ? 'sale' : 'feed',
          amountRial: amountRial,
          direction: direction.name,
          entryDate: entryDate ?? DateTime.utc(2026, 1, 10),
          paymentMethod: 'credit',
          dueDate: Value(dueDate),
          createdAt: DateTime.utc(2026, 1, 10),
          counterpartyId: Value(counterpartyId),
          settlementState: Value(state.name),
        ),
      );
  return entryId;
}

/// Inserts a document (direction from the entry) with one allocation straight
/// into the tables, bypassing every guard. Returns the document id.
Future<String> seedAllocation(
  db.AppDatabase database, {
  required String entryId,
  required int amountRial,
  String? counterpartyId,
  DateTime? date,
  bool origin = false,
  String? id,
}) async {
  final entry = await (database.select(database.financialEntries)
        ..where((row) => row.id.equals(entryId)))
      .getSingle();
  final documentId = id ?? 'doc-${_seq++}';
  await database.into(database.settlements).insert(
        db.SettlementsCompanion.insert(
          id: documentId,
          direction: entry.direction == 'income' ? 'receipt' : 'payment',
          counterpartyId: Value(counterpartyId ?? entry.counterpartyId),
          settledOn: date ?? DateTime.utc(2026, 1, 11),
          amountRial: amountRial,
          method: 'cash',
          originEntryId: Value(origin ? entryId : null),
          createdAt: DateTime.utc(2026, 1, 11),
          updatedAt: DateTime.utc(2026, 1, 11),
        ),
      );
  await database.into(database.settlementAllocations).insert(
        db.SettlementAllocationsCompanion.insert(
          id: 'alloc-${_seq++}',
          settlementId: documentId,
          financialEntryId: entryId,
          amountRial: amountRial,
        ),
      );
  return documentId;
}
