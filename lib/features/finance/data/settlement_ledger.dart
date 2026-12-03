import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart' as db;
import '../../../core/messages.dart';
import '../domain/finance_models.dart';
import '../domain/settlement_invariants.dart';
import '../domain/settlement_models.dart';

/// The single guard of the settlement ledger (same idea as
/// `ensureStockNotNegative`). Every writer that can change what is allocated
/// to a deal — a document, a deal's amount/day/counterparty/state — calls this
/// after writing, **inside its own transaction**, so a violation rolls the
/// write back.
///
/// It loads the connected component the writer touched: the given deals and
/// documents, every document that allocates to a loaded deal, every deal a
/// loaded document allocates to, repeated until nothing new appears (the
/// per-deal sums and the per-document checks need all of each other's rows).
Future<void> ensureSettlementsConsistent(
  db.AppDatabase database, {
  Iterable<String> entryIds = const [],
  Iterable<String> settlementIds = const [],
}) async {
  final dealIds = {...entryIds};
  final documentIds = {...settlementIds};
  final allocations = <String, db.SettlementAllocation>{};

  var changed = true;
  while (changed) {
    changed = false;
    final byDeal = await (database.select(database.settlementAllocations)
          ..where((row) => row.financialEntryId.isIn(dealIds)))
        .get();
    final byDocument = await (database.select(database.settlementAllocations)
          ..where((row) => row.settlementId.isIn(documentIds)))
        .get();
    for (final row in [...byDeal, ...byDocument]) {
      allocations[row.id] = row;
      if (documentIds.add(row.settlementId)) changed = true;
      if (dealIds.add(row.financialEntryId)) changed = true;
    }
  }
  if (dealIds.isEmpty && documentIds.isEmpty) return;

  final dealRows = await (database.select(database.financialEntries)
        ..where((row) => row.id.isIn(dealIds)))
      .get();
  final documentRows = await (database.select(database.settlements)
        ..where((row) => row.id.isIn(documentIds)))
      .get();

  final deals = [
    for (final row in dealRows)
      LedgerDeal(
        id: row.id,
        amountRial: row.amountRial,
        direction: row.direction,
        counterpartyId: row.counterpartyId,
        day: dealDay(row.entryDate),
        tracked: row.settlementState == 'tracked',
      ),
  ];
  final documents = [
    for (final row in documentRows)
      LedgerDocument(
        id: row.id,
        direction: row.direction,
        counterpartyId: row.counterpartyId,
        day: dealDay(row.settledOn),
        amountRial: row.amountRial,
        method: row.method,
        originEntryId: row.originEntryId,
        allocations: [
          for (final a in allocations.values)
            if (a.settlementId == row.id)
              (entryId: a.financialEntryId, amountRial: a.amountRial),
        ],
      ),
  ];

  final violation = findSettlementViolation(deals: deals, documents: documents);
  if (violation != null) throw StateError(settlementViolationMessage(violation));
}

/// The user-facing text of a violated rule.
String settlementViolationMessage(SettlementViolation violation) =>
    switch (violation) {
      SettlementViolation.nonPositiveAmount =>
        CoreMessages.errorSettlementAmountInvalid,
      SettlementViolation.sharesDoNotAddUp =>
        CoreMessages.errorSettlementSharesMismatch,
      SettlementViolation.dealOverAllocated =>
        CoreMessages.errorSettlementOverRemaining,
      SettlementViolation.documentBeforeDeal =>
        CoreMessages.errorSettlementBeforeDeal,
      SettlementViolation.directionMismatch =>
        CoreMessages.errorSettlementDirectionMismatch,
      SettlementViolation.partyMismatch =>
        CoreMessages.errorSettlementPartyMismatch,
      SettlementViolation.untrackedDeal =>
        CoreMessages.errorSettlementNotTracked,
      SettlementViolation.balanceWithoutCounterparty =>
        CoreMessages.errorCounterpartyRequiredForBalance,
      SettlementViolation.unknownValue ||
      SettlementViolation.duplicatePair ||
      SettlementViolation.badOriginShape =>
        CoreMessages.errorSettlementInvalidData,
    };

