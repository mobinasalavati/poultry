import 'package:flutter/widgets.dart';

import '../features/settings/data/text_size_store.dart';
import '../features/settings/domain/app_text_size.dart';

/// Owns the device's text preference above the app Navigator.
final class AppTextSettings extends StatefulWidget {
  const AppTextSettings({required this.store, required this.child, super.key});

  final TextSizeStore store;
  final Widget child;

  @override
  State<AppTextSettings> createState() => _AppTextSettingsState();
}

final class _AppTextSettingsState extends State<AppTextSettings> {
  var _size = AppTextSize.normal;
  var _saving = false;
  var _hasUserSelection = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final size = await widget.store.read();
      if (mounted && !_hasUserSelection) setState(() => _size = size);
    } catch (_) {
      // An unavailable preference store must not prevent startup.
    }
  }

  Future<bool> _updateSize(AppTextSize size) async {
    if (_saving) return false;
    if (size == _size) return true;
    _hasUserSelection = true;
    setState(() => _saving = true);
    try {
      await widget.store.write(size);
      if (mounted) setState(() => _size = size);
      return true;
    } catch (_) {
      return false;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => AppTextSettingsScope(
    size: _size,
    isSaving: _saving,
    updateSize: _updateSize,
    child: widget.child,
  );
}

final class AppTextSettingsScope extends InheritedWidget {
  const AppTextSettingsScope({
    required this.size,
    required this.isSaving,
    required this.updateSize,
    required super.child,
    super.key,
  });

  final AppTextSize size;
  final bool isSaving;
  final Future<bool> Function(AppTextSize size) updateSize;

  static AppTextSettingsScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppTextSettingsScope>();

  @override
  bool updateShouldNotify(AppTextSettingsScope oldWidget) =>
      size != oldWidget.size || isSaving != oldWidget.isSaving;
}
