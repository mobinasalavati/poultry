import '../../../core/money/money.dart';
import 'finance_models.dart';

/// A receipt settles income deals, a payment settles expense deals.
enum SettlementDirection {
  receipt,
  payment;

  static SettlementDirection forEntry(FinanceDirection direction) =>
      switch (direction) {
        FinanceDirection.income => SettlementDirection.receipt,
        FinanceDirection.expense => SettlementDirection.payment,
      };

  FinanceDirection get entryDirection => switch (this) {
        SettlementDirection.receipt => FinanceDirection.income,
        SettlementDirection.payment => FinanceDirection.expense,
      };
}

final class Counterparty {
  const Counterparty({
    required this.id,
    required this.name,
    this.phone,
    this.note,
    this.archived = false,
  });

  final String id;
  final String name;
  final String? phone;
  final String? note;
  final bool archived;

  @override
  bool operator ==(Object other) =>
      other is Counterparty &&
      other.id == id &&
      other.name == name &&
      other.phone == phone &&
      other.note == note &&
      other.archived == archived;

  @override
  int get hashCode => Object.hash(id, name, phone, note, archived);
}

final class CounterpartyDraft {
  const CounterpartyDraft({required this.name, this.phone, this.note});

  final String name;
  final String? phone;
  final String? note;
}

final class SettlementAllocationDraft {
  const SettlementAllocationDraft({
    required this.entryId,
    required this.amount,
  });

  final String entryId;
  final MoneyRial amount;

  @override
  bool operator ==(Object other) =>
      other is SettlementAllocationDraft &&
      other.entryId == entryId &&
      other.amount == amount;

  @override
  int get hashCode => Object.hash(entryId, amount);
}

/// A settlement document to write. [amount] is the document's own amount, held
/// apart from the shares so a mismatch can be detected.
final class SettlementDraft {
  const SettlementDraft({
    required this.direction,
    required this.counterpartyId,
    required this.date,
    required this.amount,
    required this.method,
    required this.allocations,
    this.note,
  });

  final SettlementDirection direction;
  final String? counterpartyId;
  final DateTime date;
  final MoneyRial amount;
  final SettlementMethod method;
  final String? note;
  final List<SettlementAllocationDraft> allocations;
}

final class SettlementAllocation {
  const SettlementAllocation({required this.entryId, required this.amount});

  final String entryId;
  final MoneyRial amount;

  @override
  bool operator ==(Object other) =>
      other is SettlementAllocation &&
      other.entryId == entryId &&
      other.amount == amount;

  @override
  int get hashCode => Object.hash(entryId, amount);
}

final class Settlement {
  const Settlement({
    required this.id,
    required this.direction,
    required this.counterpartyId,
    required this.date,
    required this.amount,
    required this.method,
    required this.allocations,
    this.note,
    this.originEntryId,
  });

  final String id;
  final SettlementDirection direction;
  final String? counterpartyId;
  final DateTime date;
  final MoneyRial amount;
  final SettlementMethod method;
  final String? note;
  final String? originEntryId;
  final List<SettlementAllocation> allocations;

  @override
  bool operator ==(Object other) =>
      other is Settlement &&
      other.id == id &&
      other.direction == direction &&
      other.counterpartyId == counterpartyId &&
      other.date == date &&
      other.amount == amount &&
      other.method == method &&
      other.note == note &&
      other.originEntryId == originEntryId &&
      _sameAllocations(other.allocations, allocations);

  @override
  int get hashCode => Object.hash(
        id,
        direction,
        counterpartyId,
        date,
        amount,
        method,
        note,
        originEntryId,
        Object.hashAll(allocations),
      );

  static bool _sameAllocations(
    List<SettlementAllocation> a,
    List<SettlementAllocation> b,
  ) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

/// A tracked deal that still has a balance, with where it was made.
final class OpenDeal {
  const OpenDeal({
    required this.entry,
    required this.farmName,
    required this.flockName,
    required this.remaining,
  });

  final FinancialEntry entry;
  final String farmName;
  final String flockName;
  final MoneyRial remaining;
}

final class CounterpartyBalance {
  const CounterpartyBalance({
    required this.counterparty,
    required this.receivable,
    required this.payable,
  });

  final Counterparty counterparty;
  final MoneyRial receivable;
  final MoneyRial payable;

  @override
  bool operator ==(Object other) =>
      other is CounterpartyBalance &&
      other.counterparty == counterparty &&
      other.receivable == receivable &&
      other.payable == payable;

  @override
  int get hashCode => Object.hash(counterparty, receivable, payable);
}
