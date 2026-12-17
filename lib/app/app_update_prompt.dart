import 'package:flutter/material.dart';

import '../core/updates/app_update_service.dart';
import 'app_strings.dart';
import 'app_updates.dart';

/// Asks the farmer, once per downloaded version and launch, whether to install
/// a ready update. It lives inside the Navigator (around the app shell), so it
/// never appears over the lock, onboarding or license screens. The thin
/// `AppUpdateBanner` and the Settings entry remain for a dismissed prompt.
final class AppUpdatePrompt extends StatefulWidget {
  const AppUpdatePrompt({required this.child, super.key});

  final Widget child;

  @override
  State<AppUpdatePrompt> createState() => _AppUpdatePromptState();
}

final class _AppUpdatePromptState extends State<AppUpdatePrompt> {
  String? _promptedVersion;
  var _showing = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final updates = AppUpdatesScope.maybeOf(context);
    if (updates == null || updates.status.phase != UpdatePhase.ready) return;
    final version = updates.status.versionName ?? '';
    if (_showing || _promptedVersion == version) return;
    _promptedVersion = version;
    _showing = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _show(version));
  }

  Future<void> _show(String version) async {
    if (!mounted) {
      _showing = false;
      return;
    }
    final install = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(AppStrings.updatePromptTitle),
        content: Text(AppStrings.updatePromptBody(version)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text(AppStrings.updatePromptLater),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(AppStrings.updateInstall),
          ),
        ],
      ),
    );
    _showing = false;
    if (install != true || !mounted) return;
    final updates = AppUpdatesScope.maybeOf(context);
    if (updates == null || updates.isBusy) return;
    await requestAppUpdateInstall(context, updates);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
