import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart' as db;
import '../../../core/messages.dart';
import '../../../core/money/money.dart';
import '../../flocks/domain/flock_models.dart';
import '../domain/finance_models.dart';
import '../domain/settlement_invariants.dart';
import '../domain/settlement_models.dart';
import 'settlement_ledger.dart';

abstract interface class FinanceRepository {
  Future<void> save(FinancialEntryDraft draft);

  /// Inserts every draft in [drafts] in one transaction — used by the
  /// Excel-import flow so a multi-row import is atomic (all rows land, or
  /// none do) rather than one [save] call per row.
  Future<void> saveAll(List<FinancialEntryDraft> drafts);

  /// Overwrites an existing entry's editable fields in place, keeping its
  /// id. Used to correct a mistake without losing the entry's identity, the
  /// way delete-and-recreate would. For a tracked deal, the paid part written
  /// with the deal follows the deal (see `syncOriginDocument`).
  Future<void> update(String id, FinancialEntryDraft draft);

  Stream<FinanceSummary> watchSummary(
    FlockId flockId, {
    DateTime? start,
    DateTime? end,
  });

  /// Entries for a flock, newest first.
  Stream<List<FinancialEntry>> watchEntries(FlockId flockId);

  /// Removes one entry (and the origin document that only paid it). Used to
  /// correct a mistaken record.
  Future<void> delete(String id);
}

final class DriftFinanceRepository implements FinanceRepository {
  DriftFinanceRepository(this.database, {Uuid? uuid, DateTime Function()? now})
      : _uuid = uuid ?? const Uuid(),
        _now = now ?? DateTime.now;

  final db.AppDatabase database;
  final Uuid _uuid;
  final DateTime Function() _now;

  @override
  Future<void> save(FinancialEntryDraft draft) {
    _validateBasics(draft);
    return database.transaction(() => _insert(draft));
  }

  @override
  Future<void> saveAll(List<FinancialEntryDraft> drafts) {
    drafts.forEach(_validateBasics);
    return database.transaction(() async {
      for (final draft in drafts) {
        await _insert(draft);
      }
    });
  }

  void _validateBasics(FinancialEntryDraft draft) {
    if (draft.amount.value < 0) {
      throw ArgumentError(CoreMessages.errorAmountNegative);
    }
    if (draft.category.trim().isEmpty) {
      throw ArgumentError(CoreMessages.errorCategoryRequired);
    }
  }

  /// Writes one entry (and, for a tracked deal, its origin document) inside
  /// the caller's transaction; the guard runs last.
  Future<void> _insert(FinancialEntryDraft draft) async {
    _checkDueDate(draft);
    final settlement = draft.settlement;
    final id = _uuid.v4();
    final total = draft.amount.value;
    if (settlement != null) await _checkDealSettlement(settlement, total);

    final paid = settlement?.paid.value ?? 0;
    final paymentMethod = settlement == null
        ? (draft.paymentMethod ?? PaymentMethod.cash).name
        : _derivedPaymentMethod(settlement, total).name;

    await database.into(database.financialEntries).insert(
          db.FinancialEntriesCompanion.insert(
            id: id,
            flockId: draft.flockId.value,
            category: draft.category.trim(),
            amountRial: total,
            direction: draft.direction.name,
            entryDate: draft.entryDate.toUtc(),
            paymentMethod: paymentMethod,
            dueDate: Value(draft.dueDate?.toUtc()),
            note: Value(_joinNote(draft)),
            createdAt: _now().toUtc(),
            counterpartyId: Value(settlement?.counterpartyId),
            settlementState: Value(
              (settlement == null
                      ? EntrySettlementState.unreviewed
                      : EntrySettlementState.tracked)
                  .name,
            ),
          ),
        );
    if (settlement == null) return;

    String? documentId;
    if (paid > 0) {
      documentId = await insertSettlementDocument(
        database,
        uuid: _uuid,
        now: _now(),
        direction: SettlementDirection.forEntry(draft.direction),
        counterpartyId: settlement.counterpartyId,
        date: dealDay(draft.entryDate),
        method: settlement.method,
        originEntryId: id,
        allocations: [
          SettlementAllocationDraft(entryId: id, amount: settlement.paid),
        ],
      );
    }
    await ensureSettlementsConsistent(
      database,
      entryIds: [id],
      settlementIds: [?documentId],
    );
  }

  /// `credit` while a balance remains, otherwise how it was paid
  /// (`transfer` is stored as `other`). Written once; never maintained.
  PaymentMethod _derivedPaymentMethod(DealSettlement settlement, int total) {
    if (settlement.paid.value < total) return PaymentMethod.credit;
    return switch (settlement.method) {
      SettlementMethod.cash => PaymentMethod.cash,
      SettlementMethod.check => PaymentMethod.check,
      SettlementMethod.transfer || SettlementMethod.other => PaymentMethod.other,
    };
  }

  void _checkDueDate(FinancialEntryDraft draft) {
    final due = draft.dueDate;
    if (due != null && dealDay(due).isBefore(dealDay(draft.entryDate))) {
      throw StateError(CoreMessages.errorDealDueBeforeEntry);
    }
  }

