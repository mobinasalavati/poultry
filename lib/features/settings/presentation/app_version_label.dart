import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../app/app_strings.dart';
import '../../../app/design/tokens.dart';
import '../../../core/format/persian_numerals.dart';

/// Shows the installed app version ("نسخهٔ برنامه: ۱٫۰٫۳ (۴)"), read from the
/// platform. Renders nothing while loading or if the platform cannot say.
final class AppVersionLabel extends StatelessWidget {
  const AppVersionLabel({super.key});

  static Future<PackageInfo?> _load() async {
    try {
      return await PackageInfo.fromPlatform();
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<PackageInfo?>(
    future: _load(),
    builder: (context, snapshot) {
      final info = snapshot.data;
      if (info == null) return const SizedBox.shrink();
      final build = info.buildNumber.isEmpty ? '' : ' (${info.buildNumber})';
      final version = toPersianDigits('${info.version}$build');
      return Padding(
        padding: const EdgeInsets.only(top: AppSpacing.md),
        child: Center(
          child: Text(
            '${AppStrings.settingsVersionLabel}: $version',
            style: AppTypography.label.copyWith(color: AppColors.inkMuted),
          ),
        ),
      );
    },
  );
}
