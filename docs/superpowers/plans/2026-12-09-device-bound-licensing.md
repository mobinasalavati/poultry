# Device-Bound Offline Licensing Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Enforce offline, device-bound Ed25519 licensing for direct-APK distribution using an installation ID stored in `SecureKeyStore`, full transfer-token activation, an embedded public key, a maintainer CLI issuer, and a backup-export escape hatch behind the gate.

**Architecture:** `LicensePayload` and `TransferPayload` bump to `formatVersion: 2` with a mandatory `installationId` on licenses and a deterministic sorted-key `canonicalJsonEncode` (UTC ISO-8601 `.000Z` timestamps). `InstallationIdStore` persists a per-install UUID v4 in `FlutterSecureKeyStore`; `LicenseVerifier` enforces device binding and 64-byte signature length on both licenses and transfer tokens; `LocalLicenseRepository` validates both credential types and exposes `hasValidActivation()`. `resolveStartupRoute` in `lib/app/app.dart` gates `AppShell` behind `StartupRoute.licenseActivation` while keeping PIN/biometric lock ahead of existing farm data and exposing `BackupScreen` from `LicenseActivationScreen` whenever a profile already exists.

**Tech Stack:** Flutter, Dart 3.13+, `cryptography` (Ed25519), `flutter_secure_storage`, `uuid`, manual DI in `_AppSession.open()` (`lib/app/app.dart`), `flutter_test`.

**Context Documents:** `docs/decisions/2026-09-09-licensing.md` (Option B), `docs/superpowers/specs/2026-08-11-broiler-farm-app-design.md` §8.

## Global Constraints

- License state (`lib/core/licensing/`) is stored separately from farm data in `SecureKeyStore`; a license failure or missing license must never block or delete farm data, and backup export must stay reachable when `hasProfile == true`.
- The APK embeds ONLY the 32-byte Ed25519 public verification key (`lib/core/licensing/licensing_config.dart`). Never commit any private signing key or static test keypair to the repository; signing CLI code stays under `tool/` and is never imported from `lib/`.
- All user-facing Persian text under `lib/features/*/presentation/` must be named constants in `lib/app/app_strings.dart` (no inline Persian string literals in presentation widgets).
- Reuse `lib/app/design/` components and tokens (`Section`, `PrimaryAction`, `AppSpacing`, `AppColors`, `AppTypography`).
- Strict analyzer rules (`strict-casts`, `strict-inference`, `strict-raw-types`) apply to `lib/`, `test/`, and `tool/`.
- Manual DI wiring only in `_AppSession.open()` (`lib/app/app.dart`); do not introduce new Riverpod providers.
- Do not run `dart format` on whole directories; format only changed files, and never use `git add -A` (keep untracked `AGENTS.md` untouched).
- Commit messages follow Conventional Commits (`feat(licensing): ...`, `refactor(licensing): ...`, `docs(licensing): ...`).
- Note for Windows sandboxed terminals: if `flutter.bat`/`dart.bat` hangs on `flutter.bat.lock`, invoke `dart.exe` and `flutter_tools.snapshot` directly with `--suppress-analytics` and `--no-pub`.

---

## File Map

- Modify: `lib/core/licensing/license_models.dart` — bump `formatVersion` to `2`, add `canonicalJsonEncode`, add `installationId` to `LicensePayload`, validate `formatVersion` in `fromJson`, normalize base64url signatures, add `TransferPayload.copyWith`/`fromJson`, `SignedTransferToken` serialization, and `ActivationCredential` parser.
- Create: `lib/core/licensing/installation_id_store.dart` — generates and persists a UUID v4 `installationId` in `SecureKeyStore`.
- Modify: `lib/core/licensing/license_verifier.dart` — enforce 64-byte signature length guard, `signed.payload.installationId == installationId` in `verifyLicense`, and align `verifyTransferToken` input hygiene (remove clock-skew `now.isBefore(issuedAt)` trap, guard empty IDs and `activationAllowance <= 0` with `invalidPayload`).
- Modify: `lib/core/licensing/license_repository.dart` — expose `installationId`, add `activateTransfer`, `async activateCode`, and `hasValidActivation()` on `LicenseRepository` / `LocalLicenseRepository`.
- Create: `lib/core/licensing/licensing_config.dart` — reads `POULTRY_LICENSE_PUBLIC_KEY` (`--dart-define` or post-ceremony default) and validates a 32-byte Ed25519 `SimplePublicKey`.
- Create: `tool/license_cli.dart` — maintainer CLI (`keygen`, `issue`, `transfer`) with strict flag validation and exit code `64` on invalid arguments/files.
- Modify: `lib/app/app_strings.dart` — add Persian strings for installation ID display/copy, localized verification status errors, and backup-export escape hatch.
- Modify: `lib/features/licensing/presentation/license_activation_screen.dart` — accept `LicenseRepository`, show/copy `installationId` (LTR), activate both license and transfer codes, guard `_busy`, invoke `onActivated`, and expose optional `onOpenBackup` button.
- Modify: `lib/app/app.dart` — add `StartupRoute.licenseActivation`, update `resolveStartupRoute` and its doc comment, wire `InstallationIdStore` + `LocalLicenseRepository` in `_AppSession.open()`, and route `_StartupContentState` with backup-export access when `hasProfile == true`.
- Modify: `docs/decisions/2026-09-09-licensing.md` — add Option B decision adoption section, canonical wire format spec, and answers to Open Questions 1–3 (including v1 transfer/recovery workflow without old-phone deactivation tokens).
- Modify: `docs/release-checklist.md` — add key-ceremony, device-bound activation, transfer recovery, unlicensed backup export, and `android:allowBackup` / `EncryptedSharedPreferences` checks.
- Tests:
  - Create: `test/core/licensing/license_models_test.dart`
  - Create: `test/core/licensing/installation_id_store_test.dart`
  - Create: `test/core/licensing/licensing_config_test.dart`
  - Create: `test/core/licensing/license_cli_test.dart`
  - Modify: `test/core/licensing/license_verifier_test.dart`
  - Modify: `test/core/licensing/license_repository_test.dart`
  - Modify: `test/features/licensing/license_activation_screen_test.dart`
  - Modify: `test/app/app_startup_test.dart`
  - Modify: `test/integration_full_v1_flow_test.dart`

---

### Task 1: Canonical JSON, Format v2, Device-Bound `LicensePayload`, and Transfer Serialization

**Files:**
- Modify: `lib/core/licensing/license_models.dart:1-130`
- Modify: `test/core/licensing/license_verifier_test.dart:18-41`
- Modify: `test/core/licensing/license_repository_test.dart:21-69`
- Modify: `test/features/licensing/license_activation_screen_test.dart:15-25`
- Modify: `test/integration_full_v1_flow_test.dart:86-96`
- Test: `test/core/licensing/license_models_test.dart`

**Interfaces:**
- Produces in `lib/core/licensing/license_models.dart`:
  - `const int currentLicenseFormatVersion = 2;`
  - `String canonicalJsonEncode(Object? value)`
  - `LicensePayload` with `required String installationId` (and updated `copyWith`, `toJson`, `fromJson`)
  - `TransferPayload` with `copyWith` and `factory TransferPayload.fromJson(Map<String, dynamic> json)`
  - `SignedTransferToken` with `copyWith`, `toJson()`, `String get serialized`, `factory SignedTransferToken.fromSerialized(String value)`
  - `sealed class ActivationCredential` with `LicenseCredential(this.license)` and `TransferCredential(this.token)`, plus `static ActivationCredential parse(String raw)`

- [ ] **Step 1: Write failing tests for canonical JSON wire vector, formatVersion validation, device-bound payload, and transfer token serialization**

Create `test/core/licensing/license_models_test.dart`:

```dart
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/licensing/license_models.dart';

void main() {
  test('canonicalJsonEncode matches fixed wire byte vector with sorted keys', () {
    final payload = LicensePayload(
      licenseId: 'lic-1',
      productId: 'broiler-farm-v1',
      customerReference: 'cust-1',
      installationId: 'inst-1',
      entitlement: 'full',
      issuedAt: DateTime.utc(2026, 1, 1),
      activationAllowance: 1,
    );

    const expectedWire =
        '{"activationAllowance":1,"customerReference":"cust-1",'
        '"entitlement":"full","expiresAt":null,"formatVersion":2,'
        '"installationId":"inst-1","issuedAt":"2026-01-01T00:00:00.000Z",'
        '"licenseId":"lic-1","productId":"broiler-farm-v1"}';

    expect(payload.canonicalJson, expectedWire);
    expect(utf8.encode(payload.canonicalJson), utf8.encode(expectedWire));
  });

  test('canonicalJsonEncode sorts nested maps recursively', () {
    final encoded = canonicalJsonEncode(<String, Object?>{
      'z': <String, Object?>{'b': 2, 'a': 1},
      'a': [
        <String, Object?>{'d': 4, 'c': 3},
      ],
    });
    expect(encoded, '{"a":[{"c":3,"d":4}],"z":{"a":1,"b":2}}');
  });

  test('LicensePayload.fromJson rejects missing or mismatched formatVersion', () {
    final valid = LicensePayload(
      licenseId: 'lic-1',
      productId: 'broiler-farm-v1',
      customerReference: 'cust-1',
      installationId: 'inst-1',
      entitlement: 'full',
      issuedAt: DateTime.utc(2026, 1, 1),
      activationAllowance: 1,
    ).toJson();

    expect(
      () => LicensePayload.fromJson({...valid, 'formatVersion': 1}),
      throwsFormatException,
    );
    expect(
      () => LicensePayload.fromJson({...valid}..remove('formatVersion')),
      throwsFormatException,
    );
  });

  test('SignedTransferToken round-trips through serialized JSON and unpadded base64url', () {
    final token = SignedTransferToken(
      payload: TransferPayload(
        licenseId: 'lic-1',
        destinationInstallationId: 'inst-2',
        issuedAt: DateTime.utc(2026, 1, 2),
        activationAllowance: 1,
      ),
      signature: const [1, 2, 3, 4],
    );

    final decoded = SignedTransferToken.fromSerialized(token.serialized);
    expect(decoded.payload.licenseId, 'lic-1');
    expect(decoded.payload.destinationInstallationId, 'inst-2');
    expect(decoded.payload.issuedAt, DateTime.utc(2026, 1, 2));
    expect(decoded.payload.activationAllowance, 1);
    expect(decoded.signature, const [1, 2, 3, 4]);

    final unpaddedJson = jsonEncode(<String, Object?>{
      'payload': token.payload.toJson(),
      'signature': base64Url.encode(const [1, 2, 3, 4]).replaceAll('=', ''),
    });
    expect(
      SignedTransferToken.fromSerialized(unpaddedJson).signature,
      const [1, 2, 3, 4],
    );
  });

  test('ActivationCredential.parse distinguishes license and transfer payloads', () {
    final license = SignedLicense(
      payload: LicensePayload(
        licenseId: 'lic-1',
        productId: 'broiler-farm-v1',
        customerReference: 'cust-1',
        installationId: 'inst-1',
        entitlement: 'full',
        issuedAt: DateTime.utc(2026, 1, 1),
        activationAllowance: 1,
      ),
      signature: const [1, 2, 3],
    );
    final transfer = SignedTransferToken(
      payload: TransferPayload(
        licenseId: 'lic-1',
        destinationInstallationId: 'inst-2',
        issuedAt: DateTime.utc(2026, 1, 2),
        activationAllowance: 1,
      ),
      signature: const [4, 5, 6],
    );

    expect(
      ActivationCredential.parse(license.serialized),
      isA<LicenseCredential>(),
    );
    expect(
      ActivationCredential.parse(transfer.serialized),
      isA<TransferCredential>(),
    );
    expect(
      () => ActivationCredential.parse('{"payload":{},"signature":""}'),
      throwsFormatException,
    );
  });
}
```

