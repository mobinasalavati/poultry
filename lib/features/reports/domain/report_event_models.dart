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

/// The kinds of marker on the karnameh timeline. Declaration order is the
/// marker order ج پ ف و ت.
enum ReportEventKind { arrival, closeout, sale, medication, highMortality }

/// One marker on the karnameh timeline.
final class ReportEvent {
  const ReportEvent({
    required this.kind,
    required this.day,
    required this.bucket,
    required this.flockId,
    this.farmName,
    this.count,
    this.amount,
    this.title,
    this.scheduledDay,
  });

  final ReportEventKind kind;

  /// Local midnight of the event's calendar day.
  final DateTime day;
  final int bucket;
  final FlockId flockId;

  /// The farm's name (farm and cycle events carry it); null only when the
  /// name is empty.
  final String? farmName;

  /// Initial birds (arrival), birds sold (sale) or dead birds (high mortality).
  final int? count;

  /// Sale only.
  final MoneyRial? amount;

  /// Medication only.
  final String? title;

  /// Medication only, and only when it differs from [day] (local midnight).
  final DateTime? scheduledDay;

  @override
  bool operator ==(Object other) =>
      other is ReportEvent &&
      other.kind == kind &&
      other.day == day &&
      other.bucket == bucket &&
      other.flockId == flockId &&
      other.farmName == farmName &&
      other.count == count &&
      other.amount == amount &&
      other.title == title &&
      other.scheduledDay == scheduledDay;

  @override
  int get hashCode => Object.hash(
    kind,
    day,
    bucket,
    flockId,
    farmName,
    count,
    amount,
    title,
    scheduledDay,
  );
}

/// The «تعداد» line of the karnameh.
final class KarnamehSummary {
  const KarnamehSummary({
    required this.recordedDays,
    required this.activeDays,
    required this.sales,
    required this.medications,
    required this.expenses,
  });

  final int recordedDays;
  final int activeDays;
  final int sales;
  final int medications;
  final int expenses;

  @override
  bool operator ==(Object other) =>
      other is KarnamehSummary &&
      other.recordedDays == recordedDays &&
      other.activeDays == activeDays &&
      other.sales == sales &&
      other.medications == medications &&
      other.expenses == expenses;

  @override
  int get hashCode =>
      Object.hash(recordedDays, activeDays, sales, medications, expenses);
}

/// The karnameh of a report: its summary and its sorted timeline events.
final class ReportKarnameh {
  const ReportKarnameh({required this.summary, required this.events});

  final KarnamehSummary summary;
  final List<ReportEvent> events;

  @override
  bool operator ==(Object other) {
    if (other is! ReportKarnameh || other.summary != summary) return false;
    if (other.events.length != events.length) return false;
    for (var i = 0; i < events.length; i++) {
      if (other.events[i] != events[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(summary, Object.hashAll(events));
}