/// `credit` while a balance remains, otherwise how it was paid (`transfer` is
/// stored as `other`). Written once when a deal is created; never maintained.
PaymentMethod derivedPaymentMethod(DealSettlement settlement, int total) {
  if (settlement.paid.value < total) return PaymentMethod.credit;
  return switch (settlement.method) {
    SettlementMethod.cash => PaymentMethod.cash,
    SettlementMethod.check => PaymentMethod.check,
    SettlementMethod.transfer || SettlementMethod.other => PaymentMethod.other,
  };
}

/// The counterparty must exist and not be archived (a new deal or a changed
/// counterparty). A null id is fine.
Future<void> requireActiveCounterparty(db.AppDatabase database, String? id) async {
  if (id == null) return;
  final row = await (database.select(database.counterparties)
        ..where((c) => c.id.equals(id)))
      .getSingleOrNull();
  if (row == null) throw StateError(CoreMessages.errorCounterpartyNotFound);
  if (row.status == 'archived') {
    throw StateError(CoreMessages.errorCounterpartyArchived);
  }
}

/// The checks of the paid part written with a deal (D6): not negative, not
/// above the total, a counterparty when a balance remains, and an existing,
/// active counterparty.
Future<void> checkDealSettlement(
  db.AppDatabase database,
  DealSettlement settlement,
  int total,
) async {
  final paid = settlement.paid.value;
  if (paid < 0) throw StateError(CoreMessages.errorInitialPaymentNegative);
  if (paid > total) {
    throw StateError(CoreMessages.errorInitialPaymentExceedsTotal);
  }
  if (paid < total && settlement.counterpartyId == null) {
    throw StateError(CoreMessages.errorCounterpartyRequiredForBalance);
  }
  await requireActiveCounterparty(database, settlement.counterpartyId);
}

/// Writes one document and its allocations (no guard: the caller runs
/// [ensureSettlementsConsistent] in the same transaction). The document's
/// amount is the sum of its shares. Returns the new document id.
Future<String> insertSettlementDocument(
  db.AppDatabase database, {
  required Uuid uuid,
  required DateTime now,
  required SettlementDirection direction,
  String? counterpartyId,
  required DateTime date,
  required SettlementMethod method,
  String? note,
  String? originEntryId,
  required List<SettlementAllocationDraft> allocations,
}) async {
  final id = uuid.v4();
  final amount = allocations.fold<int>(0, (sum, a) => sum + a.amount.value);
  await database.into(database.settlements).insert(
        db.SettlementsCompanion.insert(
          id: id,
          direction: direction.name,
          counterpartyId: Value(counterpartyId),
          settledOn: dealDay(date),
          amountRial: amount,
          method: method.name,
          note: Value(note),
          originEntryId: Value(originEntryId),
          createdAt: now.toUtc(),
          updatedAt: now.toUtc(),
        ),
      );
  for (final share in allocations) {
    await database.into(database.settlementAllocations).insert(
          db.SettlementAllocationsCompanion.insert(
            id: uuid.v4(),
            settlementId: id,
            financialEntryId: share.entryId,
            amountRial: share.amount.value,
          ),
        );
  }
  return id;
}

