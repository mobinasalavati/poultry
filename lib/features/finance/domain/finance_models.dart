import '../../../core/money/money.dart';
import '../../flocks/domain/flock_models.dart';

enum FinanceDirection { expense, income }

enum PaymentMethod { cash, check, credit, other }

/// Whether the old-or-new settlement model covers an entry. Only a `tracked`
/// entry (a *deal*) has a balance; `unreviewed` entries (the old data model,
/// Excel imports by default) stay outside every balance until decided.
enum EntrySettlementState { unreviewed, tracked }

/// How a settlement document was paid. `check` exists only for documents
/// recorded later from the counterparty screen, never for the paid part at
/// deal creation (a cheque is not final until cashed).
enum SettlementMethod { cash, transfer, check, other }

/// What was paid when a deal is created (or decided later): [paid] of the
/// deal's total, by [method], with [counterpartyId] as the other party.
final class DealSettlement {
  const DealSettlement({
    this.counterpartyId,
    required this.paid,
    this.method = SettlementMethod.cash,
  });

  final String? counterpartyId;
  final MoneyRial paid;
  final SettlementMethod method;

  @override
  bool operator ==(Object other) =>
      other is DealSettlement &&
      other.counterpartyId == counterpartyId &&
      other.paid == paid &&
      other.method == method;

  @override
  int get hashCode => Object.hash(counterpartyId, paid, method);
}

final class FinancialEntryDraft {
  const FinancialEntryDraft({
    required this.flockId,
    required this.category,
    this.item,
    required this.amount,
    required this.direction,
    required this.entryDate,
    this.paymentMethod,
    this.dueDate,
    this.note,
    this.settlement,
  });

  final FlockId flockId;
  final String category;
  final String? item;
  final MoneyRial amount;
  final FinanceDirection direction;
  final DateTime entryDate;

  /// Used only when [settlement] is null (an unreviewed entry; absent means
  /// cash, as before). A tracked deal derives it from [settlement].
  final PaymentMethod? paymentMethod;
  final DateTime? dueDate;
  final String? note;

  /// Null writes an *unreviewed* entry (Excel import, old callers).
  final DealSettlement? settlement;
}

final class FinancialEntry {
  const FinancialEntry({
    required this.id,
    required this.flockId,
    required this.category,
    required this.amount,
    required this.direction,
    required this.entryDate,
    required this.paymentMethod,
    this.item,
    this.note,
    this.saleId,
    this.dueDate,
    this.counterpartyId,
    this.settlementState = EntrySettlementState.unreviewed,
    this.settled = const MoneyRial(0),
  });

  final String id;
  final FlockId flockId;
  final String category;
  final MoneyRial amount;
  final FinanceDirection direction;
  final DateTime entryDate;
  final PaymentMethod paymentMethod;
  final String? item;
  final String? note;

  /// The sale that owns this entry, when one does. Such an entry is edited and
  /// deleted from the sales screen, never from finance.
  final String? saleId;
  final DateTime? dueDate;
  final String? counterpartyId;
  final EntrySettlementState settlementState;

  /// Sum of the allocations that pay this entry.
  final MoneyRial settled;

  bool get isSaleOwned => saleId != null;

  bool get isTracked => settlementState == EntrySettlementState.tracked;

  /// What is still owed on a tracked deal; null for an unreviewed entry.
  MoneyRial? get remaining => isTracked ? amount - settled : null;

  @override
  bool operator ==(Object other) =>
      other is FinancialEntry &&
      other.id == id &&
      other.flockId == flockId &&
      other.category == category &&
      other.amount == amount &&
      other.direction == direction &&
      other.entryDate == entryDate &&
      other.paymentMethod == paymentMethod &&
      other.item == item &&
      other.note == note &&
      other.saleId == saleId &&
      other.dueDate == dueDate &&
      other.counterpartyId == counterpartyId &&
      other.settlementState == settlementState &&
      other.settled == settled;

  @override
  int get hashCode => Object.hash(
        id,
        flockId,
        category,
        amount,
        direction,
        entryDate,
        paymentMethod,
        item,
        note,
        saleId,
        dueDate,
        counterpartyId,
        settlementState,
        settled,
      );
}

final class FinanceSummary {
  const FinanceSummary({
    required this.totalExpenses,
    required this.totalIncome,
  });

  final MoneyRial totalExpenses;
  final MoneyRial totalIncome;

  MoneyRial get profit => totalIncome - totalExpenses;
}
