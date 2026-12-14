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
    super.key,
  });

  final Widget child;
  final AppUpdateService? service;
  final String manifestUrl;

  @override
  State<AppUpdates> createState() => _AppUpdatesState();
}

final class _AppUpdatesState extends State<AppUpdates>
    with WidgetsBindingObserver {
  late final _service = widget.service ?? AndroidAppUpdateService();
  var _status = const AppUpdateStatus(phase: UpdatePhase.disabled);
  var _busy = false;
  var _configured = false;
  var _polling = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_configure());
  }

  Future<void> _configure() async {
    try {
      final status = await _service.configure(widget.manifestUrl);
      if (!mounted) return;
      _configured = status.phase != UpdatePhase.disabled;
      _setStatus(status);
      if (_configured) {
        await _check(force: false);
        _startPolling();
      }
    } catch (_) {
      // Do not leave a previous build's update jobs running on bad configuration.
      try {
        await _service.configure('');
      } catch (_) {
        /* Platform unavailable. */
      }
      _setStatus(const AppUpdateStatus(phase: UpdatePhase.error));
    }
  }

  void _setStatus(AppUpdateStatus status) {
    if (!mounted) return;
    if (_status.phase == status.phase &&
        _status.versionName == status.versionName &&
        _status.downloadedBytes == status.downloadedBytes &&
        _status.totalBytes == status.totalBytes) {
      return;
    }
    setState(() => _status = status);
  }

  void _startPolling() {
    if (!mounted || !_configured) return;
    _timer?.cancel();
    _timer = Timer.periodic(
      const Duration(seconds: 3),
      (_) => unawaited(_refresh()),
    );
  }

  Future<void> _refresh() async {
    if (!_configured || _polling) return;
    _polling = true;
    try {
      _setStatus(await _service.status());
    } catch (_) {
      _setStatus(const AppUpdateStatus(phase: UpdatePhase.error));
    } finally {
      _polling = false;
    }
  }

  Future<void> _check({bool force = true}) async {
    if (!_configured || _busy) return;
    setState(() => _busy = true);
    try {
      _setStatus(await _service.check(force: force));
    } catch (_) {
      _setStatus(const AppUpdateStatus(phase: UpdatePhase.error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<UpdateInstallResult?> _install() async {
    if (!_configured || _busy || _status.phase != UpdatePhase.ready) {
      return null;
    }
    setState(() => _busy = true);
    try {
      return await _service.install();
    } catch (_) {
      await _refresh();
      rethrow;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _configured) {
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
  Widget build(BuildContext context) => AppUpdatesScope(
    status: _status,
    isBusy: _busy,
    isConfigured: _configured,
    check: _check,
    install: _install,
    child: widget.child,
  );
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
