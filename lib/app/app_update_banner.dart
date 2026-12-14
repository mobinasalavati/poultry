import 'package:flutter/material.dart';

import '../core/updates/app_update_service.dart';
import 'app_strings.dart';
import 'app_updates.dart';

/// Keeps a downloaded update discoverable even when notifications are denied.
final class AppUpdateBanner extends StatelessWidget {
  const AppUpdateBanner({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final updates = AppUpdatesScope.maybeOf(context);
    if (updates?.status.phase != UpdatePhase.ready) return child;
    return Column(
      children: [
        Material(
          color: Theme.of(context).colorScheme.secondaryContainer,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Row(
                children: [
                  const Expanded(child: Text(AppStrings.updateReadyBanner)),
                  TextButton(
                    onPressed: updates!.isBusy
                        ? null
                        : () => requestAppUpdateInstall(context, updates),
                    child: const Text(AppStrings.updateInstall),
                  ),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: MediaQuery.removePadding(
            context: context,
            removeTop: true,
            child: child,
          ),
        ),
      ],
    );
  }
}
