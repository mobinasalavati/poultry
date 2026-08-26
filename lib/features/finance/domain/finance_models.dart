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

final class FinanceSummary {
  const FinanceSummary({
    required this.totalExpenses,
    required this.totalIncome,
  });

  final MoneyRial totalExpenses;
  final MoneyRial totalIncome;

  MoneyRial get profit => totalIncome - totalExpenses;
}