- [ ] **Step 2: Run the new test file to verify it fails**

Run: `flutter test --no-pub test/core/licensing/license_models_test.dart`
Expected: FAIL because `installationId`, `currentLicenseFormatVersion`, `SignedTransferToken.serialized`, and `ActivationCredential` do not exist yet.

- [ ] **Step 3: Implement `lib/core/licensing/license_models.dart` and update existing `LicensePayload(...)` test call sites**

Replace `lib/core/licensing/license_models.dart`:

```dart
import 'dart:collection';
import 'dart:convert';

const int currentLicenseFormatVersion = 2;

/// Encodes JSON deterministically with recursively sorted object keys and no
/// insignificant whitespace. Timestamps in payloads use UTC ISO-8601 with
/// millisecond precision (`DateTime.toUtc().toIso8601String()`, ending in
/// `.000Z` or `.sssZ`), so external issuers must emit the exact same format.
String canonicalJsonEncode(Object? value) => jsonEncode(_canonicalize(value));

Object? _canonicalize(Object? value) {
  if (value is Map) {
    final sorted = SplayTreeMap<String, Object?>();
    for (final entry in value.entries) {
      sorted[entry.key.toString()] = _canonicalize(entry.value);
    }
    return sorted;
  }
  if (value is List) {
    return value.map<Object?>(_canonicalize).toList(growable: false);
  }
  return value;
}

void _requireFormatVersion(Map<String, dynamic> json) {
  final version = json['formatVersion'];
  if (version is! int || version != currentLicenseFormatVersion) {
    throw FormatException('Unsupported license formatVersion: $version');
  }
}

List<int> _decodeBase64Url(String raw) =>
    base64Url.decode(base64Url.normalize(raw.trim()));

final class LicensePayload {
  const LicensePayload({
    required this.licenseId,
    required this.productId,
    required this.customerReference,
    required this.installationId,
    required this.entitlement,
    required this.issuedAt,
    required this.activationAllowance,
    this.expiresAt,
  });

  final String licenseId;
  final String productId;
  final String customerReference;
  final String installationId;
  final String entitlement;
  final DateTime issuedAt;
  final int activationAllowance;
  final DateTime? expiresAt;

  LicensePayload copyWith({
    String? licenseId,
    String? productId,
    String? customerReference,
    String? installationId,
    String? entitlement,
    DateTime? issuedAt,
    int? activationAllowance,
    DateTime? expiresAt,
  }) {
    return LicensePayload(
      licenseId: licenseId ?? this.licenseId,
      productId: productId ?? this.productId,
      customerReference: customerReference ?? this.customerReference,
      installationId: installationId ?? this.installationId,
      entitlement: entitlement ?? this.entitlement,
      issuedAt: issuedAt ?? this.issuedAt,
      activationAllowance: activationAllowance ?? this.activationAllowance,
      expiresAt: expiresAt ?? this.expiresAt,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
        'formatVersion': currentLicenseFormatVersion,
        'licenseId': licenseId,
        'productId': productId,
        'customerReference': customerReference,
        'installationId': installationId,
        'entitlement': entitlement,
        'issuedAt': issuedAt.toUtc().toIso8601String(),
        'activationAllowance': activationAllowance,
        'expiresAt': expiresAt?.toUtc().toIso8601String(),
      };

  String get canonicalJson => canonicalJsonEncode(toJson());

  factory LicensePayload.fromJson(Map<String, dynamic> json) {
    _requireFormatVersion(json);
    final licenseId = json['licenseId'];
    final productId = json['productId'];
    final customerReference = json['customerReference'];
    final installationId = json['installationId'];
    final entitlement = json['entitlement'];
    final issuedAt = json['issuedAt'];
    final activationAllowance = json['activationAllowance'];
    final expiresAt = json['expiresAt'];
    if (licenseId is! String ||
        productId is! String ||
        customerReference is! String ||
        installationId is! String ||
        entitlement is! String ||
        issuedAt is! String ||
        activationAllowance is! int ||
        expiresAt is! String?) {
      throw const FormatException('Invalid license payload fields');
    }
    return LicensePayload(
      licenseId: licenseId,
      productId: productId,
      customerReference: customerReference,
      installationId: installationId,
      entitlement: entitlement,
      issuedAt: DateTime.parse(issuedAt).toUtc(),
      activationAllowance: activationAllowance,
      expiresAt: expiresAt == null ? null : DateTime.parse(expiresAt).toUtc(),
    );
  }
}

final class SignedLicense {
  const SignedLicense({required this.payload, required this.signature});

  final LicensePayload payload;
  final List<int> signature;

  SignedLicense copyWith({LicensePayload? payload, List<int>? signature}) {
    return SignedLicense(
      payload: payload ?? this.payload,
      signature: signature ?? this.signature,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
        'payload': payload.toJson(),
        'signature': base64Url.encode(signature),
      };

  String get serialized => jsonEncode(toJson());

  factory SignedLicense.fromSerialized(String value) {
    final decoded = jsonDecode(value);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid signed license envelope');
    }
    final rawPayload = decoded['payload'];
    final rawSignature = decoded['signature'];
    if (rawPayload is! Map || rawSignature is! String) {
      throw const FormatException('Invalid signed license envelope');
    }
    return SignedLicense(
      payload: LicensePayload.fromJson(Map<String, dynamic>.from(rawPayload)),
      signature: _decodeBase64Url(rawSignature),
    );
  }
}

final class TransferPayload {
  const TransferPayload({
    required this.licenseId,
    required this.destinationInstallationId,
    required this.issuedAt,
    required this.activationAllowance,
  });

  final String licenseId;
  final String destinationInstallationId;
  final DateTime issuedAt;
  final int activationAllowance;

  TransferPayload copyWith({
    String? licenseId,
    String? destinationInstallationId,
    DateTime? issuedAt,
    int? activationAllowance,
  }) {
    return TransferPayload(
      licenseId: licenseId ?? this.licenseId,
      destinationInstallationId:
          destinationInstallationId ?? this.destinationInstallationId,
      issuedAt: issuedAt ?? this.issuedAt,
      activationAllowance: activationAllowance ?? this.activationAllowance,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
        'formatVersion': currentLicenseFormatVersion,
        'licenseId': licenseId,
        'destinationInstallationId': destinationInstallationId,
        'issuedAt': issuedAt.toUtc().toIso8601String(),
        'activationAllowance': activationAllowance,
      };

  String get canonicalJson => canonicalJsonEncode(toJson());

  factory TransferPayload.fromJson(Map<String, dynamic> json) {
    _requireFormatVersion(json);
    final licenseId = json['licenseId'];
    final destinationInstallationId = json['destinationInstallationId'];
    final issuedAt = json['issuedAt'];
    final activationAllowance = json['activationAllowance'];
    if (licenseId is! String ||
        destinationInstallationId is! String ||
        issuedAt is! String ||
        activationAllowance is! int) {
      throw const FormatException('Invalid transfer payload fields');
    }
    return TransferPayload(
      licenseId: licenseId,
      destinationInstallationId: destinationInstallationId,
      issuedAt: DateTime.parse(issuedAt).toUtc(),
      activationAllowance: activationAllowance,
    );
  }
}

final class SignedTransferToken {
  const SignedTransferToken({required this.payload, required this.signature});

  final TransferPayload payload;
  final List<int> signature;

  SignedTransferToken copyWith({
    TransferPayload? payload,
    List<int>? signature,
  }) {
    return SignedTransferToken(
      payload: payload ?? this.payload,
      signature: signature ?? this.signature,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
        'payload': payload.toJson(),
        'signature': base64Url.encode(signature),
      };

  String get serialized => jsonEncode(toJson());

  factory SignedTransferToken.fromSerialized(String value) {
    final decoded = jsonDecode(value);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid signed transfer envelope');
    }
    final rawPayload = decoded['payload'];
    final rawSignature = decoded['signature'];
    if (rawPayload is! Map || rawSignature is! String) {
      throw const FormatException('Invalid signed transfer envelope');
    }
    return SignedTransferToken(
      payload: TransferPayload.fromJson(Map<String, dynamic>.from(rawPayload)),
      signature: _decodeBase64Url(rawSignature),
    );
  }
}

sealed class ActivationCredential {
  const ActivationCredential();

  static ActivationCredential parse(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid activation envelope');
    }
    final rawPayload = decoded['payload'];
    final rawSignature = decoded['signature'];
    if (rawPayload is! Map || rawSignature is! String) {
      throw const FormatException('Invalid activation envelope');
    }
    final payloadMap = Map<String, dynamic>.from(rawPayload);
    final signature = _decodeBase64Url(rawSignature);
    if (payloadMap.containsKey('destinationInstallationId')) {
      return TransferCredential(
        SignedTransferToken(
          payload: TransferPayload.fromJson(payloadMap),
          signature: signature,
        ),
      );
    }
    return LicenseCredential(
      SignedLicense(
        payload: LicensePayload.fromJson(payloadMap),
        signature: signature,
      ),
    );
  }
}

final class LicenseCredential extends ActivationCredential {
  const LicenseCredential(this.license);

  final SignedLicense license;
}

final class TransferCredential extends ActivationCredential {
  const TransferCredential(this.token);

  final SignedTransferToken token;
}
```

