import 'dart:convert';
import 'dart:math';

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
    final farmId = _uuid.v4();
    // One transaction: the profile and its first farm exist together or not
    // at all.
    await database.transaction(() async {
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
    });

    return OnboardingResult(
      profileId: profileId,
      databaseKey: databaseKey,
      biometricEnabled: biometricEnabled,
    );
  }
}
