import 'package:flutter/material.dart';

import '../../../app/app_strings.dart';
import '../../../app/design/section.dart';
import '../../../app/design/tokens.dart';
import '../../../core/money/money.dart';
import '../../../core/units/farm_units.dart';
import '../../authentication/application/auth_controller.dart';
import '../../authentication/presentation/change_pin_screen.dart';
import '../../backup/application/backup_controller.dart';
import '../../backup/presentation/backup_screen.dart';
import '../../farms/application/farm_controller.dart';
import '../../farms/application/farm_selection_controller.dart';
import '../../farms/presentation/farm_management_screen.dart';
import 'app_version_label.dart';
import 'text_size_settings.dart';
import 'update_settings.dart';

final class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    required this.farmName,
    required this.currencyUnit,
    required this.feedUnit,
    required this.waterUnit,
    required this.biometricEnabled,
    required this.onCurrencyChanged,
    required this.onFeedUnitChanged,
    required this.onWaterUnitChanged,
    required this.onBiometricChanged,
    required this.backupController,
    required this.authController,
    required this.farmController,
    required this.selection,
    super.key,
  });

  final String farmName;
  final CurrencyUnit currencyUnit;
  final FeedUnit feedUnit;
  final WaterUnit waterUnit;
  final bool biometricEnabled;
  final Future<bool> Function(CurrencyUnit unit) onCurrencyChanged;
  final Future<bool> Function(FeedUnit unit) onFeedUnitChanged;
  final Future<bool> Function(WaterUnit unit) onWaterUnitChanged;
  final Future<bool> Function(bool enabled) onBiometricChanged;
  final BackupController backupController;
  final AuthController authController;
  final FarmController farmController;
  final FarmSelectionController selection;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

final class _SettingsScreenState extends State<SettingsScreen> {
  late CurrencyUnit _currencyUnit;
  late FeedUnit _feedUnit;
  late WaterUnit _waterUnit;
  late bool _biometricEnabled;
  bool _isUpdatingCurrency = false;
  bool _isUpdatingFeedUnit = false;
  bool _isUpdatingWaterUnit = false;
  bool _isUpdatingBiometric = false;

