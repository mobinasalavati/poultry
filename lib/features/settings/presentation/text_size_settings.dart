import 'package:flutter/material.dart';

import '../../../app/app_strings.dart';
import '../../../app/app_text_settings.dart';
import '../../../app/design/section.dart';
import '../../../app/design/tokens.dart';
import '../domain/app_text_size.dart';

/// Text size as a slider: dragging previews the size live and releasing saves
/// and applies it to the whole app.
final class TextSizeSettings extends StatefulWidget {
  const TextSizeSettings({super.key});

  @override
  State<TextSizeSettings> createState() => _TextSizeSettingsState();
}

final class _TextSizeSettingsState extends State<TextSizeSettings> {
  /// The size under the thumb while dragging; null when at rest.
  AppTextSize? _dragging;

  static String _label(AppTextSize size) => switch (size) {
    AppTextSize.small => AppStrings.settingsTextSizeSmall,
    AppTextSize.normal => AppStrings.settingsTextSizeNormal,
    AppTextSize.large => AppStrings.settingsTextSizeLarge,
  };

  Future<void> _commit(AppTextSettingsScope settings, AppTextSize size) async {
    final saved = await settings.updateSize(size);
    if (mounted) setState(() => _dragging = null);
    if (!saved && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(AppStrings.settingsTextSizeSaveFailed)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = AppTextSettingsScope.maybeOf(context);
    final current = _dragging ?? settings?.size ?? AppTextSize.normal;
    final media = MediaQuery.of(context);
    return Section(
      title: AppStrings.settingsAppearanceSectionTitle,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                AppStrings.settingsTextSizeLabel,
                style: AppTypography.body,
              ),
            ),
            Text(
              _label(current),
              style: AppTypography.body.copyWith(color: AppColors.inkMuted),
            ),
          ],
        ),
        Slider(
          min: 0,
          max: (AppTextSize.values.length - 1).toDouble(),
          divisions: AppTextSize.values.length - 1,
          value: current.index.toDouble(),
          label: _label(current),
          semanticFormatterCallback: (value) =>
              _label(AppTextSize.values[value.round()]),
          onChanged: settings == null || settings.isSaving
              ? null
              : (value) => setState(
                  () => _dragging = AppTextSize.values[value.round()],
                ),
          onChangeEnd: settings == null
              ? null
              : (value) => _commit(settings, AppTextSize.values[value.round()]),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (final size in AppTextSize.values)
              Text(
                _label(size),
                style: AppTypography.label.copyWith(
                  color: size == current ? AppColors.ink : AppColors.inkMuted,
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        // Previews the dragged size immediately, before it is saved and applied.
        MediaQuery(
          data: media.copyWith(textScaler: TextScaler.linear(current.scale)),
          child: const Text(
            AppStrings.settingsTextSizePreview,
            style: AppTypography.body,
          ),
        ),
      ],
    );
  }
}
