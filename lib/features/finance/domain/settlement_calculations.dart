import '../../../core/date/day_key.dart';
import '../../../core/messages.dart';
import '../../../core/money/money.dart';
import 'settlement_invariants.dart';
import 'settlement_models.dart';

final class AllocationSuggestion {
  const AllocationSuggestion({
    required this.allocations,
    required this.unallocated,
  });

  final List<SettlementAllocationDraft> allocations;

  /// Part of the amount that no open deal could take.
  final MoneyRial unallocated;
}

/// The order money is applied in: oldest due date first (no due date last),
/// then oldest deal date, then id. The settlement screen lists deals in the
/// same order, so what the user sees is what the suggestion fills.
List<OpenDeal> sortOpenDeals(List<OpenDeal> deals) => [...deals]
  ..sort((a, b) {
    final dueA = a.entry.dueDate;
    final dueB = b.entry.dueDate;
    if (dueA != null && dueB == null) return -1;
    if (dueA == null && dueB != null) return 1;
    if (dueA != null && dueB != null) {
      final byDue = dealDay(dueA).compareTo(dealDay(dueB));
      if (byDue != 0) return byDue;
    }
    final byDate =
        dealDay(a.entry.entryDate).compareTo(dealDay(b.entry.entryDate));
    if (byDate != 0) return byDate;
    return a.entry.id.compareTo(b.entry.id);
  });

/// Spreads [amount] over [deals]: oldest due date first (no due date last),
/// then oldest deal date, then id; each deal is filled up to its remaining.
/// A deal that would get nothing is left out (zero shares are invalid).
AllocationSuggestion suggestAllocations({
  required MoneyRial amount,
  required List<OpenDeal> deals,
}) {
  final ordered = sortOpenDeals(deals);

  var left = amount.value;
  final shares = <SettlementAllocationDraft>[];
  for (final deal in ordered) {
    if (left <= 0) break;
    final remaining = deal.remaining.value;
    if (remaining <= 0) continue;
    final share = left < remaining ? left : remaining;
    shares.add(
      SettlementAllocationDraft(
        entryId: deal.entry.id,
        amount: MoneyRial(share),
      ),
    );
    left -= share;
  }
  return AllocationSuggestion(
    allocations: shares,
    unallocated: MoneyRial(left < 0 ? 0 : left),
  );
}

/// The first reason [draft] cannot be saved, as a user-facing message, or
/// null. [deals] are the open deals by entry id (for an edit, with the
/// document's own shares counted as available). [today] is the local calendar
/// day.
String? validateSettlementDraft(
  SettlementDraft draft, {
  required Map<String, OpenDeal> deals,
  required DateTime today,
}) {
  if (draft.amount.value <= 0 || draft.allocations.isEmpty) {
    return CoreMessages.errorSettlementAmountInvalid;
  }
  final sum = draft.allocations.fold<int>(0, (s, a) => s + a.amount.value);
  if (sum != draft.amount.value) {
    return CoreMessages.errorSettlementSharesMismatch;
  }
  for (final share in draft.allocations) {
    if (share.amount.value <= 0) {
      return CoreMessages.errorSettlementAmountInvalid;
    }
    final deal = deals[share.entryId];
    if (deal == null) return CoreMessages.errorSettlementNotTracked;
    if (share.amount.value > deal.remaining.value) {
      return CoreMessages.errorSettlementOverRemaining;
    }
  }
  final day = dealDay(draft.date);
  if (day.isAfter(calendarDay(today))) {
    return CoreMessages.errorSettlementInFuture;
  }
  for (final share in draft.allocations) {
    final deal = deals[share.entryId]!;
    if (day.isBefore(dealDay(deal.entry.entryDate))) {
      return CoreMessages.errorSettlementBeforeDeal;
    }
  }
  return null;
}
