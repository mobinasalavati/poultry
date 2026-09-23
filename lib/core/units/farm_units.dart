enum FeedUnit { kilogram, gram, tonne }

enum WaterUnit { liter, milliliter }

/// Converts a farmer-typed feed amount in [unit] to canonical kilograms —
/// the unit `DailyFlockLogs.feedKg` is always stored in. Mirrors
/// `core/money/money.dart`'s displayToRial/rialToDisplay pattern.
double feedDisplayToKg(double amount, FeedUnit unit) {
  return switch (unit) {
    FeedUnit.kilogram => amount,
    FeedUnit.gram => amount / 1000,
    FeedUnit.tonne => amount * 1000,
  };
}

double feedKgToDisplay(double kg, FeedUnit unit) {
  return switch (unit) {
    FeedUnit.kilogram => kg,
    FeedUnit.gram => kg * 1000,
    FeedUnit.tonne => kg / 1000,
  };
}

/// Converts a farmer-typed water amount in [unit] to canonical liters — the
/// unit `DailyFlockLogs.waterLiters` is always stored in.
double waterDisplayToLiters(double amount, WaterUnit unit) {
  return switch (unit) {
    WaterUnit.liter => amount,
    WaterUnit.milliliter => amount / 1000,
  };
}

double waterLitersToDisplay(double liters, WaterUnit unit) {
  return switch (unit) {
    WaterUnit.liter => liters,
    WaterUnit.milliliter => liters * 1000,
  };
}

/// The unit's Persian name, for input labels.
String feedUnitLabel(FeedUnit unit) {
  return switch (unit) {
    FeedUnit.kilogram => 'کیلوگرم',
    FeedUnit.gram => 'گرم',
    FeedUnit.tonne => 'تن',
  };
}

/// The unit's Persian name, for input labels.
String waterUnitLabel(WaterUnit unit) {
  return switch (unit) {
    WaterUnit.liter => 'لیتر',
    WaterUnit.milliliter => 'میلی‌لیتر',
  };
}
