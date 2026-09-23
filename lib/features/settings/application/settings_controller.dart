import 'package:drift/drift.dart' show Value;

import '../../../core/database/app_database.dart';
import '../../../core/money/money.dart';
import '../../../core/security/biometric_service.dart';
import '../../../core/units/farm_units.dart';

/// Single writer for the profile-level preferences surfaced on the settings
/// screen: the display currency unit, feed/water units, and the
/// biometric-unlock toggle.
///
/// Lives in `application/` as a plain-Dart controller (no Flutter/Riverpod) so
/// it can be exercised against a real Drift database in tests. Wired by hand in
/// `_AppSession.open()`.
final class SettingsController {
  SettingsController({required this.database, required this.biometricService});

  final AppDatabase database;
  final BiometricService biometricService;

  /// Persists the display currency. Returns false when no profile exists.
  Future<bool> updateCurrency(CurrencyUnit unit) async {
    final profile = await (database.select(database.appProfiles)..limit(1))
        .getSingleOrNull();
    if (profile == null) return false;
    await (database.update(database.appProfiles)
          ..where((row) => row.id.equals(profile.id)))
        .write(
      AppProfilesCompanion(
        currencyUnit: Value(unit.name),
        updatedAt: Value(DateTime.now().toUtc()),
      ),
    );
    return true;
  }

  /// Persists the feed display unit. Returns false when no profile exists.
  Future<bool> updateFeedUnit(FeedUnit unit) async {
    final profile = await (database.select(database.appProfiles)..limit(1))
        .getSingleOrNull();
    if (profile == null) return false;
    await (database.update(database.appProfiles)
          ..where((row) => row.id.equals(profile.id)))
        .write(
      AppProfilesCompanion(
        feedUnit: Value(unit.name),
        updatedAt: Value(DateTime.now().toUtc()),
      ),
    );
    return true;
  }

  /// Persists the water display unit. Returns false when no profile exists.
  Future<bool> updateWaterUnit(WaterUnit unit) async {
    final profile = await (database.select(database.appProfiles)..limit(1))
        .getSingleOrNull();
    if (profile == null) return false;
    await (database.update(database.appProfiles)
          ..where((row) => row.id.equals(profile.id)))
        .write(
      AppProfilesCompanion(
        waterUnit: Value(unit.name),
        updatedAt: Value(DateTime.now().toUtc()),
      ),
    );
    return true;
  }

  /// Persists the biometric preference. Returns false when biometrics are
  /// unavailable on this device or no profile exists.
  Future<bool> updateBiometric(bool enabled) async {
    if (enabled && !await biometricService.isAvailable()) {
      return false;
    }
    final profile = await (database.select(database.appProfiles)..limit(1))
        .getSingleOrNull();
    if (profile == null) return false;
    await (database.update(database.appProfiles)
          ..where((row) => row.id.equals(profile.id)))
        .write(
      AppProfilesCompanion(
        biometricEnabled: Value(enabled),
        updatedAt: Value(DateTime.now().toUtc()),
      ),
    );
    return true;
  }
}
