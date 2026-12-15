import 'package:flutter/material.dart';

import '../../../app/app_strings.dart';
import '../../../app/app_text_settings.dart';
import '../../../app/design/section.dart';
import '../../../app/design/tokens.dart';
import '../domain/app_text_size.dart';

final class TextSizeSettings extends StatelessWidget {
  const TextSizeSettings({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = AppTextSettingsScope.maybeOf(context);
    return Section(
      title: AppStrings.settingsAppearanceSectionTitle,
      children: [
        InputDecorator(
          decoration: const InputDecoration(
            labelText: AppStrings.settingsTextSizeLabel,
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<AppTextSize>(
              value: settings?.size ?? AppTextSize.normal,
              isExpanded: true,
              isDense: true,
              items: const [
                DropdownMenuItem(
                  value: AppTextSize.small,
                  child: Text(AppStrings.settingsTextSizeSmall),
                ),
                DropdownMenuItem(
                  value: AppTextSize.normal,
                  child: Text(AppStrings.settingsTextSizeNormal),
                ),
                DropdownMenuItem(
                  value: AppTextSize.large,
                  child: Text(AppStrings.settingsTextSizeLarge),
                ),
              ],
              onChanged: settings == null || settings.isSaving
                  ? null
                  : (size) async {
                      if (size == null) return;
                      final saved = await settings.updateSize(size);
                      if (!saved && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              AppStrings.settingsTextSizeSaveFailed,
                            ),
                          ),
                        );
                      }
                    },
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        const Text(
          AppStrings.settingsTextSizePreview,
          style: AppTypography.body,
        ),
      ],
    );
  }
}