  @override
  void initState() {
    super.initState();
    _currencyUnit = widget.currencyUnit;
    _feedUnit = widget.feedUnit;
    _waterUnit = widget.waterUnit;
    _biometricEnabled = widget.biometricEnabled;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.settingsTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: [
          Section(
            title: AppStrings.farmsTitle,
            children: [
              Text(widget.farmName, style: AppTypography.body),
              const SizedBox(height: AppSpacing.sm),
              FilledButton.icon(
                onPressed: () => _openFarms(startWithAdd: true),
                icon: const Icon(Icons.add),
                label: const Text(AppStrings.farmNewAction),
              ),
              _settingsLink(
                title: AppStrings.farmManageAction,
                subtitle: AppStrings.farmsSettingsSubtitle,
                icon: Icons.home_work_outlined,
                onTap: _openFarms,
              ),
            ],
          ),
          const TextSizeSettings(),
          Section(
            title: AppStrings.settingsUnitsSectionTitle,
            children: [
              DropdownButtonFormField<CurrencyUnit>(
                initialValue: _currencyUnit,
                decoration: const InputDecoration(
                  labelText: AppStrings.settingsCurrencyUnitLabel,
                ),
                items: const [
                  DropdownMenuItem(
                    value: CurrencyUnit.toman,
                    child: Text(AppStrings.settingsCurrencyToman),
                  ),
                  DropdownMenuItem(
                    value: CurrencyUnit.rial,
                    child: Text(AppStrings.settingsCurrencyRial),
                  ),
                ],
                onChanged: _isUpdatingCurrency ? null : _updateCurrency,
              ),
              const SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<FeedUnit>(
                initialValue: _feedUnit,
                decoration: const InputDecoration(
                  labelText: AppStrings.settingsFeedUnitLabel,
                ),
                items: FeedUnit.values
                    .map(
                      (unit) => DropdownMenuItem(
                        value: unit,
                        child: Text(feedUnitLabel(unit)),
                      ),
                    )
                    .toList(),
                onChanged: _isUpdatingFeedUnit ? null : _updateFeedUnit,
              ),
              const SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<WaterUnit>(
                initialValue: _waterUnit,
                decoration: const InputDecoration(
                  labelText: AppStrings.settingsWaterUnitLabel,
                ),
                items: WaterUnit.values
                    .map(
                      (unit) => DropdownMenuItem(
                        value: unit,
                        child: Text(waterUnitLabel(unit)),
                      ),
                    )
                    .toList(),
                onChanged: _isUpdatingWaterUnit ? null : _updateWaterUnit,
              ),
            ],
          ),
          Section(
            title: AppStrings.settingsSecuritySectionTitle,
            children: [
              Text(
                _biometricEnabled
                    ? AppStrings.settingsBiometricEnabledCaption
                    : AppStrings.settingsPasswordEnabledCaption,
                style: AppTypography.label.copyWith(color: AppColors.inkMuted),
              ),
              _settingsLink(
                title: AppStrings.settingsChangePinLabel,
                subtitle: AppStrings.settingsChangePinSubtitle,
                icon: Icons.lock_outline,
                onTap: _openChangePin,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(AppStrings.settingsEnableBiometricLabel),
                value: _biometricEnabled,
                onChanged: _isUpdatingBiometric ? null : _updateBiometric,
              ),
            ],
          ),
          Section(
            title: AppStrings.settingsBackupSectionTitle,
            children: [
              _settingsLink(
                title: AppStrings.settingsBackupEncryptedLabel,
                subtitle: AppStrings.settingsBackupSubtitle,
                icon: Icons.backup_outlined,
                onTap: _openBackup,
              ),
            ],
          ),
          const UpdateSettings(),
          const AppVersionLabel(),
        ],
      ),
    );
  }

  Widget _settingsLink({
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
  }) => Material(
    type: MaterialType.transparency,
    child: ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: AppColors.inkMuted),
      title: Text(title, style: AppTypography.body),
      subtitle: Text(subtitle, style: AppTypography.label),
      // Always ">" (the user asked for it in this RTL app): pinned to LTR so the
      // glyph does not flip with the surrounding text direction.
      trailing: const Directionality(
        textDirection: TextDirection.ltr,
        child: Icon(Icons.chevron_right),
      ),
      onTap: onTap,
    ),
  );

  Future<void> _openBackup() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => BackupScreen(controller: widget.backupController),
      ),
    );
  }

  Future<void> _openFarms({bool startWithAdd = false}) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => FarmManagementScreen(
          controller: widget.farmController,
          selection: widget.selection,
          startWithAdd: startWithAdd,
        ),
      ),
    );
  }

  Future<void> _openChangePin() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => ChangePinScreen(authController: widget.authController),
      ),
    );
  }

  Future<void> _updateCurrency(CurrencyUnit? unit) async {
    if (unit == null || _isUpdatingCurrency) return;
    setState(() => _isUpdatingCurrency = true);
    final applied = await widget.onCurrencyChanged(unit);
    if (mounted) {
      setState(() {
        _isUpdatingCurrency = false;
        if (applied) _currencyUnit = unit;
      });
      if (!applied) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(AppStrings.settingsCurrencyUpdateFailedSnackbar),
          ),
        );
      }
    }
  }

  Future<void> _updateFeedUnit(FeedUnit? unit) async {
    if (unit == null || _isUpdatingFeedUnit) return;
    setState(() => _isUpdatingFeedUnit = true);
    final applied = await widget.onFeedUnitChanged(unit);
    if (mounted) {
      setState(() {
        _isUpdatingFeedUnit = false;
        if (applied) _feedUnit = unit;
      });
      if (!applied) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(AppStrings.settingsFeedUnitUpdateFailedSnackbar),
          ),
        );
      }
    }
  }

  Future<void> _updateWaterUnit(WaterUnit? unit) async {
    if (unit == null || _isUpdatingWaterUnit) return;
    setState(() => _isUpdatingWaterUnit = true);
    final applied = await widget.onWaterUnitChanged(unit);
    if (mounted) {
      setState(() {
        _isUpdatingWaterUnit = false;
        if (applied) _waterUnit = unit;
      });
      if (!applied) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(AppStrings.settingsWaterUnitUpdateFailedSnackbar),
          ),
        );
      }
    }
  }

  Future<void> _updateBiometric(bool enabled) async {
    setState(() => _isUpdatingBiometric = true);
    final applied = await widget.onBiometricChanged(enabled);
    if (mounted) {
      setState(() {
        _isUpdatingBiometric = false;
        if (applied) _biometricEnabled = enabled;
      });
      if (!applied && enabled) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(AppStrings.settingsBiometricUnavailableSnackbar),
          ),
        );
      }
    }
  }
}
