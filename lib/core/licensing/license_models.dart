import 'dart:convert';

final class LicensePayload {
  const LicensePayload({
    required this.licenseId,
    required this.productId,
    required this.customerReference,
    required this.entitlement,
    required this.issuedAt,
    required this.activationAllowance,
    this.expiresAt,
  });

  final String licenseId;
  final String productId;
  final String customerReference;
  final String entitlement;
  final DateTime issuedAt;
  final int activationAllowance;
  final DateTime? expiresAt;

  LicensePayload copyWith({
    String? licenseId,
    String? productId,
    String? customerReference,
    String? entitlement,
    DateTime? issuedAt,
    int? activationAllowance,
    DateTime? expiresAt,
  }) {
    return LicensePayload(
      licenseId: licenseId ?? this.licenseId,
      productId: productId ?? this.productId,
      customerReference: customerReference ?? this.customerReference,
      entitlement: entitlement ?? this.entitlement,
      issuedAt: issuedAt ?? this.issuedAt,
      activationAllowance: activationAllowance ?? this.activationAllowance,
      expiresAt: expiresAt ?? this.expiresAt,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
        'formatVersion': 1,
        'licenseId': licenseId,
        'productId': productId,
        'customerReference': customerReference,
        'entitlement': entitlement,
        'issuedAt': issuedAt.toUtc().toIso8601String(),
        'activationAllowance': activationAllowance,
        'expiresAt': expiresAt?.toUtc().toIso8601String(),
      };

  String get canonicalJson => jsonEncode(toJson());

  factory LicensePayload.fromJson(Map<String, dynamic> json) {
    return LicensePayload(
      licenseId: json['licenseId'] as String,
      productId: json['productId'] as String,
      customerReference: json['customerReference'] as String,
      entitlement: json['entitlement'] as String,
      issuedAt: DateTime.parse(json['issuedAt'] as String),
      activationAllowance: json['activationAllowance'] as int,
      expiresAt: json['expiresAt'] == null
          ? null
          : DateTime.parse(json['expiresAt'] as String),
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
    final json = jsonDecode(value) as Map<String, dynamic>;
    return SignedLicense(
      payload: LicensePayload.fromJson(
        Map<String, dynamic>.from(json['payload'] as Map),
      ),
      signature: base64Url.decode(json['signature'] as String),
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

  Map<String, Object?> toJson() => <String, Object?>{
        'formatVersion': 1,
        'licenseId': licenseId,
        'destinationInstallationId': destinationInstallationId,
        'issuedAt': issuedAt.toUtc().toIso8601String(),
        'activationAllowance': activationAllowance,
      };

  String get canonicalJson => jsonEncode(toJson());
}

final class SignedTransferToken {
  const SignedTransferToken({required this.payload, required this.signature});

  final TransferPayload payload;
  final List<int> signature;
}
