import 'dart:async';

import 'package:flutter/material.dart';

import '../core/updates/app_update_service.dart';
import 'app_strings.dart';

/// Owns update status above the Navigator without depending on farm startup.
final class AppUpdates extends StatefulWidget {
  const AppUpdates({
    required this.child,
    this.service,
    this.manifestUrl = embeddedUpdateManifestUrl,
    this.enabled = true,
    super.key,
  });

  final Widget child;
  final AppUpdateService? service;
  final String manifestUrl;

  /// `true` runs the updater, `false` disables it (and clears its state), and
  /// `null` means the license is not known yet (cold start, before the session
  /// is open): do nothing. Disabling while unknown would wipe a downloaded
  /// update on every launch.
  final bool? enabled;

  @override
  State<AppUpdates> createState() => _AppUpdatesState();
}

final class _AppUpdatesState extends State<AppUpdates>
    with WidgetsBindingObserver {
  late final _service = widget.service ?? AndroidAppUpdateService();
  var _status = const AppUpdateStatus(phase: UpdatePhase.disabled);
  var _busy = false;
  var _configured = false;
  var _lastBuiltConfigured = false;
  var _polling = false;
  var _configGeneration = 0;
  var _busyToken = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_apply());
  }

  Future<void> _apply() async {
    final enabled = widget.enabled;
    if (enabled == null) return;
    await (enabled ? _configure() : _disable());
  }

  @override
  void didUpdateWidget(AppUpdates oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.enabled != widget.enabled ||
        oldWidget.manifestUrl != widget.manifestUrl) {
      unawaited(_apply());
    }
  }

  bool _isCurrentConfig(int generation) =>
      mounted && widget.enabled == true && generation == _configGeneration;

  bool _isActiveConfig(int generation) =>
      _isCurrentConfig(generation) && _configured;

  Future<void> _configure() async {
    if (widget.enabled != true) return;
    final generation = ++_configGeneration;
    _timer?.cancel();
    _configured = false;
    try {
      final status = await _service.configure(widget.manifestUrl);
      if (!_isCurrentConfig(generation)) return;
      _configured = status.phase != UpdatePhase.disabled;
      _setStatus(status);
      if (_configured) {
        await _check(force: false);
        if (!_isCurrentConfig(generation)) return;
        _startPolling();
      }
    } catch (_) {
      if (!_isCurrentConfig(generation)) return;
      _configured = false;
      // Do not leave a previous build's update jobs running on bad configuration.
      try {
        await _service.configure('');
      } catch (_) {
        /* Platform unavailable. */
      }
      if (!_isCurrentConfig(generation)) return;
      _setStatus(const AppUpdateStatus(phase: UpdatePhase.error));
    }
  }

  Future<void> _disable() async {
    final generation = ++_configGeneration;
    _timer?.cancel();
    _configured = false;
    if (_busy) {
      ++_busyToken;
      _busy = false;
    }
    try {
      await _service.configure('');
    } catch (_) {
      /* Platform unavailable. */
    }
    if (!mounted || generation != _configGeneration || widget.enabled == true) {
      return;
    }
    _setStatus(const AppUpdateStatus(phase: UpdatePhase.disabled));
  }

  void _setStatus(AppUpdateStatus status) {
    if (!mounted) return;
    if (_lastBuiltConfigured == _configured &&
        _status.phase == status.phase &&
        _status.versionName == status.versionName &&
        _status.downloadedBytes == status.downloadedBytes &&
        _status.totalBytes == status.totalBytes) {
      return;
    }
    setState(() => _status = status);
  }

  void _startPolling() {
    if (!mounted || widget.enabled != true || !_configured) return;
    _timer?.cancel();
    _timer = Timer.periodic(
      const Duration(seconds: 3),
      (_) => unawaited(_refresh()),
    );
  }

  Future<void> _refresh() async {
    if (widget.enabled != true || !_configured || _polling) return;
    final generation = _configGeneration;
    _polling = true;
    try {
      final status = await _service.status();
      if (!_isActiveConfig(generation)) return;
      _setStatus(status);
    } catch (_) {
      if (!_isActiveConfig(generation)) return;
      _setStatus(const AppUpdateStatus(phase: UpdatePhase.error));
    } finally {
      _polling = false;
    }
  }

  Future<void> _check({bool force = true}) async {
    if (widget.enabled != true || !_configured || _busy) return;
    final generation = _configGeneration;
    final busyToken = ++_busyToken;
    setState(() => _busy = true);
    try {
      final status = await _service.check(force: force);
      if (!_isActiveConfig(generation)) return;
      _setStatus(status);
    } catch (_) {
      if (!_isActiveConfig(generation)) return;
      _setStatus(const AppUpdateStatus(phase: UpdatePhase.error));
    } finally {
      if (mounted && busyToken == _busyToken) setState(() => _busy = false);
    }
  }

  Future<UpdateInstallResult?> _install() async {
    if (widget.enabled != true ||
        !_configured ||
        _busy ||
        _status.phase != UpdatePhase.ready) {
      return null;
    }
    final generation = _configGeneration;
    final busyToken = ++_busyToken;
    setState(() => _busy = true);
    try {
      return await _service.install();
    } catch (_) {
      if (_isActiveConfig(generation)) {
        await _refresh();
      }
      rethrow;
    } finally {
      if (mounted && busyToken == _busyToken) setState(() => _busy = false);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        widget.enabled == true &&
        _configured) {
      unawaited(_refresh());
      unawaited(_check(force: false));
      _startPolling();
    } else {
      _timer?.cancel();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _lastBuiltConfigured = _configured;
    return AppUpdatesScope(
      status: _status,
      isBusy: _busy,
      isConfigured: _configured,
      check: _check,
      install: _install,
      child: widget.child,
    );
  }
}

final class AppUpdatesScope extends InheritedWidget {
  const AppUpdatesScope({
    required this.status,
    required this.isBusy,
    required this.isConfigured,
    required this.check,
    required this.install,
    required super.child,
    super.key,
  });

  final AppUpdateStatus status;
  final bool isBusy;
  final bool isConfigured;
  final Future<void> Function({bool force}) check;
  final Future<UpdateInstallResult?> Function() install;

  static AppUpdatesScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppUpdatesScope>();

  @override
  bool updateShouldNotify(AppUpdatesScope oldWidget) =>
      oldWidget.status != status ||
      oldWidget.isBusy != isBusy ||
      oldWidget.isConfigured != isConfigured;
}

String updateStatusLabel(AppUpdateStatus status) => switch (status.phase) {
  UpdatePhase.disabled => AppStrings.updateDisabled,
  UpdatePhase.waiting => AppStrings.updateWaiting,
  UpdatePhase.checking => AppStrings.updateChecking,
  UpdatePhase.downloading => AppStrings.updateDownloading,
  UpdatePhase.upToDate => AppStrings.updateUpToDate,
  UpdatePhase.ready => AppStrings.updateReady(status.versionName ?? ''),
  UpdatePhase.error => AppStrings.updateError,
};

Future<void> requestAppUpdateInstall(
  BuildContext context,
  AppUpdatesScope updates,
) async {
  try {
    final result = await updates.install();
    if (result == UpdateInstallResult.permissionRequired && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(AppStrings.updatePermissionRequired)),
      );
    }
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(AppStrings.updateInstallFailed)),
      );
    }
  }
}
