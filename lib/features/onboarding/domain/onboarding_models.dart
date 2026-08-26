import '../../../core/money/money.dart';

final class OnboardingDraft {
  const OnboardingDraft({
    required this.displayName,
    required this.pin,
    required this.currencyUnit,
    required this.enableBiometric,
  });

  final String displayName;
  final String pin;
  final CurrencyUnit currencyUnit;
  final bool enableBiometric;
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
