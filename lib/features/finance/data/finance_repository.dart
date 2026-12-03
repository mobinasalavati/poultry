import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart' as db;
import '../../../core/messages.dart';
import '../../../core/money/money.dart';
import '../../flocks/domain/flock_models.dart';
import '../domain/finance_models.dart';

abstract interface class FinanceRepository {
  Future<void> save(FinancialEntryDraft draft);

  /// Inserts every draft in [drafts] in one transaction — used by the
  /// Excel-import flow so a multi-row import is atomic (all rows land, or
  /// none do) rather than one [save] call per row.
  Future<void> saveAll(List<FinancialEntryDraft> drafts);

  /// Overwrites an existing entry's editable fields in place, keeping its
  /// id. Used to correct a mistake without losing the entry's identity, the
  /// way delete-and-recreate would.
  Future<void> update(String id, FinancialEntryDraft draft);

  Stream<FinanceSummary> watchSummary(
    FlockId flockId, {
    DateTime? start,
    DateTime? end,
  });

  /// Entries for a flock, newest first.
  Stream<List<FinancialEntry>> watchEntries(FlockId flockId);

  /// Removes one entry. Used to correct a mistaken record.
  Future<void> delete(String id);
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
            paymentMethod: (draft.paymentMethod ?? PaymentMethod.cash).name,
            dueDate: Value(draft.dueDate?.toUtc()),
            note: Value(
              [
                if (draft.item?.trim().isNotEmpty ?? false) draft.item!.trim(),
                draft.note,
              ].whereType<String>().join(' | '),
            ),
            createdAt: DateTime.now().toUtc(),
          ),
        );
  }

  @override
  Future<void> saveAll(List<FinancialEntryDraft> drafts) {
    for (final draft in drafts) {
      if (draft.amount.value < 0) {
        throw ArgumentError(CoreMessages.errorAmountNegative);
      }
      if (draft.category.trim().isEmpty) {
        throw ArgumentError(CoreMessages.errorCategoryRequired);
      }
    }
    return database.transaction(() async {
      for (final draft in drafts) {
        await database.into(database.financialEntries).insert(
              db.FinancialEntriesCompanion.insert(
                id: _uuid.v4(),
                flockId: draft.flockId.value,
                category: draft.category.trim(),
                amountRial: draft.amount.value,
                direction: draft.direction.name,
                entryDate: draft.entryDate.toUtc(),
                paymentMethod: (draft.paymentMethod ?? PaymentMethod.cash).name,
                dueDate: Value(draft.dueDate?.toUtc()),
                note: Value(
                  [
                    if (draft.item?.trim().isNotEmpty ?? false) draft.item!.trim(),
                    draft.note,
                  ].whereType<String>().join(' | '),
                ),
                createdAt: DateTime.now().toUtc(),
              ),
            );
      }
    });
  }

  @override
  Future<void> update(String id, FinancialEntryDraft draft) async {
    if (draft.amount.value < 0) {
      throw ArgumentError(CoreMessages.errorAmountNegative);
    }
    if (draft.category.trim().isEmpty) {
      throw ArgumentError(CoreMessages.errorCategoryRequired);
    }

    await database.transaction(() async {
      await _rejectIfOwnedBySale(id);
      await (database.update(database.financialEntries)
            ..where((entry) => entry.id.equals(id)))
          .write(
        db.FinancialEntriesCompanion(
          category: Value(draft.category.trim()),
          amountRial: Value(draft.amount.value),
          direction: Value(draft.direction.name),
          entryDate: Value(draft.entryDate.toUtc()),
          paymentMethod: Value((draft.paymentMethod ?? PaymentMethod.cash).name),
          dueDate: Value(draft.dueDate?.toUtc()),
          note: Value(
            [
              if (draft.item?.trim().isNotEmpty ?? false) draft.item!.trim(),
              draft.note,
            ].whereType<String>().join(' | '),
          ),
        ),
      );
    });
  }

  /// A sale's income entry changes only together with its sale (the sales
  /// screen), so finance never edits or deletes it on its own.
  Future<void> _rejectIfOwnedBySale(String entryId) async {
    final owner = await (database.select(database.flockSales)
          ..where((sale) => sale.financialEntryId.equals(entryId)))
        .getSingleOrNull();
    if (owner != null) throw StateError(CoreMessages.errorEntryOwnedBySale);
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

  @override
  Stream<List<FinancialEntry>> watchEntries(FlockId flockId) {
    final sales = database.flockSales;
    final entries = database.financialEntries;
    // Left join: an entry owned by a sale carries that sale's id, so the
    // finance screen can hide edit/delete for it. The join also makes the
    // stream refresh when a sale appears or disappears.
    final query = database.select(entries).join([
      leftOuterJoin(sales, sales.financialEntryId.equalsExp(entries.id)),
    ])
      ..where(entries.flockId.equals(flockId.value))
      ..orderBy([
        // `entryDate` alone ties whenever several entries are saved in
        // one visit (finance_screen.dart no longer pops after save, so
        // they all share the screen's single captured `date`) —
        // `createdAt` (a real per-insert timestamp) breaks the tie
        // deterministically, newest first.
        OrderingTerm.desc(entries.entryDate),
        OrderingTerm.desc(entries.createdAt),
      ]);
    return query.watch().map(
          (rows) => rows
              .map(
                (row) => financialEntryFromRow(
                  row.readTable(entries),
                  saleId: row.readTableOrNull(sales)?.id,
                ),
              )
              .toList(growable: false),
        );
  }

  @override
  Future<void> delete(String id) {
    return database.transaction(() async {
      await _rejectIfOwnedBySale(id);
      await (database.delete(database.financialEntries)
            ..where((entry) => entry.id.equals(id)))
          .go();
    });
  }
}

