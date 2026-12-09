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
      final licenseId = _requireNonEmpty(
        flags['license-id'],
        'license-id',
        err,
      );
      final customer = _requireNonEmpty(flags['customer'], 'customer', err);
      final installationId = _requireNonEmpty(
        flags['installation-id'],
        'installation-id',
        err,
      );
      if (licenseId == null || customer == null || installationId == null) {
        return 64;
      }
      final productId = flags.containsKey('product-id')
          ? _requireNonEmpty(flags['product-id'], 'product-id', err)
          : 'broiler-farm-v1';
      final entitlement = flags.containsKey('entitlement')
          ? _requireNonEmpty(flags['entitlement'], 'entitlement', err)
          : 'full';
      if (productId == null || entitlement == null) return 64;
      final allowance = _parsePositiveInt(
        flags['activation-allowance'] ?? '1',
        'activation-allowance',
        err,
      );
      if (allowance == null) return 64;
      const maxDays = 365000;
      final daysRaw = flags['days'];
      int? days;
      if (daysRaw != null) {
        days = _parsePositiveInt(daysRaw, 'days', err);
        if (days == null) return 64;
        if (days > maxDays) {
          err.writeln('--days must not exceed $maxDays (got "$daysRaw")');
          return 64;
        }
      }
      final issuedAt = clock().toUtc();
      final DateTime? expiresAt;
      if (days == null) {
        expiresAt = null;
      } else {
        try {
          expiresAt = issuedAt.add(Duration(days: days));
        } on RangeError {
          err.writeln('--days produces an out-of-range expiration date');
          return 64;
        }
      }
      final signed = await issueLicense(
        LicensePayload(
          licenseId: licenseId,
          productId: productId,
          customerReference: customer,
          installationId: installationId,
          entitlement: entitlement,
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
      final licenseId = _requireNonEmpty(
        flags['license-id'],
        'license-id',
        err,
      );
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
  final keyFile = flags['key-file'];
  final String? raw;
  if (keyFile != null) {
    if (keyFile.trim().isEmpty) {
      err.writeln('Missing or empty required flag: --key-file');
      return null;
    }
    try {
      raw = await File(keyFile).readAsString();
    } on FileSystemException catch (error) {
      err.writeln('Unable to read signing key file: $error');
      return null;
    }
    if (raw.trim().isEmpty) {
      err.writeln('Signing key file is empty: $keyFile');
      return null;
    }
  } else {
    raw = env['POULTRY_LICENSE_SIGNING_KEY'];
    if (raw == null || raw.trim().isEmpty) {
      err.writeln(
        'Provide signing key via POULTRY_LICENSE_SIGNING_KEY or --key-file.',
      );
      return null;
    }
  }
  try {
    final seed = base64Url.decode(base64Url.normalize(raw.trim()));
    if (seed.length != 32) {
      err.writeln('Signing seed must decode to 32 bytes.');
      return null;
    }
    return await Ed25519().newKeyPairFromSeed(seed);
  } on FormatException catch (error) {
    err.writeln('Invalid base64url signing seed: $error');
    return null;
  }
}