/// Keeps a deal's origin document in step when the deal is edited (D4). Call
/// it before the guard, inside the transaction, with the deal's old and new
/// values:
/// - when the origin document paid the whole deal and nothing else is
///   allocated, it follows the new total (a total of 0 deletes it);
/// - its day moves with the deal when it was on the deal's old day;
/// - the counterparty of the documents follows the deal when only the origin
///   document is allocated; when another document is allocated a different
///   counterparty is refused.
Future<void> syncOriginDocument(
  db.AppDatabase database, {
  required String entryId,
  required int oldAmountRial,
  required int newAmountRial,
  required DateTime oldDay,
  required DateTime newDay,
  required String? newCounterpartyId,
}) async {
  final allocations = await (database.select(database.settlementAllocations)
        ..where((row) => row.financialEntryId.equals(entryId)))
      .get();
  final origin = await (database.select(database.settlements)
        ..where((row) => row.originEntryId.equals(entryId)))
      .getSingleOrNull();

  final otherDocumentIds = {
    for (final a in allocations)
      if (a.settlementId != origin?.id) a.settlementId,
  };
  if (otherDocumentIds.isNotEmpty) {
    final others = await (database.select(database.settlements)
          ..where((row) => row.id.isIn(otherDocumentIds)))
        .get();
    if (others.any((doc) => doc.counterpartyId != newCounterpartyId)) {
      throw StateError(CoreMessages.errorSettlementPartyMismatch);
    }
  }
  if (origin == null) return;

  final originShares = allocations.where((a) => a.settlementId == origin.id);
  final onlyOrigin = otherDocumentIds.isEmpty;
  final paidWhole = onlyOrigin &&
      originShares.length == 1 &&
      originShares.single.amountRial == oldAmountRial &&
      origin.amountRial == oldAmountRial;

  if (paidWhole && newAmountRial == 0) {
    await (database.delete(database.settlementAllocations)
          ..where((row) => row.settlementId.equals(origin.id)))
        .go();
    await (database.delete(database.settlements)
          ..where((row) => row.id.equals(origin.id)))
        .go();
    return;
  }

  final movesDay = dealDay(origin.settledOn) == dealDay(oldDay);
  await (database.update(database.settlements)
        ..where((row) => row.id.equals(origin.id)))
      .write(
    db.SettlementsCompanion(
      amountRial: paidWhole ? Value(newAmountRial) : const Value.absent(),
      settledOn: movesDay ? Value(dealDay(newDay)) : const Value.absent(),
      counterpartyId:
          onlyOrigin ? Value(newCounterpartyId) : const Value.absent(),
    ),
  );
  if (paidWhole) {
    await (database.update(database.settlementAllocations)
          ..where((row) => row.id.equals(originShares.single.id)))
        .write(db.SettlementAllocationsCompanion(
      amountRial: Value(newAmountRial),
    ));
  }
}

/// Removes what settles a deal that is about to be deleted: its origin
/// document, when that document's lone allocation is on this deal. Any other
/// allocation refuses the delete. Also clears every `origin_entry_id` that
/// points at the deal, so no document keeps pointing at a deleted row.
Future<void> removeDealSettlements(
  db.AppDatabase database,
  String entryId,
) async {
  final allocations = await (database.select(database.settlementAllocations)
        ..where((row) => row.financialEntryId.equals(entryId)))
      .get();
  if (allocations.isNotEmpty) {
    final ownDocument = await (database.select(database.settlements)
          ..where(
            (row) =>
                row.originEntryId.equals(entryId) &
                row.id.equals(allocations.first.settlementId),
          ))
        .getSingleOrNull();
    final lone = allocations.length == 1 && ownDocument != null;
    if (!lone) throw StateError(CoreMessages.errorEntryHasSettlements);
    final siblings = await (database.select(database.settlementAllocations)
          ..where((row) => row.settlementId.equals(ownDocument.id)))
        .get();
    if (siblings.length != 1) {
      throw StateError(CoreMessages.errorEntryHasSettlements);
    }
    await (database.delete(database.settlementAllocations)
          ..where((row) => row.settlementId.equals(ownDocument.id)))
        .go();
    await (database.delete(database.settlements)
          ..where((row) => row.id.equals(ownDocument.id)))
        .go();
  }
  await (database.update(database.settlements)
        ..where((row) => row.originEntryId.equals(entryId)))
      .write(const db.SettlementsCompanion(originEntryId: Value(null)));
}