Update existing `LicensePayload(...)` constructor calls in:
- `test/core/licensing/license_verifier_test.dart` (`installationId: 'device-a'`)
- `test/core/licensing/license_repository_test.dart` (`installationId: 'device-a'`)
- `test/features/licensing/license_activation_screen_test.dart` (`installationId: 'device-a'`)
- `test/integration_full_v1_flow_test.dart` (`installationId: 'integration-device'`)

- [ ] **Step 4: Run licensing and integration tests to verify they pass**

Run:
`flutter test --no-pub test/core/licensing/ test/features/licensing/ test/integration_full_v1_flow_test.dart`
Expected: PASS (all tests green).

- [ ] **Step 5: Commit**

```bash
dart format lib/core/licensing/license_models.dart test/core/licensing/ test/features/licensing/ test/integration_full_v1_flow_test.dart
git add lib/core/licensing/license_models.dart test/core/licensing/ test/features/licensing/ test/integration_full_v1_flow_test.dart
git commit -m "feat(licensing): bind LicensePayload to installationId with canonical v2 JSON"
```

---

### Task 2: Device Binding in Verifier, `InstallationIdStore`, and Repository Activation Checks

**Files:**
- Create: `lib/core/licensing/installation_id_store.dart`
- Modify: `lib/core/licensing/license_verifier.dart:30-91`
- Modify: `lib/core/licensing/license_repository.dart:1-51`
- Modify: `test/core/licensing/license_verifier_test.dart:32-88`
- Modify: `test/core/licensing/license_repository_test.dart:10-70`
- Test: `test/core/licensing/installation_id_store_test.dart`

**Interfaces:**
- Produces in `lib/core/licensing/installation_id_store.dart`:
  - `final class InstallationIdStore { const InstallationIdStore(this.keyStore, {Uuid? uuid}); static const String storageKey = 'license.installation_id'; Future<String> getOrCreate(); }`
- Modifies `LicenseVerifier` in `lib/core/licensing/license_verifier.dart`:
  - Both `verifyLicense` and `verifyTransferToken` guard `signature.length != 64 -> invalidSignature`, guard blank IDs / `activationAllowance <= 0 -> invalidPayload`, enforce device ID equality (`wrongInstallation`), and avoid rejecting valid transfer tokens on offline clock skew (`now.isBefore(issuedAt)` removed).
- Modifies `LicenseRepository` / `LocalLicenseRepository` in `lib/core/licensing/license_repository.dart`:
  - `String get installationId;`
  - `Future<LicenseVerificationResult> activate(SignedLicense license);`
  - `Future<LicenseVerificationResult> activateTransfer(SignedTransferToken token);`
  - `Future<LicenseVerificationResult> activateCode(String raw);` (`async`)
  - `Future<SignedLicense?> current();` (returns `null` when activated solely via a transfer token; `hasValidActivation()` covers both)
  - `Future<bool> hasValidActivation();`

- [ ] **Step 1: Write failing tests for `InstallationIdStore`, verifier edge cases, transfer activation, and `hasValidActivation`**

Create `test/core/licensing/installation_id_store_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/licensing/installation_id_store.dart';
import '../../support/fakes.dart';

void main() {
  test('generates and persists a stable installationId once', () async {
    final keyStore = FakeKeyStore();
    final store = InstallationIdStore(keyStore);

    final first = await store.getOrCreate();
    final second = await store.getOrCreate();

    expect(first, isNotEmpty);
    expect(second, first);
    expect(await keyStore.read(InstallationIdStore.storageKey), first);
  });

  test('replaces blank stored value with a fresh installationId', () async {
    final keyStore = FakeKeyStore();
    await keyStore.write(InstallationIdStore.storageKey, '   ');
    final store = InstallationIdStore(keyStore);

    final id = await store.getOrCreate();

    expect(id.trim(), isNotEmpty);
  });
}
```

Add to `test/core/licensing/license_verifier_test.dart`:

```dart
  test('rejects license issued for another installation', () async {
    final signed = await issueLicense(payload(), signingKey);
    final result = await LicenseVerifier(verificationKey).verifyLicense(
      signed,
      installationId: 'device-other',
      now: DateTime.utc(2026, 1, 2),
    );

    expect(result.status, LicenseVerificationStatus.wrongInstallation);
  });

  test('rejects expired license and non-positive allowance', () async {
    final expired = await issueLicense(
      payload().copyWith(expiresAt: DateTime.utc(2026, 1, 1)),
      signingKey,
    );
    expect(
      (await LicenseVerifier(verificationKey).verifyLicense(
        expired,
        installationId: 'device-a',
        now: DateTime.utc(2026, 1, 1),
      ))
          .status,
      LicenseVerificationStatus.expired,
    );

    final zeroAllowance = await issueLicense(
      payload().copyWith(activationAllowance: 0),
      signingKey,
    );
    expect(
      (await LicenseVerifier(verificationKey).verifyLicense(
        zeroAllowance,
        installationId: 'device-a',
        now: DateTime.utc(2026, 1, 2),
      ))
          .status,
      LicenseVerificationStatus.invalidPayload,
    );
  });

  test('rejects wrong-length signatures cleanly without throwing StateError', () async {
    final signed = await issueLicense(payload(), signingKey);
    final emptySig = signed.copyWith(signature: const []);
    final shortSig = signed.copyWith(signature: const [1, 2, 3]);

    final verifier = LicenseVerifier(verificationKey);
    expect(
      (await verifier.verifyLicense(
        emptySig,
        installationId: 'device-a',
        now: DateTime.utc(2026, 1, 2),
      ))
          .status,
      LicenseVerificationStatus.invalidSignature,
    );
    expect(
      (await verifier.verifyLicense(
        shortSig,
        installationId: 'device-a',
        now: DateTime.utc(2026, 1, 2),
      ))
          .status,
      LicenseVerificationStatus.invalidSignature,
    );

    final token = await issueTransferToken(
      TransferPayload(
        licenseId: 'license-1',
        destinationInstallationId: 'device-b',
        issuedAt: DateTime.utc(2026, 1, 2),
        activationAllowance: 1,
      ),
      signingKey,
    );
    expect(
      (await verifier.verifyTransferToken(
        token.copyWith(signature: const [1, 2, 3]),
        installationId: 'device-b',
        now: DateTime.utc(2026, 1, 3),
      ))
          .status,
      LicenseVerificationStatus.invalidSignature,
    );
  });

  test('transfer token rejects blank IDs, mismatched device, and tolerates offline clock skew', () async {
    final token = await issueTransferToken(
      TransferPayload(
        licenseId: 'license-1',
        destinationInstallationId: 'device-b',
        issuedAt: DateTime.utc(2026, 1, 2, 12),
        activationAllowance: 1,
      ),
      signingKey,
    );
    final verifier = LicenseVerifier(verificationKey);

    expect(
      (await verifier.verifyTransferToken(
        token,
        installationId: 'device-b',
        now: DateTime.utc(2026, 1, 2, 11),
      ))
          .isValid,
      isTrue,
    );
    expect(
      (await verifier.verifyTransferToken(
        token,
        installationId: 'device-c',
        now: DateTime.utc(2026, 1, 3),
      ))
          .status,
      LicenseVerificationStatus.wrongInstallation,
    );
    expect(
      (await verifier.verifyTransferToken(
        token,
        installationId: '   ',
        now: DateTime.utc(2026, 1, 3),
      ))
          .status,
      LicenseVerificationStatus.invalidPayload,
    );
  });
```

Add to `test/core/licensing/license_repository_test.dart`:

```dart
  test('hasValidActivation returns false when empty or tampered and true when valid', () async {
    final algorithm = Ed25519();
    final key = await algorithm.newKeyPair();
    final publicKey = await key.extractPublicKey();
    final store = FakeKeyStore();
    final repository = LocalLicenseRepository(
      keyStore: store,
      verifier: LicenseVerifier(publicKey),
      installationId: 'device-a',
      now: () => DateTime.utc(2026, 1, 2),
    );

    expect(await repository.hasValidActivation(), isFalse);

    final valid = await issueLicense(
      LicensePayload(
        licenseId: 'license-1',
        productId: 'broiler-farm-v1',
        customerReference: 'customer-1',
        installationId: 'device-a',
        entitlement: 'full',
        issuedAt: DateTime.utc(2026, 1, 1),
        activationAllowance: 1,
      ),
      key,
    );
    await repository.activateCode(valid.serialized);
    expect(await repository.hasValidActivation(), isTrue);

    await store.write(LocalLicenseRepository.storageKey, 'corrupted-json');
    expect(await repository.hasValidActivation(), isFalse);

    final shortSigLicense = valid.copyWith(signature: const [1, 2, 3]);
    await store.write(LocalLicenseRepository.storageKey, shortSigLicense.serialized);
    expect(await repository.hasValidActivation(), isFalse);
  });

  test('activates with a signed transfer token and preserves it across failed activation', () async {
    final algorithm = Ed25519();
    final key = await algorithm.newKeyPair();
    final publicKey = await key.extractPublicKey();
    final store = FakeKeyStore();
    final repository = LocalLicenseRepository(
      keyStore: store,
      verifier: LicenseVerifier(publicKey),
      installationId: 'device-b',
      now: () => DateTime.utc(2026, 1, 3),
    );
    final token = await issueTransferToken(
      TransferPayload(
        licenseId: 'license-1',
        destinationInstallationId: 'device-b',
        issuedAt: DateTime.utc(2026, 1, 2),
        activationAllowance: 1,
      ),
      key,
    );

    final result = await repository.activateCode(token.serialized);

    expect(result.isValid, isTrue);
    expect(await repository.hasValidActivation(), isTrue);
    expect(await repository.current(), isNull);

    final wrongToken = await issueTransferToken(
      TransferPayload(
        licenseId: 'license-2',
        destinationInstallationId: 'device-other',
        issuedAt: DateTime.utc(2026, 1, 2),
        activationAllowance: 1,
      ),
      key,
    );
    final failed = await repository.activateTransfer(wrongToken);
    expect(failed.status, LicenseVerificationStatus.wrongInstallation);
    expect(await repository.hasValidActivation(), isTrue);
  });

  test('activateCode rejects malformed input asynchronously', () async {
    final algorithm = Ed25519();
    final key = await algorithm.newKeyPair();
    final repository = LocalLicenseRepository(
      keyStore: FakeKeyStore(),
      verifier: LicenseVerifier(await key.extractPublicKey()),
      installationId: 'device-a',
    );

    await expectLater(
      repository.activateCode('not-json'),
      throwsFormatException,
    );
  });
```

- [ ] **Step 2: Run tests to verify failure**

Run: `flutter test --no-pub test/core/licensing/`
Expected: FAIL (`installation_id_store.dart` missing, `wrongInstallation` / `invalidSignature` length guards missing, `activateCode`/`hasValidActivation` undefined).

