import '../../../core/date/day_key.dart';

/// The one way days are compared in the settlement code. Entries saved before
/// the settlement model hold instants (for example 20:30Z for a local
/// midnight), while documents hold day keys, so comparing raw instants or
/// strings would be wrong.
DateTime dealDay(DateTime stored) => utcDayKey(stored);

/// One deal as the invariants see it (plain data, fed from rows or backup
/// JSON).
final class LedgerDeal {
  const LedgerDeal({
    required this.id,
    required this.amountRial,
    required this.direction,
    required this.counterpartyId,
    required this.day,
    required this.tracked,
  });

  final String id;
  final int amountRial;

  /// `'income'` or `'expense'`.
  final String direction;
  final String? counterpartyId;
  final DateTime day;
  final bool tracked;
}

/// One settlement document with its allocations.
final class LedgerDocument {
  const LedgerDocument({
    required this.id,
    required this.direction,
    required this.counterpartyId,
    required this.day,
    required this.amountRial,
    required this.method,
    required this.allocations,
    this.originEntryId,
  });

  final String id;

  /// `'receipt'` or `'payment'`.
  final String direction;
  final String? counterpartyId;
  final DateTime day;
  final int amountRial;
  final String method;
  final String? originEntryId;
  final List<({String entryId, int amountRial})> allocations;
}

enum SettlementViolation {
  nonPositiveAmount,
  sharesDoNotAddUp,
  dealOverAllocated,
  documentBeforeDeal,
  directionMismatch,
  partyMismatch,
  untrackedDeal,
  balanceWithoutCounterparty,
  unknownValue,
  duplicatePair,
  badOriginShape,
}

const _documentDirections = {'receipt', 'payment'};
const _dealDirections = {'income', 'expense'};
const _methods = {'cash', 'transfer', 'check', 'other'};

/// Checks every settlement rule over [deals] (all deals that matter: every
/// deal a document points at, and every tracked deal that should be checked
/// for its balance) and [documents]. Returns the first violated rule, or null.
///
/// "Not after today" is deliberately absent: it is checked when writing, never
/// when restoring a backup (the clock may differ).
SettlementViolation? findSettlementViolation({
  required List<LedgerDeal> deals,
  required List<LedgerDocument> documents,
}) {
  final dealById = {for (final deal in deals) deal.id: deal};
  final allocated = <String, int>{};

  for (final deal in deals) {
    if (!_dealDirections.contains(deal.direction)) {
      return SettlementViolation.unknownValue;
    }
  }

  for (final document in documents) {
    if (!_documentDirections.contains(document.direction) ||
        !_methods.contains(document.method)) {
      return SettlementViolation.unknownValue;
    }
    if (document.amountRial <= 0) return SettlementViolation.nonPositiveAmount;

    var sum = 0;
    final pairs = <String>{};
    for (final share in document.allocations) {
      if (share.amountRial <= 0) return SettlementViolation.nonPositiveAmount;
      if (!pairs.add(share.entryId)) return SettlementViolation.duplicatePair;
      sum += share.amountRial;
    }
    if (sum != document.amountRial) return SettlementViolation.sharesDoNotAddUp;

    final origin = document.originEntryId;
    if (origin != null &&
        (document.allocations.length != 1 ||
            document.allocations.single.entryId != origin)) {
      return SettlementViolation.badOriginShape;
    }
    if (document.counterpartyId == null && document.allocations.length > 1) {
      return SettlementViolation.partyMismatch;
    }

    for (final share in document.allocations) {
      final deal = dealById[share.entryId];
      if (deal == null) return SettlementViolation.unknownValue;
      if (!deal.tracked) return SettlementViolation.untrackedDeal;
      final expected = document.direction == 'receipt' ? 'income' : 'expense';
      if (deal.direction != expected) {
        return SettlementViolation.directionMismatch;
      }
      if (deal.counterpartyId != document.counterpartyId) {
        return SettlementViolation.partyMismatch;
      }
      if (dealDay(document.day).isBefore(dealDay(deal.day))) {
        return SettlementViolation.documentBeforeDeal;
      }
      allocated[deal.id] = (allocated[deal.id] ?? 0) + share.amountRial;
    }
  }

  for (final deal in deals) {
    final paid = allocated[deal.id] ?? 0;
    if (paid > deal.amountRial) return SettlementViolation.dealOverAllocated;
    if (deal.tracked &&
        deal.amountRial - paid > 0 &&
        deal.counterpartyId == null) {
      return SettlementViolation.balanceWithoutCounterparty;
    }
  }
  return null;
}
