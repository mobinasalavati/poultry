import 'package:cryptography/cryptography.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/licensing/license_issuer.dart';
import 'package:poultryfarm/core/licensing/license_models.dart';
import 'package:poultryfarm/core/licensing/license_repository.dart';
import 'package:poultryfarm/core/licensing/license_verifier.dart';
import 'package:poultryfarm/core/security/key_store.dart';
import 'package:poultryfarm/features/licensing/presentation/license_activation_screen.dart';

void main() {
  testWidgets('activates a valid signed license offline', (tester) async {
    final algorithm = Ed25519();
    final key = await algorithm.newKeyPair();
    final signed = await issueLicense(
      LicensePayload(
        licenseId: 'license-1',
        productId: 'broiler-farm-v1',
        customerReference: 'customer-1',
        entitlement: 'full',
        issuedAt: DateTime.utc(2026, 1, 1),
        activationAllowance: 1,
      ),
      key,
    );
    final store = _FakeKeyStore();
    final repository = LocalLicenseRepository(
      keyStore: store,
      verifier: LicenseVerifier(await key.extractPublicKey()),
      installationId: 'device-a',
      now: () => DateTime.utc(2026, 1, 2),
    );

    await tester.pumpWidget(
      MaterialApp(home: LicenseActivationScreen(repository: repository)),
    );
    await tester.enterText(find.byType(TextField), signed.serialized);
    await tester.tap(find.text('فعال‌سازی'));
    await tester.pump();

    expect(find.text('فعال‌سازی موفق شد'), findsOneWidget);
    expect(await repository.current(), isNotNull);
  });
}

final class _FakeKeyStore implements SecureKeyStore {
  final _values = <String, String>{};

  @override
  Future<void> delete(String key) async => _values.remove(key);

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> write(String key, String value) async => _values[key] = value;
}
