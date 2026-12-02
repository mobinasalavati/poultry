import '../../flocks/domain/flock_models.dart';
import 'farm_models.dart';

/// One farm with the numbers the farm list and selector show. Kept in its own
/// file so `flock_models.dart` and `farm_models.dart` never import each other.
final class FarmOverview {
  const FarmOverview({
    required this.farm,
    required this.activeFlock,
    required this.liveBirds,
    required this.flockCount,
  });

  final Farm farm;
  final Flock? activeFlock;

  /// `activeFlock.initialBirds` minus all recorded mortality, or null when
  /// the farm has no active flock.
  final int? liveBirds;
  final int flockCount;

  @override
  bool operator ==(Object other) =>
      other is FarmOverview &&
      other.farm == farm &&
      other.activeFlock == activeFlock &&
      other.liveBirds == liveBirds &&
      other.flockCount == flockCount;

  @override
  int get hashCode => Object.hash(farm, activeFlock, liveBirds, flockCount);
}
