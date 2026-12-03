import '../../../core/money/money.dart';
import '../../finance/domain/finance_models.dart';
import '../../flocks/domain/flock_models.dart';

/// Category of the income entry a sale owns. It is the same text the finance
/// form already suggests, so a sale reads like today's manual income.
const saleIncomeCategory = 'فروش مرغ';

/// What the farmer enters for one sale. `date` is a UTC calendar day (callers
/// apply `calendarDay` to a picked date first).
final class SaleDraft {
  const SaleDraft({
    required this.flockId,
    required this.date,
    required this.birds,
    required this.totalAmount,
    this.totalWeightKg,
    this.note,
    this.adoptEntryId,
    this.settlement,
    this.dueDate,
  });

  final FlockId flockId;
  final DateTime date;
  final int birds;
  final double? totalWeightKg;
  final MoneyRial totalAmount;
  final String? note;

  /// Who bought and what was received today. Null writes an unreviewed entry
  /// (and is ignored when the sale adopts an existing entry).
  final DealSettlement? settlement;

  /// When the balance is due (a calendar day; applied with `calendarDay`).
  final DateTime? dueDate;

  /// When set, the sale takes over this existing unlinked income entry of the
  /// flock instead of creating a new one (its amount becomes the sale amount).
  final String? adoptEntryId;
}

final class Sale {
  const Sale({
    required this.id,
    required this.flockId,
    required this.date,
    required this.birds,
    required this.totalAmount,
    required this.financialEntryId,
    this.totalWeightKg,
    this.entryAdopted = false,
    this.note,
    this.counterpartyId,
    this.dueDate,
    this.settlementState = EntrySettlementState.unreviewed,
    this.settled = const MoneyRial(0),
  });

  final String id;
  final FlockId flockId;
  final DateTime date;
  final int birds;
  final double? totalWeightKg;
  final MoneyRial totalAmount;
  final String financialEntryId;
  final bool entryAdopted;
  final String? note;
  final String? counterpartyId;
  final DateTime? dueDate;
  final EntrySettlementState settlementState;

  /// Sum of the receipts allocated to this sale's income entry.
  final MoneyRial settled;

  /// What the buyer still owes; null while the entry is unreviewed.
  MoneyRial? get remaining =>
      settlementState == EntrySettlementState.tracked
          ? totalAmount - settled
          : null;

  /// Price per kilogram in whole rial; null without a usable weight.
  MoneyRial? get pricePerKg {
    final weight = totalWeightKg;
    if (weight == null || weight <= 0) return null;
    return MoneyRial((totalAmount.value / weight).round());
  }

  @override
  bool operator ==(Object other) =>
      other is Sale &&
      other.id == id &&
      other.flockId == flockId &&
      other.date == date &&
      other.birds == birds &&
      other.totalWeightKg == totalWeightKg &&
      other.totalAmount.value == totalAmount.value &&
      other.financialEntryId == financialEntryId &&
      other.entryAdopted == entryAdopted &&
      other.note == note &&
      other.counterpartyId == counterpartyId &&
      other.dueDate == dueDate &&
      other.settlementState == settlementState &&
      other.settled == settled;

  @override
  int get hashCode => Object.hash(
        id,
        flockId,
        date,
        birds,
        totalWeightKg,
        totalAmount.value,
        financialEntryId,
        entryAdopted,
        note,
        counterpartyId,
        dueDate,
        settlementState,
        settled,
      );
}
