import 'dart:convert';
import 'dart:math';

import 'package:drift/drift.dart' show Value;
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/security/biometric_service.dart';
import '../../../core/security/key_store.dart';
import '../../../core/security/pin_service.dart';
import '../../authentication/application/auth_controller.dart';
import '../../farms/domain/farm_models.dart';
import '../domain/onboarding_models.dart';

final class OnboardingController {
  OnboardingController({
    required this.database,
    required this.keyStore,
    required this.pinService,
    required this.biometricService,
    Uuid? uuid,
  }) : _uuid = uuid ?? const Uuid();

  static const databaseKeyStorageKey = 'database.encryption_key';

  final AppDatabase database;
  final SecureKeyStore keyStore;
  final PinService pinService;
  final BiometricService biometricService;
  final Uuid _uuid;

  Future<OnboardingResult> initialize(OnboardingDraft draft) async {
    final displayName = draft.displayName.trim();
    if (displayName.isEmpty) {
      throw ArgumentError('نام مزرعه الزامی است');
    }

    final storedPin = await pinService.create(draft.pin);
    final databaseKey =
        await keyStore.read(databaseKeyStorageKey) ??
        base64Url.encode(
          List<int>.generate(32, (_) => Random.secure().nextInt(256)),
        );
    final biometricEnabled =
        draft.enableBiometric && await biometricService.isAvailable();
    final now = DateTime.now().toUtc();
    final profileId = _uuid.v4();

    await keyStore.write(databaseKeyStorageKey, databaseKey);
    await keyStore.write(AuthController.pinStorageKey, storedPin.serialized);
    final newFarmId = _uuid.v4();
    // One transaction: the profile and its first farm exist together or not
    // at all.
    await database.transaction(() async {
      // No profile exists yet, so a farm already in the table can only be the
      // default one a v2 -> v3 upgrade left for a never-onboarded install.
      // A lone one without flocks is taken over instead of adding a second.
      final existing = await database.select(database.farms).get();
      final adopted =
          existing.length == 1 &&
              (await (database.select(database.flocks)
                        ..where((f) => f.farmId.equals(existing.single.id))
                        ..limit(1))
                      .get())
                  .isEmpty
          ? existing.single.id
          : null;
      final farmId = adopted ?? newFarmId;
      await database
          .into(database.appProfiles)
          .insert(
            AppProfile(
              id: profileId,
              displayName: displayName,
              currencyUnit: draft.currencyUnit.name,
              feedUnit: draft.feedUnit.name,
              waterUnit: draft.waterUnit.name,
              locale: 'fa',
              biometricEnabled: biometricEnabled,
              createdAt: now,
              updatedAt: now,
              schemaVersion: 1,
              lastSelectedFarmId: farmId,
            ),
          );
      if (adopted != null) {
        await (database.update(
          database.farms,
        )..where((f) => f.id.equals(adopted))).write(
          FarmsCompanion(
            name: Value(normalizeFarmName(displayName)),
            updatedAt: Value(now),
          ),
        );
      } else {
        await database
            .into(database.farms)
            .insert(
              FarmsCompanion.insert(
                id: farmId,
                name: normalizeFarmName(displayName),
                kind: FarmKind.unspecified.storageValue,
                status: FarmStatus.active.storageValue,
                createdAt: now,
                updatedAt: now,
              ),
            );
      }
    });

    return OnboardingResult(
      profileId: profileId,
      databaseKey: databaseKey,
      biometricEnabled: biometricEnabled,
    );
  }
}
