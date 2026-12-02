import '../../../core/money/money.dart';
import '../../farms/domain/farm_models.dart';

enum FlockStatus { active, completed }

final class FlockId {
  const FlockId(this.value);

  final String value;

  @override
  bool operator ==(Object other) =>
      other is FlockId && other.value == value;

  @override
  int get hashCode => value.hashCode;
}

final class FlockDraft {
  const FlockDraft({
    required this.farmId,
    required this.name,
    required this.initialBirds,
    this.arrivalDate,
    this.notes,
  });

  final FarmId farmId;
  final String name;
  final int initialBirds;
  final DateTime? arrivalDate;
  final String? notes;
}

final class FlockCloseout {
  const FlockCloseout({
    required this.flockId,
    required this.closedAt,
    required this.soldBirds,
    this.soldKg,
  });

  final FlockId flockId;
  final DateTime closedAt;
  final int soldBirds;
  final double? soldKg;
}

/// What closing a cycle will record, computed from the sales, logs and
/// finance entries — nothing the farmer types in.
final class CloseoutPreview {
  const CloseoutPreview({
    required this.liveBirds,
    required this.soldBirds,
    required this.soldKg,
    required this.salesCount,
    required this.salesTotal,
    required this.totalExpenses,
    required this.totalIncome,
    required this.earliestCloseDate,
  });

  /// Birds still on the farm (initial − dead − sold). Closing needs 0.
  final int liveBirds;

  /// Σ birds over every sale of the cycle.
  final int soldBirds;

  /// Σ weights, only when there is at least one sale and every sale has a
  /// weight; otherwise null ("insufficient data", never a fabricated zero).
  final double? soldKg;
  final int salesCount;
  final MoneyRial salesTotal;
  final MoneyRial totalExpenses;
  final MoneyRial totalIncome;

  /// The latest of the arrival day, the last daily-log day and the last sale
  /// day, as a UTC day key. A cycle cannot be closed before it.
  final DateTime earliestCloseDate;
}

final class Flock {
  const Flock({
    required this.id,
    required this.farmId,
    required this.name,
    required this.initialBirds,
    required this.arrivalDate,
    required this.status,
  });

  final FlockId id;
  final FarmId farmId;
  final String name;
  final int initialBirds;
  final DateTime arrivalDate;
  final FlockStatus status;

  @override
  bool operator ==(Object other) =>
      other is Flock &&
      other.id == id &&
      other.farmId == farmId &&
      other.name == name &&
      other.initialBirds == initialBirds &&
      other.arrivalDate == arrivalDate &&
      other.status == status;

  @override
  int get hashCode => Object.hash(
        id,
        farmId,
        name,
        initialBirds,
        arrivalDate,
        status,
      );
}

final class FlockMetrics {
  const FlockMetrics({
    required this.liveBirds,
    required this.cumulativeMortality,
    required this.feedPerLiveBirdKg,
    required this.fcr,
  });

  final int liveBirds;
  final int cumulativeMortality;
  final double feedPerLiveBirdKg;
  final double? fcr;

  FlockMetrics copyWith({int? liveBirds}) => FlockMetrics(
        liveBirds: liveBirds ?? this.liveBirds,
        cumulativeMortality: cumulativeMortality,
        feedPerLiveBirdKg: feedPerLiveBirdKg,
        fcr: fcr,
      );
}