- [ ] **Step 3: Implement `InstallationIdStore`, update `LicenseVerifier` and `LocalLicenseRepository`**

Create `lib/core/licensing/installation_id_store.dart`:

```dart
import 'package:uuid/uuid.dart';

import '../security/key_store.dart';

final class InstallationIdStore {
  const InstallationIdStore(this.keyStore, {Uuid? uuid}) : _uuid = uuid;

  static const storageKey = 'license.installation_id';

  final SecureKeyStore keyStore;
  final Uuid? _uuid;

  Future<String> getOrCreate() async {
    final existing = await keyStore.read(storageKey);
    if (existing != null && existing.trim().isNotEmpty) {
      return existing;
    }
    final generated = (_uuid ?? const Uuid()).v4();
    await keyStore.write(storageKey, generated);
    return generated;
  }
}
```

Replace `lib/core/licensing/license_verifier.dart`:

```dart
import 'dart:convert';

import 'package:cryptography/cryptography.dart';

import 'license_models.dart';

enum LicenseVerificationStatus {
  valid,
  invalidSignature,
  unsupportedEntitlement,
  expired,
  invalidPayload,
  wrongInstallation,
}

final class LicenseVerificationResult {
  const LicenseVerificationResult(this.status);

  final LicenseVerificationStatus status;

  bool get isValid => status == LicenseVerificationStatus.valid;
}

final class LicenseVerifier {
  LicenseVerifier(this.verificationKey);

  static const int _ed25519SignatureLength = 64;

  final SimplePublicKey verificationKey;
  final Ed25519 _algorithm = Ed25519();

  Future<LicenseVerificationResult> verifyLicense(
    SignedLicense signed, {
    required String installationId,
    required DateTime now,
  }) async {
    if (installationId.trim().isEmpty ||
        signed.payload.installationId.trim().isEmpty ||
        signed.payload.licenseId.trim().isEmpty ||
        signed.payload.activationAllowance <= 0) {
      return const LicenseVerificationResult(
        LicenseVerificationStatus.invalidPayload,
      );
    }
    if (signed.payload.installationId != installationId) {
      return const LicenseVerificationResult(
        LicenseVerificationStatus.wrongInstallation,
      );
    }
    if (signed.payload.entitlement != 'full') {
      return const LicenseVerificationResult(
        LicenseVerificationStatus.unsupportedEntitlement,
      );
    }
    if (signed.payload.expiresAt != null &&
        !now.toUtc().isBefore(signed.payload.expiresAt!.toUtc())) {
      return const LicenseVerificationResult(LicenseVerificationStatus.expired);
    }
    if (signed.signature.length != _ed25519SignatureLength) {
      return const LicenseVerificationResult(
        LicenseVerificationStatus.invalidSignature,
      );
    }

    final valid = await _algorithm.verify(
      utf8.encode(signed.payload.canonicalJson),
      signature: Signature(
        signed.signature,
        publicKey: verificationKey,
      ),
    );
    return LicenseVerificationResult(
      valid
          ? LicenseVerificationStatus.valid
          : LicenseVerificationStatus.invalidSignature,
    );
  }

  Future<LicenseVerificationResult> verifyTransferToken(
    SignedTransferToken signed, {
    required String installationId,
    required DateTime now,
  }) async {
    if (installationId.trim().isEmpty ||
        signed.payload.destinationInstallationId.trim().isEmpty ||
        signed.payload.licenseId.trim().isEmpty ||
        signed.payload.activationAllowance <= 0) {
      return const LicenseVerificationResult(
        LicenseVerificationStatus.invalidPayload,
      );
    }
    if (signed.payload.destinationInstallationId != installationId) {
      return const LicenseVerificationResult(
        LicenseVerificationStatus.wrongInstallation,
      );
    }
    if (signed.signature.length != _ed25519SignatureLength) {
      return const LicenseVerificationResult(
        LicenseVerificationStatus.invalidSignature,
      );
    }

    final valid = await _algorithm.verify(
      utf8.encode(signed.payload.canonicalJson),
      signature: Signature(
        signed.signature,
        publicKey: verificationKey,
      ),
    );
    return LicenseVerificationResult(
      valid
          ? LicenseVerificationStatus.valid
          : LicenseVerificationStatus.invalidSignature,
    );
  }
}
```

Replace `lib/core/licensing/license_repository.dart`:

```dart
import '../security/key_store.dart';
import 'license_models.dart';
import 'license_verifier.dart';

abstract interface class LicenseRepository {
  String get installationId;

  Future<LicenseVerificationResult> activate(SignedLicense license);

  Future<LicenseVerificationResult> activateTransfer(SignedTransferToken token);

  Future<LicenseVerificationResult> activateCode(String raw);

  Future<SignedLicense?> current();

  Future<bool> hasValidActivation();
}

final class LocalLicenseRepository implements LicenseRepository {
  LocalLicenseRepository({
    required this.keyStore,
    required this.verifier,
    required this.installationId,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  static const storageKey = 'license.signed';
  static const transferStorageKey = 'license.transfer';

  final SecureKeyStore keyStore;
  final LicenseVerifier verifier;
  @override
  final String installationId;
  final DateTime Function() _now;

  @override
  Future<LicenseVerificationResult> activate(SignedLicense license) async {
    final result = await verifier.verifyLicense(
      license,
      installationId: installationId,
      now: _now().toUtc(),
    );
    if (result.isValid) {
      await keyStore.write(storageKey, license.serialized);
      await keyStore.delete(transferStorageKey);
    }
    return result;
  }

  @override
  Future<LicenseVerificationResult> activateTransfer(
    SignedTransferToken token,
  ) async {
    final result = await verifier.verifyTransferToken(
      token,
      installationId: installationId,
      now: _now().toUtc(),
    );
    if (result.isValid) {
      await keyStore.write(transferStorageKey, token.serialized);
      await keyStore.delete(storageKey);
    }
    return result;
  }

  @override
  Future<LicenseVerificationResult> activateCode(String raw) async {
    final credential = ActivationCredential.parse(raw);
    return switch (credential) {
      LicenseCredential(:final license) => await activate(license),
      TransferCredential(:final token) => await activateTransfer(token),
    };
  }

  /// Returns the stored full license when activated via `activate`, or `null`
  /// when unlicensed or activated via `activateTransfer`. Use
  /// [hasValidActivation] to check whether the device is currently unlocked.
  @override
  Future<SignedLicense?> current() async {
    final serialized = await keyStore.read(storageKey);
    if (serialized == null) {
      return null;
    }
    try {
      return SignedLicense.fromSerialized(serialized);
    } on FormatException {
      return null;
    }
  }

  @override
  Future<bool> hasValidActivation() async {
    final now = _now().toUtc();
    final license = await current();
    if (license != null) {
      final result = await verifier.verifyLicense(
        license,
        installationId: installationId,
        now: now,
      );
      if (result.isValid) return true;
    }
    final rawTransfer = await keyStore.read(transferStorageKey);
    if (rawTransfer == null) return false;
    try {
      final token = SignedTransferToken.fromSerialized(rawTransfer);
      final result = await verifier.verifyTransferToken(
        token,
        installationId: installationId,
        now: now,
      );
      return result.isValid;
    } on FormatException {
      return false;
    }
  }
}
```

- [ ] **Step 4: Run licensing tests to verify pass**

Run: `flutter test --no-pub test/core/licensing/`
Expected: PASS (all tests in `test/core/licensing/` pass).

- [ ] **Step 5: Commit**

```bash
dart format lib/core/licensing/ test/core/licensing/
git add lib/core/licensing/installation_id_store.dart lib/core/licensing/license_verifier.dart lib/core/licensing/license_repository.dart test/core/licensing/
git commit -m "feat(licensing): enforce device binding and transfer activation in repository"
```

---

### Task 3: Maintainer CLI (`tool/license_cli.dart`), Public Key Config (`licensing_config.dart`), and Human Key Ceremony

**Files:**
- Create: `tool/license_cli.dart`
- Create: `lib/core/licensing/licensing_config.dart`
- Test: `test/core/licensing/licensing_config_test.dart`
- Test: `test/core/licensing/license_cli_test.dart`

**Interfaces:**
- Produces in `lib/core/licensing/licensing_config.dart`:
  - `const String embeddedLicensePublicKeyBase64` (injected at build via `--dart-define=POULTRY_LICENSE_PUBLIC_KEY=...` or populated by the human maintainer during the release key ceremony — NEVER commit a private seed)
  - `SimplePublicKey embeddedLicensePublicKey({String? overrideBase64})` (throws `StateError` on empty, non-base64, or non-32-byte key)
- Produces in `tool/license_cli.dart`:
  - `Future<int> runLicenseCli(List<String> args, {required StringSink out, required StringSink err, Map<String, String>? environment, DateTime Function()? now})`
  - `Future<void> main(List<String> args)`

- [ ] **Step 1: Write failing tests for `licensing_config.dart` and `tool/license_cli.dart`**

Create `test/core/licensing/licensing_config_test.dart`:

```dart
import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/licensing/licensing_config.dart';

void main() {
  test('embeddedLicensePublicKey decodes a valid 32-byte Ed25519 key', () async {
    final keyPair = await Ed25519().newKeyPair();
    final publicKey = await keyPair.extractPublicKey();
    final parsed = embeddedLicensePublicKey(
      overrideBase64: base64Url.encode(publicKey.bytes),
    );
    expect(parsed.type, KeyPairType.ed25519);
    expect(parsed.bytes, publicKey.bytes);
  });

  test('embeddedLicensePublicKey rejects empty, malformed, or wrong-length keys with StateError', () {
    expect(
      () => embeddedLicensePublicKey(overrideBase64: ''),
      throwsStateError,
    );
    expect(
      () => embeddedLicensePublicKey(overrideBase64: '!!!not-base64!!!'),
      throwsStateError,
    );
    expect(
      () => embeddedLicensePublicKey(
        overrideBase64: base64Url.encode(const [1, 2, 3]),
      ),
      throwsStateError,
    );
  });
}
```

Create `test/core/licensing/license_cli_test.dart`:

