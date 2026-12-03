import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart' as db;
import '../../../core/date/day_key.dart';
import '../../../core/messages.dart';
import '../../../core/money/money.dart';
import '../domain/finance_models.dart';
import '../domain/settlement_invariants.dart';
import '../domain/settlement_models.dart';
import 'finance_repository.dart';
import 'settlement_ledger.dart';

abstract interface class SettlementRepository {
  Future<Settlement> create(SettlementDraft draft);

  /// Replaces date, method, note and the whole allocation set atomically. The
  /// document's counterparty and direction never change.
  Future<void> update(String settlementId, SettlementDraft draft);

  Future<void> delete(String settlementId);

  Stream<List<Settlement>> watchFor(String counterpartyId);

  /// Tracked deals of [counterpartyId] and [direction] that still have a
  /// balance, with farm and flock names. With [includingSettlementId] the
  /// remaining of the deals that document allocates to is computed as if the
  /// document did not exist (for editing it).
  Future<List<OpenDeal>> openDealsFor(
    String counterpartyId,
    SettlementDirection direction, {
    String? includingSettlementId,
  });

  /// Decides an `unreviewed` entry (D8): paid in full on [paidOn], unpaid, or
  /// partly paid, with a counterparty when a balance remains. Final.
  Future<void> settleLegacyEntry(
    String entryId,
    DealSettlement settlement, {
    DateTime? paidOn,
    DateTime? dueDate,
  });
}

final class DriftSettlementRepository implements SettlementRepository {
  DriftSettlementRepository(
    this.database, {
    Uuid? uuid,
    DateTime Function()? now,
  })  : _uuid = uuid ?? const Uuid(),
        _now = now ?? DateTime.now;

  final db.AppDatabase database;
  final Uuid _uuid;
  final DateTime Function() _now;

  DateTime get _today => calendarDay(_now());

  @override
  Future<Settlement> create(SettlementDraft draft) {
    return database.transaction(() async {
      await _checkDraft(draft);
      final id = await insertSettlementDocument(
        database,
        uuid: _uuid,
        now: _now(),
        direction: draft.direction,
        counterpartyId: draft.counterpartyId,
        date: draft.date,
        method: draft.method,
        note: draft.note,
        allocations: draft.allocations,
      );
      await ensureSettlementsConsistent(
        database,
        entryIds: draft.allocations.map((a) => a.entryId),
        settlementIds: [id],
      );
      return (await _load([id])).single;
    });
  }

  @override
  Future<void> update(String settlementId, SettlementDraft draft) {
    return database.transaction(() async {
      final existing = await (database.select(database.settlements)
            ..where((row) => row.id.equals(settlementId)))
          .getSingleOrNull();
      if (existing == null) {
        throw StateError(CoreMessages.errorSettlementNotFound);
      }
      await _checkDraft(draft, checkCounterparty: false);
      final oldEntryIds = (await (database.select(
        database.settlementAllocations,
      )..where((row) => row.settlementId.equals(settlementId)))
              .get())
          .map((row) => row.financialEntryId)
          .toList();
      await (database.delete(database.settlementAllocations)
            ..where((row) => row.settlementId.equals(settlementId)))
          .go();
      for (final share in draft.allocations) {
        await database.into(database.settlementAllocations).insert(
              db.SettlementAllocationsCompanion.insert(
                id: _uuid.v4(),
                settlementId: settlementId,
                financialEntryId: share.entryId,
                amountRial: share.amount.value,
              ),
            );
      }
      final origin = existing.originEntryId;
      final stillOrigin = origin != null &&
          draft.allocations.length == 1 &&
          draft.allocations.single.entryId == origin;
      await (database.update(database.settlements)
            ..where((row) => row.id.equals(settlementId)))
          .write(
        db.SettlementsCompanion(
          settledOn: Value(dealDay(draft.date)),
          amountRial: Value(draft.amount.value),
          method: Value(draft.method.name),
          note: Value(draft.note),
          originEntryId: stillOrigin ? const Value.absent() : const Value(null),
          updatedAt: Value(_now().toUtc()),
        ),
      );
      await ensureSettlementsConsistent(
        database,
        entryIds: [...oldEntryIds, ...draft.allocations.map((a) => a.entryId)],
        settlementIds: [settlementId],
      );
    });
  }

