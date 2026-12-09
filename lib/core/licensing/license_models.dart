import 'dart:collection';
import 'dart:convert';

const int currentLicenseFormatVersion = 2;

/// Encodes JSON deterministically with recursively sorted object keys and no
/// insignificant whitespace. Timestamps in payloads use UTC ISO-8601 with
/// millisecond precision (`DateTime.toUtc().toIso8601String()`, ending in
/// `.000Z` or `.sssZ`), so external issuers must emit the exact same format.
String canonicalJsonEncode(Object? value) => jsonEncode(_canonicalize(value));

Object? _canonicalize(Object? value) {
  if (value is Map<Object?, Object?>) {
    final sorted = SplayTreeMap<String, Object?>();
    for (final entry in value.entries) {
      sorted[entry.key.toString()] = _canonicalize(entry.value);
    }
    return sorted;
  }
  if (value is List<Object?>) {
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

({Map<String, dynamic> payload, List<int> signature}) _decodeEnvelope(
  String raw, {
  required String errorMessage,
}) {
  final decoded = jsonDecode(raw);
  if (decoded is! Map<String, dynamic>) {
    throw FormatException(errorMessage);
  }
  final rawPayload = decoded['payload'];
  final rawSignature = decoded['signature'];
  if (rawPayload is! Map<Object?, Object?> || rawSignature is! String) {
    throw FormatException(errorMessage);
  }
  return (
    payload: Map<String, dynamic>.from(rawPayload),
    signature: _decodeBase64Url(rawSignature),
  );
}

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
    final envelope = _decodeEnvelope(
      value,
      errorMessage: 'Invalid signed license envelope',
    );
    return SignedLicense(
      payload: LicensePayload.fromJson(envelope.payload),
      signature: envelope.signature,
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
    final envelope = _decodeEnvelope(
      value,
      errorMessage: 'Invalid signed transfer envelope',
    );
    return SignedTransferToken(
      payload: TransferPayload.fromJson(envelope.payload),
      signature: envelope.signature,
    );
  }
}

sealed class ActivationCredential {
  const ActivationCredential();

  static ActivationCredential parse(String raw) {
    final envelope = _decodeEnvelope(
      raw,
      errorMessage: 'Invalid activation envelope',
    );
    if (envelope.payload.containsKey('destinationInstallationId')) {
      return TransferCredential(
        SignedTransferToken(
          payload: TransferPayload.fromJson(envelope.payload),
          signature: envelope.signature,
        ),
      );
    }
    return LicenseCredential(
      SignedLicense(
        payload: LicensePayload.fromJson(envelope.payload),
        signature: envelope.signature,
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