```dart
import 'dart:convert';
import 'dart:io';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/licensing/license_models.dart';
import 'package:poultryfarm/core/licensing/license_verifier.dart';

import '../../../tool/license_cli.dart';

void main() {
  test('keygen prints 32-byte seed and public key', () async {
    final out = StringBuffer();
    final err = StringBuffer();
    final code = await runLicenseCli(['keygen'], out: out, err: err);

    expect(code, 0);
    expect(err.toString(), isEmpty);
    final lines = out.toString().trim().split('\n');
    expect(lines.length, 2);
    final seedB64 = lines[0].split('=').last.trim();
    final pubB64 = lines[1].split('=').last.trim();
    expect(base64Url.decode(seedB64).length, 32);
    expect(base64Url.decode(pubB64).length, 32);
  });

  test('issue with --days and transfer with --key-file produce verifiable codes', () async {
    final algorithm = Ed25519();
    final keyPair = await algorithm.newKeyPair();
    final seed = await keyPair.extractPrivateKeyBytes();
    final publicKey = await keyPair.extractPublicKey();
    final env = {'POULTRY_LICENSE_SIGNING_KEY': base64Url.encode(seed)};

    final issueOut = StringBuffer();
    final issueErr = StringBuffer();
    final issueCode = await runLicenseCli(
      [
        'issue',
        '--license-id',
        'lic-100',
        '--customer',
        'farmer-ali',
        '--installation-id',
        'inst-phone-1',
        '--days=30',
      ],
      out: issueOut,
      err: issueErr,
      environment: env,
      now: () => DateTime.utc(2026, 2, 1),
    );
    expect(issueCode, 0);
    expect(issueErr.toString(), isEmpty);

    final signed = SignedLicense.fromSerialized(issueOut.toString().trim());
    expect(signed.payload.expiresAt, DateTime.utc(2026, 3, 3));
    final verifier = LicenseVerifier(publicKey);
    expect(
      (await verifier.verifyLicense(
        signed,
        installationId: 'inst-phone-1',
        now: DateTime.utc(2026, 2, 2),
      ))
          .isValid,
      isTrue,
    );

    final tempDir = await Directory.systemTemp.createTemp('license_cli_test_');
    addTearDown(() => tempDir.delete(recursive: true));
    final keyFile = File('${tempDir.path}/seed.txt');
    await keyFile.writeAsString(base64Url.encode(seed));

    final transferOut = StringBuffer();
    final transferErr = StringBuffer();
    final transferCode = await runLicenseCli(
      [
        'transfer',
        '--key-file',
        keyFile.path,
        '--license-id',
        'lic-100',
        '--destination-installation-id',
        'inst-phone-2',
      ],
      out: transferOut,
      err: transferErr,
      now: () => DateTime.utc(2026, 2, 3),
    );
    expect(transferCode, 0);
    expect(transferErr.toString(), isEmpty);

    final token = SignedTransferToken.fromSerialized(transferOut.toString().trim());
    expect(
      (await verifier.verifyTransferToken(
        token,
        installationId: 'inst-phone-2',
        now: DateTime.utc(2026, 2, 4),
      ))
          .isValid,
      isTrue,
    );
  });

  test('returns exit code 64 on invalid flags, bad numbers, missing key, or bad file', () async {
    final algorithm = Ed25519();
    final keyPair = await algorithm.newKeyPair();
    final seed = await keyPair.extractPrivateKeyBytes();
    final env = {'POULTRY_LICENSE_SIGNING_KEY': base64Url.encode(seed)};

    for (final args in <List<String>>[
      [],
      ['unknown'],
      ['issue', '--license-id'],
      ['issue', '--unknown', 'x'],
      ['issue', '--license-id', '', '--customer', 'c', '--installation-id', 'd'],
      [
        'issue',
        '--license-id',
        'l',
        '--customer',
        'c',
        '--installation-id',
        'd',
        '--days',
        '0',
      ],
      [
        'issue',
        '--license-id',
        'l',
        '--customer',
        'c',
        '--installation-id',
        'd',
        '--days',
        'abc',
      ],
      [
        'transfer',
        '--license-id',
        'l',
        '--destination-installation-id',
        'd',
        '--key-file',
        'missing_seed_file.txt',
      ],
    ]) {
      final out = StringBuffer();
      final err = StringBuffer();
      final code = await runLicenseCli(
        args,
        out: out,
        err: err,
        environment: args.contains('--key-file') ? const {} : env,
      );
      expect(code, 64, reason: 'args=$args should fail with usage error');
      expect(err.toString(), isNotEmpty);
    }
  });
}
```

- [ ] **Step 2: Run tests to verify failure**

Run: `flutter test --no-pub test/core/licensing/licensing_config_test.dart test/core/licensing/license_cli_test.dart`
Expected: FAIL because neither `licensing_config.dart` nor `tool/license_cli.dart` exists yet.

- [ ] **Step 3: Implement `tool/license_cli.dart` and `lib/core/licensing/licensing_config.dart`**

Create `tool/license_cli.dart`:

```dart
import 'dart:convert';
import 'dart:io';

import 'package:cryptography/cryptography.dart';
import 'package:poultryfarm/core/licensing/license_models.dart';

import 'license_issuer.dart';

Future<void> main(List<String> args) async {
  exitCode = await runLicenseCli(
    args,
    out: stdout,
    err: stderr,
    environment: Platform.environment,
  );
}

Future<int> runLicenseCli(
  List<String> args, {
  required StringSink out,
  required StringSink err,
  Map<String, String>? environment,
  DateTime Function()? now,
}) async {
  if (args.isEmpty) {
    err.writeln('Usage: license_cli.dart <keygen|issue|transfer> [options]');
    return 64;
  }
  final env = environment ?? const <String, String>{};
  final clock = now ?? DateTime.now;
  final command = args.first;
  final allowed = switch (command) {
    'keygen' => const <String>{},
    'issue' => const <String>{
      'key-file',
      'license-id',
      'customer',
      'installation-id',
      'product-id',
      'entitlement',
      'activation-allowance',
      'days',
    },
    'transfer' => const <String>{
      'key-file',
      'license-id',
      'destination-installation-id',
      'activation-allowance',
    },
    _ => null,
  };
  if (allowed == null) {
    err.writeln('Unknown command: $command');
    return 64;
  }

  final flags = _parseFlags(args.skip(1), allowed: allowed, err: err);
  if (flags == null) return 64;

  switch (command) {
    case 'keygen':
      final algorithm = Ed25519();
      final keyPair = await algorithm.newKeyPair();
      final seed = await keyPair.extractPrivateKeyBytes();
      final publicKey = await keyPair.extractPublicKey();
      out.writeln('SIGNING_SEED=${base64Url.encode(seed)}');
      out.writeln('PUBLIC_KEY=${base64Url.encode(publicKey.bytes)}');
      return 0;

    case 'issue':
      final keyPair = await _loadSigningKey(flags, env, err);
      if (keyPair == null) return 64;
      final licenseId = _requireNonEmpty(flags['license-id'], 'license-id', err);
      final customer = _requireNonEmpty(flags['customer'], 'customer', err);
      final installationId =
          _requireNonEmpty(flags['installation-id'], 'installation-id', err);
      if (licenseId == null || customer == null || installationId == null) {
        return 64;
      }
      final allowance = _parsePositiveInt(
        flags['activation-allowance'] ?? '1',
        'activation-allowance',
        err,
      );
      if (allowance == null) return 64;
      final daysRaw = flags['days'];
      int? days;
      if (daysRaw != null) {
        days = _parsePositiveInt(daysRaw, 'days', err);
        if (days == null) return 64;
      }
      final issuedAt = clock().toUtc();
      final expiresAt =
          days == null ? null : issuedAt.add(Duration(days: days));
      final signed = await issueLicense(
        LicensePayload(
          licenseId: licenseId,
          productId: flags['product-id'] ?? 'broiler-farm-v1',
          customerReference: customer,
          installationId: installationId,
          entitlement: flags['entitlement'] ?? 'full',
          issuedAt: issuedAt,
          activationAllowance: allowance,
          expiresAt: expiresAt,
        ),
        keyPair,
      );
      out.writeln(signed.serialized);
      return 0;

    case 'transfer':
      final keyPair = await _loadSigningKey(flags, env, err);
      if (keyPair == null) return 64;
      final licenseId = _requireNonEmpty(flags['license-id'], 'license-id', err);
      final destination = _requireNonEmpty(
        flags['destination-installation-id'],
        'destination-installation-id',
        err,
      );
      if (licenseId == null || destination == null) return 64;
      final allowance = _parsePositiveInt(
        flags['activation-allowance'] ?? '1',
        'activation-allowance',
        err,
      );
      if (allowance == null) return 64;
      final token = await issueTransferToken(
        TransferPayload(
          licenseId: licenseId,
          destinationInstallationId: destination,
          issuedAt: clock().toUtc(),
          activationAllowance: allowance,
        ),
        keyPair,
      );
      out.writeln(token.serialized);
      return 0;

    default:
      err.writeln('Unknown command: $command');
      return 64;
  }
}

Map<String, String>? _parseFlags(
  Iterable<String> args, {
  required Set<String> allowed,
  required StringSink err,
}) {
  final result = <String, String>{};
  final list = args.toList(growable: false);
  for (var i = 0; i < list.length; i++) {
    final arg = list[i];
    if (!arg.startsWith('--')) {
      err.writeln('Unexpected positional argument: $arg');
      return null;
    }
    final eqIndex = arg.indexOf('=');
    final String name;
    final String value;
    if (eqIndex != -1) {
      name = arg.substring(2, eqIndex);
      value = arg.substring(eqIndex + 1);
    } else {
      name = arg.substring(2);
      if (i + 1 >= list.length) {
        err.writeln('Missing value for --$name');
        return null;
      }
      value = list[++i];
      if (value.startsWith('--')) {
        err.writeln('Missing value for --$name (got $value)');
        return null;
      }
    }
    if (!allowed.contains(name)) {
      err.writeln('Unknown flag: --$name');
      return null;
    }
    result[name] = value;
  }
  return result;
}

String? _requireNonEmpty(String? raw, String name, StringSink err) {
  if (raw == null || raw.trim().isEmpty) {
    err.writeln('Missing or empty required flag: --$name');
    return null;
  }
  return raw.trim();
}

int? _parsePositiveInt(String raw, String name, StringSink err) {
  final parsed = int.tryParse(raw);
  if (parsed == null || parsed <= 0) {
    err.writeln('--$name must be a positive integer (got "$raw")');
    return null;
  }
  return parsed;
}

Future<SimpleKeyPair?> _loadSigningKey(
  Map<String, String> flags,
  Map<String, String> env,
  StringSink err,
) async {
  var raw = env['POULTRY_LICENSE_SIGNING_KEY'];
  final keyFile = flags['key-file'];
  if ((raw == null || raw.trim().isEmpty) && keyFile != null) {
    try {
      raw = await File(keyFile).readAsString();
    } on FileSystemException catch (error) {
      err.writeln('Unable to read signing key file: $error');
      return null;
    }
  }
  if (raw == null || raw.trim().isEmpty) {
    err.writeln(
      'Provide signing key via POULTRY_LICENSE_SIGNING_KEY or --key-file.',
    );
    return null;
  }
  try {
    final seed = base64Url.decode(base64Url.normalize(raw.trim()));
    if (seed.length != 32) {
      err.writeln('Signing seed must decode to 32 bytes.');
      return null;
    }
    return Ed25519().newKeyPairFromSeed(seed);
  } on FormatException catch (error) {
    err.writeln('Invalid base64url signing seed: $error');
    return null;
  }
}
```

