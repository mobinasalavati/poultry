import 'package:flutter/services.dart';

const embeddedUpdateManifestUrl = String.fromEnvironment(
  'POULTRY_UPDATE_MANIFEST_URL',
  defaultValue: 'https://10.88.162.42/latest.json',
);

enum UpdatePhase {
  disabled,
  waiting,
  checking,
  downloading,
  upToDate,
  ready,
  error,
}

enum UpdateInstallResult { installerOpened, permissionRequired }

final class AppUpdateStatus {
  const AppUpdateStatus({
    required this.phase,
    this.versionName,
    this.downloadedBytes = 0,
    this.totalBytes = 0,
  });

  factory AppUpdateStatus.fromMap(Map<Object?, Object?> data) =>
      AppUpdateStatus(
        phase: switch (data['state']) {
          'disabled' => UpdatePhase.disabled,
          'waiting' => UpdatePhase.waiting,
          'checking' => UpdatePhase.checking,
          'downloading' => UpdatePhase.downloading,
          'upToDate' => UpdatePhase.upToDate,
          'ready' => UpdatePhase.ready,
          _ => UpdatePhase.error,
        },
        versionName: data['versionName'] as String?,
        downloadedBytes: (data['downloadedBytes'] as num?)?.toInt() ?? 0,
        totalBytes: (data['totalBytes'] as num?)?.toInt() ?? 0,
      );

  final UpdatePhase phase;
  final String? versionName;
  final int downloadedBytes;
  final int totalBytes;

  double? get progress =>
      totalBytes > 0 ? (downloadedBytes / totalBytes).clamp(0.0, 1.0) : null;
}

abstract interface class AppUpdateService {
  Future<AppUpdateStatus> configure(String manifestUrl);
  Future<AppUpdateStatus> status();
  Future<AppUpdateStatus> check({bool force = true});
  Future<UpdateInstallResult> install();
}

final class AndroidAppUpdateService implements AppUpdateService {
  static const _channel = MethodChannel('ir.joojeh/app_updates');

  @override
  Future<AppUpdateStatus> configure(String manifestUrl) async {
    final value = manifestUrl.trim();
    if (value.isNotEmpty) {
      final uri = Uri.tryParse(value);
      if (uri == null ||
          uri.scheme != 'https' ||
          uri.host.isEmpty ||
          uri.userInfo.isNotEmpty ||
          uri.hasFragment) {
        throw const FormatException('The update manifest must use HTTPS.');
      }
    }
    return _invoke('configure', {'manifestUrl': value});
  }

  @override
  Future<AppUpdateStatus> status() => _invoke('status');

  @override
  Future<AppUpdateStatus> check({bool force = true}) =>
      _invoke('check', {'force': force});

  @override
  Future<UpdateInstallResult> install() async {
    final result = await _channel.invokeMethod<String>('install');
    return switch (result) {
      'installerOpened' => UpdateInstallResult.installerOpened,
      'permissionRequired' => UpdateInstallResult.permissionRequired,
      _ => throw StateError('Unknown installation result'),
    };
  }

  Future<AppUpdateStatus> _invoke(String method, [Object? arguments]) async {
    try {
      final result = await _channel.invokeMapMethod<Object?, Object?>(
        method,
        arguments,
      );
      return AppUpdateStatus.fromMap(result ?? {});
    } on MissingPluginException {
      // Other platforms keep their normal distribution mechanism.
      return const AppUpdateStatus(phase: UpdatePhase.disabled);
    }
  }
}