  @override
  Future<void> delete(String settlementId) {
    return database.transaction(() async {
      final existing = await (database.select(database.settlements)
            ..where((row) => row.id.equals(settlementId)))
          .getSingleOrNull();
      if (existing == null) {
        throw StateError(CoreMessages.errorSettlementNotFound);
      }
      final entryIds = (await (database.select(database.settlementAllocations)
                ..where((row) => row.settlementId.equals(settlementId)))
              .get())
          .map((row) => row.financialEntryId)
          .toList();
      await (database.delete(database.settlementAllocations)
            ..where((row) => row.settlementId.equals(settlementId)))
          .go();
      await (database.delete(database.settlements)
            ..where((row) => row.id.equals(settlementId)))
          .go();
      await ensureSettlementsConsistent(database, entryIds: entryIds);
    });
  }

  @override
  Stream<List<Settlement>> watchFor(String counterpartyId) {
    final query = database.select(database.settlements)
      ..where((row) => row.counterpartyId.equals(counterpartyId))
      ..orderBy([
        (row) => OrderingTerm.desc(row.settledOn),
        (row) => OrderingTerm.desc(row.createdAt),
      ]);
    return query.watch().asyncMap(
          (rows) => _load(rows.map((row) => row.id).toList(), ordered: true),
        );
  }

  @override
  Future<List<OpenDeal>> openDealsFor(
    String counterpartyId,
    SettlementDirection direction, {
    String? includingSettlementId,
  }) async {
    final entries = await (database.select(database.financialEntries)
          ..where(
            (row) =>
                row.counterpartyId.equals(counterpartyId) &
                row.direction.equals(direction.entryDirection.name) &
                row.settlementState.equals('tracked'),
          )
          ..orderBy([(row) => OrderingTerm.asc(row.entryDate)]))
        .get();
    if (entries.isEmpty) return const [];

    final ids = entries.map((row) => row.id).toList();
    final shares = await (database.select(database.settlementAllocations)
          ..where((row) => row.financialEntryId.isIn(ids)))
        .get();
    final paid = <String, int>{};
    for (final share in shares) {
      if (share.settlementId == includingSettlementId) continue;
      paid[share.financialEntryId] =
          (paid[share.financialEntryId] ?? 0) + share.amountRial;
    }

    final flocks = {
      for (final f in await (database.select(database.flocks)
            ..where((row) => row.id.isIn(entries.map((e) => e.flockId))))
          .get())
        f.id: f,
    };
    final farms = {
      for (final f in await (database.select(database.farms)
            ..where((row) => row.id.isIn(flocks.values.map((x) => x.farmId))))
          .get())
        f.id: f,
    };

    final deals = <OpenDeal>[];
    for (final row in entries) {
      final settled = paid[row.id] ?? 0;
      final remaining = row.amountRial - settled;
      if (remaining <= 0) continue;
      final flock = flocks[row.flockId];
      deals.add(
        OpenDeal(
          entry: financialEntryFromRow(row, settled: MoneyRial(settled)),
          farmName: farms[flock?.farmId]?.name ?? '',
          flockName: flock?.name ?? '',
          remaining: MoneyRial(remaining),
        ),
      );
    }
    return deals;
  }

