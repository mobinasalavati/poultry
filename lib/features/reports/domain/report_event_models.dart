import '../../../core/money/money.dart';
import '../../flocks/domain/flock_models.dart';

/// One sale of a flock, as the karnameh reads it. [date] is the stored
/// `saleDate` (UTC); callers apply `reportDay` before bucketing.
final class ReportSale {
  const ReportSale({
    required this.flockId,
    required this.date,
    required this.birds,
    required this.amount,
  });

  final FlockId flockId;
  final DateTime date;
  final int birds;
  final MoneyRial amount;

  @override
  bool operator ==(Object other) =>
      other is ReportSale &&
      other.flockId == flockId &&
      other.date == date &&
      other.birds == birds &&
      other.amount == amount;

  @override
  int get hashCode => Object.hash(flockId, date, birds, amount);
}

/// A medication schedule item that was marked done.
final class ReportMedicationDone {
  const ReportMedicationDone({
    required this.flockId,
    required this.title,
    required this.scheduledAt,
    required this.completedAt,
  });

  final FlockId flockId;
  final String title;
  final DateTime scheduledAt;
  final DateTime completedAt;

  @override
  bool operator ==(Object other) =>
      other is ReportMedicationDone &&
      other.flockId == flockId &&
      other.title == title &&
      other.scheduledAt == scheduledAt &&
      other.completedAt == completedAt;

  @override
  int get hashCode => Object.hash(flockId, title, scheduledAt, completedAt);
}

/// The close-out of a flock and the day it was closed.
final class ReportCloseout {
  const ReportCloseout({required this.flockId, required this.closedAt});

  final FlockId flockId;
  final DateTime closedAt;

  @override
  bool operator ==(Object other) =>
      other is ReportCloseout &&
      other.flockId == flockId &&
      other.closedAt == closedAt;

  @override
  int get hashCode => Object.hash(flockId, closedAt);
}