Create `lib/core/licensing/licensing_config.dart`:

```dart
import 'dart:convert';

import 'package:cryptography/cryptography.dart';

/// Base64url-encoded 32-byte Ed25519 public verification key.
///
/// Supply via `--dart-define=POULTRY_LICENSE_PUBLIC_KEY=...` for builds or
/// populate `defaultValue` during the human release key ceremony. Never store a
/// private signing seed in the repository.
const String embeddedLicensePublicKeyBase64 = String.fromEnvironment(
  'POULTRY_LICENSE_PUBLIC_KEY',
);

SimplePublicKey embeddedLicensePublicKey({String? overrideBase64}) {
  final encoded = (overrideBase64 ?? embeddedLicensePublicKeyBase64).trim();
  if (encoded.isEmpty) {
    throw StateError(
      'Embedded license public key is not configured '
      '(set POULTRY_LICENSE_PUBLIC_KEY or run the release key ceremony).',
    );
  }
  final List<int> bytes;
  try {
    bytes = base64Url.decode(base64Url.normalize(encoded));
  } on FormatException catch (error) {
    throw StateError('Embedded license public key is not valid base64url: $error');
  }
  if (bytes.length != 32) {
    throw StateError(
      'Embedded license public key must decode to 32 bytes, got ${bytes.length}',
    );
  }
  return SimplePublicKey(bytes, type: KeyPairType.ed25519);
}
```

- [ ] **Step 4: Run tests and analyzer**

Run:
`flutter test --no-pub test/core/licensing/`
`flutter analyze --no-pub`
Expected: PASS and `No issues found!`.

- [ ] **Step 5: Human Key Ceremony Checkpoint (DO NOT run by an automated subagent)**

Before building or launching the app in release/production:
1. The human maintainer runs `dart run tool/license_cli.dart keygen` on their own secure machine.
2. Save `SIGNING_SEED=...` in the maintainer's offline encrypted vault/password manager (never commit it to git and never paste it into agent transcripts).
3. Either pass `--dart-define=POULTRY_LICENSE_PUBLIC_KEY=<PUBLIC_KEY>` to `flutter build apk` / `flutter run`, OR record ONLY the public key `<PUBLIC_KEY>` as `defaultValue:` in `lib/core/licensing/licensing_config.dart` and add a test asserting `embeddedLicensePublicKey().bytes.length == 32`.

- [ ] **Step 6: Commit**

```bash
dart format lib/core/licensing/licensing_config.dart tool/license_cli.dart test/core/licensing/
git add lib/core/licensing/licensing_config.dart tool/license_cli.dart test/core/licensing/licensing_config_test.dart test/core/licensing/license_cli_test.dart
git commit -m "feat(licensing): add maintainer CLI issuer and public key configuration"
```

---

### Task 4: Update `LicenseActivationScreen` (Installation ID, Transfer Codes, Persian Errors, Backup Escape Hatch)

**Files:**
- Modify: `lib/app/app_strings.dart:468-479`
- Modify: `lib/features/licensing/presentation/license_activation_screen.dart:1-102`
- Modify: `test/features/licensing/license_activation_screen_test.dart:1-44`

**Interfaces:**
- Produces in `lib/features/licensing/presentation/license_activation_screen.dart`:
  - `LicenseActivationScreen({required LicenseRepository repository, required VoidCallback onActivated, VoidCallback? onOpenBackup, super.key})`
- Produces in `lib/app/app_strings.dart`:
  - `licenseInstallationSectionTitle`, `licenseInstallationHint`, `licenseCopyInstallationIdAction`, `licenseInstallationCopiedSnackbar`
  - `licenseInvalidSignatureMessage`, `licenseUnsupportedEntitlementMessage`, `licenseExpiredMessage`, `licenseWrongInstallationMessage`
  - `licenseBackupSectionTitle`, `licenseBackupHint`, `licenseBackupAction`

- [ ] **Step 1: Write failing widget tests for `LicenseActivationScreen`**

Replace `test/features/licensing/license_activation_screen_test.dart`:

```dart
import 'package:cryptography/cryptography.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app_strings.dart';
import 'package:poultryfarm/core/licensing/license_models.dart';
import 'package:poultryfarm/core/licensing/license_repository.dart';
import 'package:poultryfarm/core/licensing/license_verifier.dart';
import 'package:poultryfarm/features/licensing/presentation/license_activation_screen.dart';
import '../../../tool/license_issuer.dart';
import '../../support/fakes.dart';

void main() {
  testWidgets('activates a valid signed license offline and invokes callback',
      (tester) async {
    final algorithm = Ed25519();
    final key = await algorithm.newKeyPair();
    final signed = await issueLicense(
      LicensePayload(
        licenseId: 'license-1',
        productId: 'broiler-farm-v1',
        customerReference: 'customer-1',
        installationId: 'device-a',
        entitlement: 'full',
        issuedAt: DateTime.utc(2026, 1, 1),
        activationAllowance: 1,
      ),
      key,
    );
    final repository = LocalLicenseRepository(
      keyStore: FakeKeyStore(),
      verifier: LicenseVerifier(await key.extractPublicKey()),
      installationId: 'device-a',
      now: () => DateTime.utc(2026, 1, 2),
    );
    var activated = false;

    await tester.pumpWidget(
      MaterialApp(
        home: LicenseActivationScreen(
          repository: repository,
          onActivated: () => activated = true,
        ),
      ),
    );

    expect(find.text('device-a'), findsOneWidget);
    await tester.enterText(find.byType(TextField), signed.serialized);
    await tester.ensureVisible(find.text(AppStrings.licenseActivationAction));
    await tester.tap(find.text(AppStrings.licenseActivationAction));
    await tester.pump();

    expect(activated, isTrue);
    expect(find.text(AppStrings.licenseActivationSuccessMessage), findsOneWidget);
    expect(await repository.hasValidActivation(), isTrue);
  });

  testWidgets('activates with a valid transfer token and shows Persian error on wrong device',
      (tester) async {
    final algorithm = Ed25519();
    final key = await algorithm.newKeyPair();
    final wrongLicense = await issueLicense(
      LicensePayload(
        licenseId: 'license-1',
        productId: 'broiler-farm-v1',
        customerReference: 'customer-1',
        installationId: 'other-device',
        entitlement: 'full',
        issuedAt: DateTime.utc(2026, 1, 1),
        activationAllowance: 1,
      ),
      key,
    );
    final token = await issueTransferToken(
      TransferPayload(
        licenseId: 'license-1',
        destinationInstallationId: 'device-b',
        issuedAt: DateTime.utc(2026, 1, 2),
        activationAllowance: 1,
      ),
      key,
    );
    final repository = LocalLicenseRepository(
      keyStore: FakeKeyStore(),
      verifier: LicenseVerifier(await key.extractPublicKey()),
      installationId: 'device-b',
      now: () => DateTime.utc(2026, 1, 3),
    );
    var activated = false;

    await tester.pumpWidget(
      MaterialApp(
        home: LicenseActivationScreen(
          repository: repository,
          onActivated: () => activated = true,
        ),
      ),
    );

    await tester.enterText(find.byType(TextField), wrongLicense.serialized);
    await tester.ensureVisible(find.text(AppStrings.licenseActivationAction));
    await tester.tap(find.text(AppStrings.licenseActivationAction));
    await tester.pump();

    expect(activated, isFalse);
    expect(find.text(AppStrings.licenseWrongInstallationMessage), findsOneWidget);

    await tester.enterText(find.byType(TextField), token.serialized);
    await tester.ensureVisible(find.text(AppStrings.licenseActivationAction));
    await tester.tap(find.text(AppStrings.licenseActivationAction));
    await tester.pump();

    expect(activated, isTrue);
    expect(await repository.hasValidActivation(), isTrue);
  });

  testWidgets('exposes backup export escape hatch when callback is supplied',
      (tester) async {
    final algorithm = Ed25519();
    final key = await algorithm.newKeyPair();
    final repository = LocalLicenseRepository(
      keyStore: FakeKeyStore(),
      verifier: LicenseVerifier(await key.extractPublicKey()),
      installationId: 'device-a',
    );
    var backupOpened = false;

    String? copiedText;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copiedText = (call.arguments as Map<dynamic, dynamic>)['text'] as String?;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: LicenseActivationScreen(
          repository: repository,
          onActivated: () {},
          onOpenBackup: () => backupOpened = true,
        ),
      ),
    );

    await tester.ensureVisible(
      find.text(AppStrings.licenseCopyInstallationIdAction),
    );
    await tester.tap(find.text(AppStrings.licenseCopyInstallationIdAction));
    await tester.pump();
    expect(copiedText, 'device-a');

    await tester.ensureVisible(find.text(AppStrings.licenseBackupAction));
    await tester.tap(find.text(AppStrings.licenseBackupAction));
    await tester.pump();
    expect(backupOpened, isTrue);
  });
}
```

- [ ] **Step 2: Run widget test to verify failure**

Run: `flutter test --no-pub test/features/licensing/license_activation_screen_test.dart`
Expected: FAIL (`onActivated`, `onOpenBackup`, and new `AppStrings` constants do not exist).

- [ ] **Step 3: Add `AppStrings` constants and update `LicenseActivationScreen`**

In `lib/app/app_strings.dart` (replace lines 468-479):

