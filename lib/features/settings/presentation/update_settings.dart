import 'package:flutter/material.dart';

import '../../../app/app_strings.dart';
import '../../../app/app_updates.dart';
import '../../../app/design/section.dart';
import '../../../app/design/tokens.dart';
import '../../../core/updates/app_update_service.dart';

final class UpdateSettings extends StatelessWidget {
  const UpdateSettings({super.key});

  @override
  Widget build(BuildContext context) {
    final updates = AppUpdatesScope.maybeOf(context);
    final status =
        updates?.status ?? const AppUpdateStatus(phase: UpdatePhase.disabled);
    final working =
        updates?.isBusy == true ||
        status.phase == UpdatePhase.checking ||
        status.phase == UpdatePhase.downloading;
    return Section(
      title: AppStrings.updateTitle,
      children: [
        Text(updateStatusLabel(status), style: AppTypography.body),
        if (status.phase == UpdatePhase.downloading) ...[
          const SizedBox(height: AppSpacing.sm),
          LinearProgressIndicator(value: status.progress),
        ],
        if (updates?.isConfigured == true) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(AppStrings.updateAutomaticHint, style: AppTypography.label),
          const SizedBox(height: AppSpacing.sm),
          if (status.phase == UpdatePhase.ready)
            FilledButton.icon(
              onPressed: working
                  ? null
                  : () => requestAppUpdateInstall(context, updates!),
              icon: const Icon(Icons.system_update),
              label: const Text(AppStrings.updateInstall),
            )
          else
            OutlinedButton.icon(
              onPressed: working ? null : () => updates!.check(),
              icon: const Icon(Icons.refresh),
              label: const Text(AppStrings.updateCheck),
            ),
        ],
      ],
    );
  }
}