  Future<void> _checkDealSettlement(DealSettlement settlement, int total) async {
    final paid = settlement.paid.value;
    if (paid < 0) throw StateError(CoreMessages.errorInitialPaymentNegative);
    if (paid > total) {
      throw StateError(CoreMessages.errorInitialPaymentExceedsTotal);
    }
    if (paid < total && settlement.counterpartyId == null) {
      throw StateError(CoreMessages.errorCounterpartyRequiredForBalance);
    }
    await _requireActiveCounterparty(settlement.counterpartyId);
  }

  Future<void> _requireActiveCounterparty(String? id) async {
    if (id == null) return;
    final row = await (database.select(database.counterparties)
          ..where((c) => c.id.equals(id)))
        .getSingleOrNull();
    if (row == null) throw StateError(CoreMessages.errorCounterpartyNotFound);
    if (row.status == 'archived') {
      throw StateError(CoreMessages.errorCounterpartyArchived);
    }
  }

  String _joinNote(FinancialEntryDraft draft) => [
        if (draft.item?.trim().isNotEmpty ?? false) draft.item!.trim(),
        draft.note,
      ].whereType<String>().join(' | ');

  @override
  Future<void> update(String id, FinancialEntryDraft draft) async {
    _validateBasics(draft);

    await database.transaction(() async {
      await _rejectIfOwnedBySale(id);
      final old = await (database.select(database.financialEntries)
            ..where((entry) => entry.id.equals(id)))
          .getSingleOrNull();
      if (old == null) return;
      _checkDueDate(draft);

      if (old.settlementState != 'tracked') {
        await (database.update(database.financialEntries)
              ..where((entry) => entry.id.equals(id)))
            .write(
          db.FinancialEntriesCompanion(
            category: Value(draft.category.trim()),
            amountRial: Value(draft.amount.value),
            direction: Value(draft.direction.name),
            entryDate: Value(draft.entryDate.toUtc()),
            paymentMethod:
                Value((draft.paymentMethod ?? PaymentMethod.cash).name),
            dueDate: Value(draft.dueDate?.toUtc()),
            note: Value(_joinNote(draft)),
          ),
        );
        return;
      }

      // A tracked deal: its direction is fixed, the counterparty follows the
      // draft's settlement when there is one, and the origin document follows
      // the deal.
      if (draft.direction.name != old.direction) {
        throw StateError(CoreMessages.errorEntryDirectionLocked);
      }
      final newCounterparty = draft.settlement == null
          ? old.counterpartyId
          : draft.settlement!.counterpartyId;
      if (newCounterparty != old.counterpartyId) {
        await _requireActiveCounterparty(newCounterparty);
      }
      await (database.update(database.financialEntries)
            ..where((entry) => entry.id.equals(id)))
          .write(
        db.FinancialEntriesCompanion(
          category: Value(draft.category.trim()),
          amountRial: Value(draft.amount.value),
          entryDate: Value(draft.entryDate.toUtc()),
          dueDate: Value(draft.dueDate?.toUtc()),
          note: Value(_joinNote(draft)),
          counterpartyId: Value(newCounterparty),
        ),
      );
      await syncOriginDocument(
        database,
        entryId: id,
        oldAmountRial: old.amountRial,
        newAmountRial: draft.amount.value,
        oldDay: dealDay(old.entryDate),
        newDay: dealDay(draft.entryDate),
        newCounterpartyId: newCounterparty,
      );
      await ensureSettlementsConsistent(database, entryIds: [id]);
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
    // One query: each entry with the id of the sale that owns it (so the
    // finance screen can hide edit/delete) and what has been allocated to it.
    // It reads all three tables, so the stream refreshes when a sale or a
    // settlement appears or disappears. `entryDate` alone ties whenever
    // several entries are saved in one visit, so `createdAt` breaks the tie,
    // newest first.
    return database
        .customSelect(
          'SELECT e.*, s.id AS owner_sale_id, '
          'COALESCE((SELECT SUM(a.amount_rial) FROM settlement_allocations a '
          'WHERE a.financial_entry_id = e.id), 0) AS settled_rial '
          'FROM financial_entries e '
          'LEFT JOIN flock_sales s ON s.financial_entry_id = e.id '
          'WHERE e.flock_id = ? '
          'ORDER BY e.entry_date DESC, e.created_at DESC',
          variables: [Variable.withString(flockId.value)],
          readsFrom: {
            database.financialEntries,
            database.flockSales,
            database.settlementAllocations,
          },
        )
        .watch()
        .map(
          (rows) => rows
              .map(
                (row) => financialEntryFromRow(
                  database.financialEntries.map(row.data),
                  saleId: row.readNullable<String>('owner_sale_id'),
                  settled: MoneyRial(row.read<int>('settled_rial')),
                ),
              )
              .toList(growable: false),
        );
  }

  @override
  Future<void> delete(String id) {
    return database.transaction(() async {
      await _rejectIfOwnedBySale(id);
      await removeDealSettlements(database, id);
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