```dart
  // License activation
  static const licenseActivationTitle = 'فعال‌سازی مجوز';
  static const licenseInstallationSectionTitle = 'شناسه این دستگاه';
  static const licenseInstallationHint =
      'این شناسه را برای دریافت یا انتقال مجوز به پشتیبانی ارسال کنید.';
  static const licenseCopyInstallationIdAction = 'کپی شناسه دستگاه';
  static const licenseInstallationCopiedSnackbar = 'شناسه دستگاه کپی شد';
  static const licenseActivationSectionTitle = 'ورود کد مجوز';
  static const licenseActivationInstructions =
      'کد مجوز یا کد انتقال خریداری‌شده را وارد کنید.';
  static const licenseActivationCodeLabel = 'کد مجوز یا انتقال';
  static const licenseActivationAction = 'فعال‌سازی';
  static const licenseActivationSuccessMessage = 'فعال‌سازی موفق شد';
  static const licenseActivationInvalidFormatMessage =
      'قالب کد مجوز معتبر نیست';
  static const licenseInvalidSignatureMessage = 'امضای کد مجوز معتبر نیست';
  static const licenseUnsupportedEntitlementMessage =
      'نوع مجوز پشتیبانی نمی‌شود';
  static const licenseExpiredMessage = 'مهلت این مجوز به پایان رسیده است';
  static const licenseWrongInstallationMessage =
      'این کد متعلق به دستگاه دیگری است';
  static const licenseBackupSectionTitle = 'دسترسی به اطلاعات مزرعه';
  static const licenseBackupHint =
      'اطلاعات شما محفوظ است. در صورت نیاز می‌توانید پیش از فعال‌سازی، نسخه پشتیبان تهیه کنید.';
  static const licenseBackupAction = 'تهیه نسخه پشتیبان';
```

Replace `lib/features/licensing/presentation/license_activation_screen.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/app_strings.dart';
import '../../../app/design/primary_action.dart';
import '../../../app/design/section.dart';
import '../../../app/design/tokens.dart';
import '../../../core/licensing/license_repository.dart';
import '../../../core/licensing/license_verifier.dart';

final class LicenseActivationScreen extends StatefulWidget {
  const LicenseActivationScreen({
    required this.repository,
    required this.onActivated,
    this.onOpenBackup,
    super.key,
  });

  final LicenseRepository repository;
  final VoidCallback onActivated;

  /// Provided when farm data already exists (`hasProfile == true`), keeping
  /// backup export reachable even if activation fails or is pending.
  final VoidCallback? onOpenBackup;

  @override
  State<LicenseActivationScreen> createState() =>
      _LicenseActivationScreenState();
}

final class _LicenseActivationScreenState
    extends State<LicenseActivationScreen> {
  final _licenseController = TextEditingController();
  String? _message;
  bool _success = false;
  bool _busy = false;

  @override
  void dispose() {
    _licenseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.licenseActivationTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: [
          Section(
            title: AppStrings.licenseInstallationSectionTitle,
            children: [
              const Text(
                AppStrings.licenseInstallationHint,
                style: AppTypography.body,
              ),
              const SizedBox(height: AppSpacing.sm),
              Directionality(
                textDirection: TextDirection.ltr,
                child: SelectableText(
                  widget.repository.installationId,
                  style: AppTypography.label.copyWith(color: AppColors.ink),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, AppSpacing.targetSecondary),
                ),
                onPressed: _copyInstallationId,
                icon: const Icon(Icons.copy_outlined),
                label: const Text(AppStrings.licenseCopyInstallationIdAction),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Section(
            title: AppStrings.licenseActivationSectionTitle,
            children: [
              const Text(
                AppStrings.licenseActivationInstructions,
                style: AppTypography.body,
              ),
              const SizedBox(height: AppSpacing.md),
              Directionality(
                textDirection: TextDirection.ltr,
                child: TextField(
                  controller: _licenseController,
                  maxLines: 5,
                  decoration: const InputDecoration(
                    labelText: AppStrings.licenseActivationCodeLabel,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          PrimaryAction(
            label: AppStrings.licenseActivationAction,
            icon: Icons.check,
            onPressed: _busy ? null : _activate,
            busy: _busy,
          ),
          if (_message != null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.lg),
              child: Text(
                _message!,
                style: AppTypography.body.copyWith(
                  color: _success ? AppColors.pine : AppColors.rust,
                ),
              ),
            ),
          if (widget.onOpenBackup != null) ...[
            const SizedBox(height: AppSpacing.xl),
            Section(
              title: AppStrings.licenseBackupSectionTitle,
              children: [
                const Text(
                  AppStrings.licenseBackupHint,
                  style: AppTypography.body,
                ),
                const SizedBox(height: AppSpacing.md),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, AppSpacing.targetSecondary),
                  ),
                  onPressed: widget.onOpenBackup,
                  icon: const Icon(Icons.backup_outlined),
                  label: const Text(AppStrings.licenseBackupAction),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _copyInstallationId() async {
    await Clipboard.setData(
      ClipboardData(text: widget.repository.installationId),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(AppStrings.licenseInstallationCopiedSnackbar),
      ),
    );
  }

  Future<void> _activate() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final result = await widget.repository.activateCode(
        _licenseController.text.trim(),
      );
      if (!mounted) return;
      setState(() {
        _success = result.isValid;
        _message = result.isValid
            ? AppStrings.licenseActivationSuccessMessage
            : _errorMessageFor(result.status);
      });
      if (result.isValid) {
        widget.onActivated();
      }
    } on FormatException {
      if (mounted) {
        setState(() {
          _success = false;
          _message = AppStrings.licenseActivationInvalidFormatMessage;
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _errorMessageFor(LicenseVerificationStatus status) => switch (status) {
        LicenseVerificationStatus.valid =>
          AppStrings.licenseActivationSuccessMessage,
        LicenseVerificationStatus.invalidSignature =>
          AppStrings.licenseInvalidSignatureMessage,
        LicenseVerificationStatus.unsupportedEntitlement =>
          AppStrings.licenseUnsupportedEntitlementMessage,
        LicenseVerificationStatus.expired => AppStrings.licenseExpiredMessage,
        LicenseVerificationStatus.invalidPayload =>
          AppStrings.licenseActivationInvalidFormatMessage,
        LicenseVerificationStatus.wrongInstallation =>
          AppStrings.licenseWrongInstallationMessage,
      };
}
```

- [ ] **Step 4: Run widget tests and check `AppStrings` Persian-only rule**

Run:
`flutter test --no-pub test/features/licensing/`
`rg -nP "'[^']*[\x{0600}-\x{06FF}][^']*'" lib/features/licensing/presentation/`
Expected: tests PASS, `rg` returns 0 matches.

- [ ] **Step 5: Commit**

```bash
dart format lib/app/app_strings.dart lib/features/licensing/presentation/license_activation_screen.dart test/features/licensing/license_activation_screen_test.dart
git add lib/app/app_strings.dart lib/features/licensing/presentation/license_activation_screen.dart test/features/licensing/license_activation_screen_test.dart
git commit -m "feat(licensing): add installation ID, transfer activation, and backup escape hatch"
```

---

### Task 5: Wire Licensing Gate into Cold-Start Routing and `_AppSession` (`lib/app/app.dart`)

**Files:**
- Modify: `lib/app/app.dart:1-465`
- Modify: `test/app/app_startup_test.dart:152-253`

**Interfaces:**
- Modifies in `lib/app/app.dart`:
  - `enum StartupRoute { licenseActivation, onboarding, setNewPin, lock, shell }`
  - `StartupRoute resolveStartupRoute({required bool hasProfile, required bool hasStoredPin, required bool initialized, required bool unlocked, required bool hasValidLicense})`
  - `_AppSession` gains `final LicenseRepository licenseRepository;` and `final bool hasValidLicense;`

- [ ] **Step 1: Write failing startup routing tests in `test/app/app_startup_test.dart`**

Update the `group('resolveStartupRoute', ...)` block in `test/app/app_startup_test.dart`:

```dart
  group('resolveStartupRoute', () {
    test('unlicensed fresh install routes to licenseActivation before onboarding', () {
      expect(
        resolveStartupRoute(
          hasProfile: false,
          hasStoredPin: false,
          initialized: false,
          unlocked: false,
          hasValidLicense: false,
        ),
        StartupRoute.licenseActivation,
      );
    });

    test('licensed fresh install routes to onboarding', () {
      expect(
        resolveStartupRoute(
          hasProfile: false,
          hasStoredPin: false,
          initialized: false,
          unlocked: false,
          hasValidLicense: true,
        ),
        StartupRoute.onboarding,
      );
    });

    test('existing unlicensed install still requires PIN lock before activation screen', () {
      expect(
        resolveStartupRoute(
          hasProfile: true,
          hasStoredPin: true,
          initialized: false,
          unlocked: false,
          hasValidLicense: false,
        ),
        StartupRoute.lock,
      );
      expect(
        resolveStartupRoute(
          hasProfile: true,
          hasStoredPin: true,
          initialized: false,
          unlocked: true,
          hasValidLicense: false,
        ),
        StartupRoute.licenseActivation,
      );
    });

    test('profile with a stored PIN, still locked, routes to the lock screen', () {
      expect(
        resolveStartupRoute(
          hasProfile: true,
          hasStoredPin: true,
          initialized: false,
          unlocked: false,
          hasValidLicense: true,
        ),
        StartupRoute.lock,
      );
    });

    test('profile without stored PIN routes to setNewPin before license check or shell', () {
      expect(
        resolveStartupRoute(
          hasProfile: true,
          hasStoredPin: false,
          initialized: false,
          unlocked: false,
          hasValidLicense: false,
        ),
        StartupRoute.setNewPin,
      );
      expect(
        resolveStartupRoute(
          hasProfile: true,
          hasStoredPin: false,
          initialized: false,
          unlocked: false,
          hasValidLicense: true,
        ),
        StartupRoute.setNewPin,
      );
    });

    test('just-onboarded licensed session goes straight to the shell', () {
      expect(
        resolveStartupRoute(
          hasProfile: false,
          hasStoredPin: false,
          initialized: true,
          unlocked: true,
          hasValidLicense: true,
        ),
        StartupRoute.shell,
      );
    });

    test('an unlocked licensed session routes to the shell regardless of PIN flags', () {
      expect(
        resolveStartupRoute(
          hasProfile: true,
          hasStoredPin: true,
          initialized: false,
          unlocked: true,
          hasValidLicense: true,
        ),
        StartupRoute.shell,
      );
      expect(
        resolveStartupRoute(
          hasProfile: true,
          hasStoredPin: false,
          initialized: false,
          unlocked: true,
          hasValidLicense: true,
        ),
        StartupRoute.shell,
      );
    });

    test('never routes to shell unless both unlocked and licensed', () {
      for (final hasProfile in [true, false]) {
        for (final hasStoredPin in [true, false]) {
          for (final initialized in [true, false]) {
            expect(
              resolveStartupRoute(
                hasProfile: hasProfile,
                hasStoredPin: hasStoredPin,
                initialized: initialized,
                unlocked: false,
                hasValidLicense: true,
              ),
              isNot(StartupRoute.shell),
            );
            expect(
              resolveStartupRoute(
                hasProfile: hasProfile,
                hasStoredPin: hasStoredPin,
                initialized: initialized,
                unlocked: true,
                hasValidLicense: false,
              ),
              isNot(StartupRoute.shell),
            );
          }
        }
      }
    });
  });
```