/// Maps a stored row to the domain entry. Package-visible so the all-farms
/// report source reads rows exactly the way [DriftFinanceRepository] does.
/// [saleId] is only known to callers that join `flock_sales`.
FinancialEntry financialEntryFromRow(
  db.FinancialEntry row, {
  String? saleId,
  MoneyRial settled = const MoneyRial(0),
}) {
  final (item, note) = _splitNote(row.note);
  return FinancialEntry(
    id: row.id,
    flockId: FlockId(row.flockId),
    category: row.category,
    amount: MoneyRial(row.amountRial),
    direction: FinanceDirection.values.byName(row.direction),
    // Drift reconstructs a stored DateTimeColumn as local-flagged even
    // though [save]/[update] always write `.toUtc()` (CLAUDE.md
    // convention) — see flock_repository.dart's identical `.toUtc()`.
    entryDate: row.entryDate.toUtc(),
    paymentMethod: PaymentMethod.values.byName(row.paymentMethod),
    item: item,
    note: note,
    saleId: saleId,
    dueDate: row.dueDate?.toUtc(),
    counterpartyId: row.counterpartyId,
    settlementState: row.settlementState == 'tracked'
        ? EntrySettlementState.tracked
        : EntrySettlementState.unreviewed,
    settled: settled,
  );
}

/// Recovers `item`/`note` from the combined `note` column written by
/// [save]. Backward compatible with rows written before plan 012 dropped
/// the hardcoded `'خرید: '` ("purchase:") prefix.
(String?, String?) _splitNote(String? raw) {
  if (raw == null || raw.trim().isEmpty) {
    return (null, null);
  }
  var value = raw;
  const legacyPrefix = 'خرید: ';
  if (value.startsWith(legacyPrefix)) {
    value = value.substring(legacyPrefix.length);
  }
  final separatorIndex = value.indexOf(' | ');
  if (separatorIndex != -1) {
    return (
      value.substring(0, separatorIndex),
      value.substring(separatorIndex + ' | '.length),
    );
  }
  return (value, null);
}