  @override
  Future<void> settleLegacyEntry(
    String entryId,
    DealSettlement settlement, {
    DateTime? paidOn,
    DateTime? dueDate,
  }) {
    return database.transaction(() async {
      final entry = await (database.select(database.financialEntries)
            ..where((row) => row.id.equals(entryId)))
          .getSingleOrNull();
      if (entry == null) {
        throw StateError(CoreMessages.errorSettlementInvalidData);
      }
      if (entry.settlementState == 'tracked') {
        throw StateError(CoreMessages.errorEntryAlreadyTracked);
      }
      final paid = settlement.paid.value;
      if (paid < 0) {
        throw StateError(CoreMessages.errorInitialPaymentNegative);
      }
      if (paid > entry.amountRial) {
        throw StateError(CoreMessages.errorInitialPaymentExceedsTotal);
      }
      if (paid < entry.amountRial && settlement.counterpartyId == null) {
        throw StateError(CoreMessages.errorCounterpartyRequiredForBalance);
      }
      await _requireCounterparty(settlement.counterpartyId);

      final entryDay = dealDay(entry.entryDate);
      if (dueDate != null && dealDay(dueDate).isBefore(entryDay)) {
        throw StateError(CoreMessages.errorDealDueBeforeEntry);
      }
      DateTime? paidDay;
      if (paid > 0) {
        if (paidOn == null) {
          throw StateError(CoreMessages.errorSettlementInvalidData);
        }
        paidDay = dealDay(paidOn);
        if (paidDay.isAfter(_today)) {
          throw StateError(CoreMessages.errorSettlementInFuture);
        }
        if (paidDay.isBefore(entryDay)) {
          throw StateError(CoreMessages.errorSettlementBeforeDeal);
        }
      }

      await (database.update(database.financialEntries)
            ..where((row) => row.id.equals(entryId)))
          .write(
        db.FinancialEntriesCompanion(
          settlementState: const Value('tracked'),
          counterpartyId: Value(settlement.counterpartyId),
          dueDate: dueDate == null
              ? const Value.absent()
              : Value(dealDay(dueDate)),
        ),
      );
      String? documentId;
      if (paid > 0) {
        documentId = await insertSettlementDocument(
          database,
          uuid: _uuid,
          now: _now(),
          direction: SettlementDirection.forEntry(
            FinanceDirection.values.byName(entry.direction),
          ),
          counterpartyId: settlement.counterpartyId,
          date: paidDay!,
          method: settlement.method,
          originEntryId: entryId,
          allocations: [
            SettlementAllocationDraft(
              entryId: entryId,
              amount: settlement.paid,
            ),
          ],
        );
      }
      await ensureSettlementsConsistent(
        database,
        entryIds: [entryId],
        settlementIds: [?documentId],
      );
    });
  }

  Future<void> _checkDraft(
    SettlementDraft draft, {
    bool checkCounterparty = true,
  }) async {
    if (draft.amount.value <= 0 || draft.allocations.isEmpty) {
      throw StateError(CoreMessages.errorSettlementAmountInvalid);
    }
    final sum = draft.allocations.fold<int>(0, (s, a) => s + a.amount.value);
    if (sum != draft.amount.value) {
      throw StateError(CoreMessages.errorSettlementSharesMismatch);
    }
    if (dealDay(draft.date).isAfter(_today)) {
      throw StateError(CoreMessages.errorSettlementInFuture);
    }
    if (checkCounterparty) await _requireCounterparty(draft.counterpartyId);
  }

  /// A document may be recorded for an archived counterparty (someone who
  /// still owes must stay payable), but the counterparty must exist.
  Future<void> _requireCounterparty(String? id) async {
    if (id == null) return;
    final row = await (database.select(database.counterparties)
          ..where((c) => c.id.equals(id)))
        .getSingleOrNull();
    if (row == null) throw StateError(CoreMessages.errorCounterpartyNotFound);
  }

  Future<List<Settlement>> _load(
    List<String> ids, {
    bool ordered = false,
  }) async {
    if (ids.isEmpty) return const [];
    final rows = await (database.select(database.settlements)
          ..where((row) => row.id.isIn(ids)))
        .get();
    final shares = await (database.select(database.settlementAllocations)
          ..where((row) => row.settlementId.isIn(ids)))
        .get();
    final byId = {
      for (final row in rows)
        row.id: Settlement(
          id: row.id,
          direction: SettlementDirection.values.byName(row.direction),
          counterpartyId: row.counterpartyId,
          date: row.settledOn.toUtc(),
          amount: MoneyRial(row.amountRial),
          method: SettlementMethod.values.byName(row.method),
          note: row.note,
          originEntryId: row.originEntryId,
          allocations: [
            for (final s in shares)
              if (s.settlementId == row.id)
                SettlementAllocation(
                  entryId: s.financialEntryId,
                  amount: MoneyRial(s.amountRial),
                ),
          ],
        ),
    };
    return ordered
        ? [for (final id in ids) ?byId[id]]
        : byId.values.toList(growable: false);
  }
}
