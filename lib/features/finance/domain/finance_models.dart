import '../../../core/money/money.dart';
import '../../flocks/domain/flock_models.dart';

enum FinanceDirection { expense, income }

enum PaymentMethod { cash, check, credit, other }

final class FinancialEntryDraft {
  const FinancialEntryDraft({
    required this.flockId,
    required this.category,
    this.item,
    required this.amount,
    required this.direction,
    required this.entryDate,
    required this.paymentMethod,
    this.dueDate,
    this.note,
  });

  final FlockId flockId;
  final String category;
  final String? item;
  final MoneyRial amount;
  final FinanceDirection direction;
  final DateTime entryDate;
  final PaymentMethod paymentMethod;
  final DateTime? dueDate;
  final String? note;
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

  bool get isSaleOwned => saleId != null;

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
      other.saleId == saleId;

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
