import '../../../core/money/money.dart';
import '../../../core/units/farm_units.dart';

final class OnboardingDraft {
  const OnboardingDraft({
    required this.displayName,
    required this.pin,
    required this.currencyUnit,
    required this.enableBiometric,
    this.feedUnit = FeedUnit.kilogram,
    this.waterUnit = WaterUnit.liter,
  });

  final String displayName;
  final String pin;
  final CurrencyUnit currencyUnit;
  final bool enableBiometric;
  final FeedUnit feedUnit;
  final WaterUnit waterUnit;
}

final class OnboardingResult {
  const OnboardingResult({
    required this.profileId,
    required this.databaseKey,
    required this.biometricEnabled,
  });

  final String profileId;
  final String databaseKey;
  final bool biometricEnabled;
}
