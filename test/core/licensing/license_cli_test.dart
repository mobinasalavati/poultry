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
    expect(lines[0], startsWith('SIGNING_SEED='));
    expect(lines[1], startsWith('PUBLIC_KEY='));
    final seedB64 = lines[0].substring('SIGNING_SEED='.length).trim();
    final pubB64 = lines[1].substring('PUBLIC_KEY='.length).trim();
    final seed = base64Url.decode(seedB64);
    final pub = base64Url.decode(pubB64);
    expect(seed.length, 32);
    expect(pub.length, 32);
    final derivedPub = await (await Ed25519().newKeyPairFromSeed(seed))
        .extractPublicKey();
    expect(derivedPub.bytes, pub);
  });

  test(
    'issue with --days and transfer with --key-file produce verifiable codes',
    () async {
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
        )).isValid,
        isTrue,
      );

      final tempDir = await Directory.systemTemp.createTemp(
        'license_cli_test_',
      );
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

      final token = SignedTransferToken.fromSerialized(
        transferOut.toString().trim(),
      );
      expect(
        (await verifier.verifyTransferToken(
          token,
          installationId: 'inst-phone-2',
          now: DateTime.utc(2026, 2, 4),
        )).isValid,
        isTrue,
      );
    },
  );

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
      [
        'issue',
        '--license-id',
        '',
        '--customer',
        'c',
        '--installation-id',
        'd',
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
      [
        'issue',
        '--license-id',
        'l',
        '--customer',
        'c',
        '--installation-id',
        'd',
        '--product-id',
        '   ',
      ],
      [
        'issue',
        '--license-id',
        'l',
        '--customer',
        'c',
        '--installation-id',
        'd',
        '--entitlement',
        '',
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
        '999999999',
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
        '9223372036854775807',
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

  test('--key-file takes precedence over POULTRY_LICENSE_SIGNING_KEY and does not fall back on missing file', () async {
    final algorithm = Ed25519();
    final keyA = await algorithm.newKeyPair();
    final seedA = await keyA.extractPrivateKeyBytes();
    final pubA = await keyA.extractPublicKey();

    final keyB = await algorithm.newKeyPair();
    final seedB = await keyB.extractPrivateKeyBytes();
    final pubB = await keyB.extractPublicKey();

    final envWithKeyA = {
      'POULTRY_LICENSE_SIGNING_KEY': base64Url.encode(seedA),
    };

    final tempDir = await Directory.systemTemp.createTemp('license_cli_key_');
    addTearDown(() => tempDir.delete(recursive: true));
    final keyBFile = File('${tempDir.path}/key_b.txt');
    await keyBFile.writeAsString(base64Url.encode(seedB));

    final issueOut = StringBuffer();
    final issueErr = StringBuffer();
    final issueCode = await runLicenseCli(
      [
        'issue',
        '--key-file',
        keyBFile.path,
        '--license-id',
        'lic-200',
        '--customer',
        'farmer-reza',
        '--installation-id',
        'inst-phone-9',
      ],
      out: issueOut,
      err: issueErr,
      environment: envWithKeyA,
      now: () => DateTime.utc(2026, 2, 1),
    );
    expect(issueCode, 0);
    expect(issueErr.toString(), isEmpty);

    final signed = SignedLicense.fromSerialized(issueOut.toString().trim());
    expect(
      (await LicenseVerifier(pubB).verifyLicense(
        signed,
        installationId: 'inst-phone-9',
        now: DateTime.utc(2026, 2, 2),
      )).isValid,
      isTrue,
    );
    expect(
      (await LicenseVerifier(pubA).verifyLicense(
        signed,
        installationId: 'inst-phone-9',
        now: DateTime.utc(2026, 2, 2),
      )).isValid,
      isFalse,
    );

    final missingOut = StringBuffer();
    final missingErr = StringBuffer();
    final missingCode = await runLicenseCli(
      [
        'issue',
        '--key-file',
        '${tempDir.path}/does_not_exist.txt',
        '--license-id',
        'lic-201',
        '--customer',
        'farmer-reza',
        '--installation-id',
        'inst-phone-9',
      ],
      out: missingOut,
      err: missingErr,
      environment: envWithKeyA,
    );
    expect(missingCode, 64);
    expect(missingErr.toString(), isNotEmpty);

    final emptyKeyFile = File('${tempDir.path}/empty_key.txt');
    await emptyKeyFile.writeAsString('   \n');
    final emptyOut = StringBuffer();
    final emptyErr = StringBuffer();
    final emptyCode = await runLicenseCli(
      [
        'issue',
        '--key-file',
        emptyKeyFile.path,
        '--license-id',
        'lic-202',
        '--customer',
        'farmer-reza',
        '--installation-id',
        'inst-phone-9',
      ],
      out: emptyOut,
      err: emptyErr,
      environment: envWithKeyA,
    );
    expect(emptyCode, 64);
    expect(emptyErr.toString(), isNotEmpty);
  });
}