- [ ] **Step 2: Run startup test to verify failure**

Run: `flutter test --no-pub test/app/app_startup_test.dart`
Expected: FAIL because `StartupRoute.licenseActivation` and `hasValidLicense` parameter do not exist.

- [ ] **Step 3: Wire `InstallationIdStore`, `LocalLicenseRepository`, and `LicenseActivationScreen` in `lib/app/app.dart`**

Add imports at top of `lib/app/app.dart`:

```dart
import '../core/licensing/installation_id_store.dart';
import '../core/licensing/license_repository.dart';
import '../core/licensing/license_verifier.dart';
import '../core/licensing/licensing_config.dart';
import '../features/backup/presentation/backup_screen.dart';
import '../features/licensing/presentation/license_activation_screen.dart';
```

Update `StartupRoute`, its doc comment, and `resolveStartupRoute` in `lib/app/app.dart`:

```dart
@visibleForTesting
enum StartupRoute { licenseActivation, onboarding, setNewPin, lock, shell }

/// Pure cold-start routing decision, split out of `_StartupContent.build`.
///
/// Precedence:
/// 1. Fresh install (`!hasProfile && !initialized`):
///    - `!hasValidLicense` -> [StartupRoute.licenseActivation]
///    - `hasValidLicense` -> [StartupRoute.onboarding]
/// 2. Existing profile with cleared PIN (`!hasStoredPin && !unlocked &&
///    !initialized`) -> [StartupRoute.setNewPin].
/// 3. Not yet unlocked this launch (`!unlocked`) -> [StartupRoute.lock], so
///    existing farm data (and backup export behind the license screen) stay
///    protected behind the farmer's PIN/biometrics.
/// 4. Unlocked install without a valid license (`!hasValidLicense`) ->
///    [StartupRoute.licenseActivation] (with backup export enabled when
///    `hasProfile == true`).
/// 5. Otherwise -> [StartupRoute.shell].
@visibleForTesting
StartupRoute resolveStartupRoute({
  required bool hasProfile,
  required bool hasStoredPin,
  required bool initialized,
  required bool unlocked,
  required bool hasValidLicense,
}) {
  if (!hasProfile && !initialized) {
    if (!hasValidLicense) return StartupRoute.licenseActivation;
    return StartupRoute.onboarding;
  }
  if (!hasStoredPin && !unlocked && !initialized) return StartupRoute.setNewPin;
  if (!unlocked) return StartupRoute.lock;
  if (!hasValidLicense) return StartupRoute.licenseActivation;
  return StartupRoute.shell;
}
```

Update `_StartupContentState` in `lib/app/app.dart`:
- Add `late var _licensed = widget.session.hasValidLicense;`
- Pass `hasValidLicense: _licensed` into `resolveStartupRoute(...)`
- Handle `case StartupRoute.licenseActivation:`:

```dart
      case StartupRoute.licenseActivation:
        return Builder(
          builder: (routeContext) => LicenseActivationScreen(
            repository: widget.session.licenseRepository,
            onActivated: () => setState(() => _licensed = true),
            onOpenBackup: widget.session.hasProfile
                ? () => Navigator.of(routeContext).push<void>(
                      MaterialPageRoute<void>(
                        builder: (_) => BackupScreen(
                          controller: widget.session.backupController,
                        ),
                      ),
                    )
                : null,
          ),
        );
```

Note on `BackupScreen` behind the license gate: `BackupScreen` exposes both export (requires only a backup password) and PIN-gated restore (which instructs the farmer to close and reopen the app on completion).

In `_AppSession` (`lib/app/app.dart`):
- Add fields `required this.licenseRepository` and `required this.hasValidLicense`.
- Inside `_AppSession.open()`:

```dart
    final installationId = await InstallationIdStore(keyStore).getOrCreate();
    final licenseRepository = LocalLicenseRepository(
      keyStore: keyStore,
      verifier: LicenseVerifier(embeddedLicensePublicKey()),
      installationId: installationId,
    );
    final hasValidLicense = await licenseRepository.hasValidActivation();
```

- Pass `licenseRepository: licenseRepository` and `hasValidLicense: hasValidLicense` into `_AppSession(...)`.

- [ ] **Step 4: Run startup tests and analyzer**

Run:
`flutter test --no-pub test/app/app_startup_test.dart test/app/app_startup_seam_test.dart`
`flutter analyze --no-pub`
Expected: PASS and `No issues found!`.

- [ ] **Step 5: Commit**

```bash
dart format lib/app/app.dart test/app/app_startup_test.dart
git add lib/app/app.dart test/app/app_startup_test.dart
git commit -m "feat(licensing): enforce device-bound license gate in app startup"
```

---

### Task 6: Update Decision Doc, Integration Flow Coverage, Release Checklist, and Final Verification

**Files:**
- Modify: `docs/decisions/2026-09-09-licensing.md:1-10,231-357`
- Modify: `docs/release-checklist.md:1-65`
- Modify: `test/integration_full_v1_flow_test.dart:77-99`

- [ ] **Step 1: Add `InstallationIdStore`, `activateCode`, `hasValidActivation()`, and unlicensed `exportBackup` assertions to `test/integration_full_v1_flow_test.dart`**

Add `import 'package:poultryfarm/core/licensing/installation_id_store.dart';` at the top of `test/integration_full_v1_flow_test.dart`, and replace lines 77-97 with:

```dart
    final installationId = await InstallationIdStore(keyStore).getOrCreate();
    final signingAlgorithm = Ed25519();
    final signingKey = await signingAlgorithm.newKeyPair();
    final verificationKey = await signingKey.extractPublicKey();
    final licenseRepository = LocalLicenseRepository(
      keyStore: keyStore,
      verifier: LicenseVerifier(verificationKey),
      installationId: installationId,
      now: () => DateTime.utc(2026, 1, 2),
    );
    expect(await licenseRepository.hasValidActivation(), isFalse);

    final preActivationBackupService = BackupService(
      crypto: BackupCrypto(),
      exportData: () => _exportDatabase(database),
      replaceData: (data) => _replaceDatabase(database, data),
      verifyPin: authController.unlockWithPin,
      now: () => DateTime.utc(2026, 1, 2),
    );
    final preActivationBackup =
        await preActivationBackupService.exportBackup(password: 'backup-pass');
    expect(preActivationBackup, isNotEmpty);

    final signedLicense = await issueLicense(
      LicensePayload(
        licenseId: 'license-integration',
        productId: 'broiler-farm-v1',
        customerReference: 'acceptance-customer',
        installationId: installationId,
        entitlement: 'full',
        issuedAt: DateTime.utc(2026, 1, 1),
        activationAllowance: 1,
      ),
      signingKey,
    );
    expect(
      (await licenseRepository.activateCode(signedLicense.serialized)).isValid,
      isTrue,
    );
    expect(await licenseRepository.hasValidActivation(), isTrue);
```

- [ ] **Step 2: Update `docs/decisions/2026-09-09-licensing.md`**

Update lines 1-6 of `docs/decisions/2026-09-09-licensing.md` AND append a `## Decision update (2026-12-09): Option B adopted` section so the file does not contradict `## Recommendation: D`:

```markdown
# Licensing decision — v1

Date: 2026-09-09 (updated 2026-12-09)
Status: Option B approved by product owner — device-bound Ed25519 licensing (`formatVersion: 2`, `installationId` in `SecureKeyStore`, `tool/license_cli.dart` issuer, backup export reachable behind gate).
Scope: decision record and architectural constraints for `docs/superpowers/plans/2026-12-09-device-bound-licensing.md`.
```

And append at the end of `docs/decisions/2026-09-09-licensing.md`:

```markdown
## Decision update (2026-12-09): Option B adopted

The product owner chose **Option B** over the original v1 deferral recommendation (**Option D**), using an internal Ed25519 signing workflow and `FlutterSecureKeyStore`-persisted UUID v4 `installationId` for direct-APK distribution:

1. **Wire format (`formatVersion: 2`):** `LicensePayload` adds `installationId`; `canonicalJsonEncode` sorts map keys recursively with no whitespace and UTC `.000Z`/`.sssZ` ISO-8601 dates (`DateTime.toUtc().toIso8601String()`).
2. **Phone replacement / recovery (Open Question 1):** In v1, the old phone is not required to generate a deactivation token; the farmer sends their customer reference and the new phone's displayed `installationId` to support, who issues a `SignedTransferToken` via `tool/license_cli.dart transfer`. Reinstalls or `SecureKeyStore` wipes are handled by the same transfer workflow.
3. **Data export behind the gate (Open Question 2):** On existing installs (`hasProfile == true`), `LockScreen`/`SetNewPinScreen` runs before `LicenseActivationScreen`, and `LicenseActivationScreen` exposes `BackupScreen` so farm data remains exportable regardless of license status.
4. **Signing key custody (Open Question 3):** The Ed25519 signing seed is generated and held solely by the product owner outside the repository; only the 32-byte public verification key is embedded in builds (`POULTRY_LICENSE_PUBLIC_KEY`).
```

- [ ] **Step 3: Update `docs/release-checklist.md` verification boxes**

Add these items under `## Build and signing` / `## Offline and data protection` / `## Field acceptance` in `docs/release-checklist.md`:

```markdown
- [ ] Confirm `POULTRY_LICENSE_PUBLIC_KEY` / `lib/core/licensing/licensing_config.dart` holds only the production 32-byte Ed25519 public key and no signing seed is present anywhere in the repository.
- [ ] Review `android:allowBackup` / `EncryptedSharedPreferences` behavior in `android/app/src/main/AndroidManifest.xml` so Android Auto Backup cannot restore mismatched Keystore entries across devices.
- [ ] Verify offline device-bound activation with `tool/license_cli.dart issue` for the phone's `installationId`, and verify a code from another `installationId` is rejected with a Persian error.
- [ ] Verify backup export works from the license activation screen on an existing locked/unlicensed install.
```

- [ ] **Step 4: Run focused verification after all edits**

Run:
`flutter analyze --no-pub`
`flutter test --no-pub test/core/licensing/ test/features/licensing/ test/app/app_startup_test.dart test/app/app_startup_seam_test.dart test/integration_full_v1_flow_test.dart`
Expected: `No issues found!` and all tests pass.

- [ ] **Step 5: Commit**

```bash
dart format test/integration_full_v1_flow_test.dart
git add docs/decisions/2026-09-09-licensing.md docs/release-checklist.md test/integration_full_v1_flow_test.dart
git commit -m "docs(licensing): record Option B adoption, integration checks, and release checklist"
```
