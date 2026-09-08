import 'package:flutter/material.dart';

import '../../../app/app_strings.dart';
import '../../../app/design/section.dart';
import '../../../app/design/tokens.dart';
import '../../../core/money/money.dart';
import '../../authentication/application/auth_controller.dart';
import '../../authentication/presentation/change_pin_screen.dart';
import '../../backup/application/backup_controller.dart';
import '../../backup/presentation/backup_screen.dart';

final class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    required this.farmName,
    required this.currencyUnit,
    required this.biometricEnabled,
    required this.onCurrencyChanged,
    required this.onBiometricChanged,
    required this.backupController,
    required this.authController,
    super.key,
  });

  final String farmName;
  final CurrencyUnit currencyUnit;
  final bool biometricEnabled;
  final Future<bool> Function(CurrencyUnit unit) onCurrencyChanged;
  final Future<bool> Function(bool enabled) onBiometricChanged;
  final BackupController backupController;
  final AuthController authController;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

final class _SettingsScreenState extends State<SettingsScreen> {
  late CurrencyUnit _currencyUnit;
  late bool _biometricEnabled;
  bool _isUpdatingCurrency = false;
  bool _isUpdatingBiometric = false;

  @override
  void initState() {
    super.initState();
    _currencyUnit = widget.currencyUnit;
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
            title: AppStrings.settingsAccountSectionTitle,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.account_circle_outlined,
                    color: AppColors.inkMuted,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.farmName,
                          style: AppTypography.body.copyWith(
                            color: AppColors.ink,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          _biometricEnabled
                              ? AppStrings.settingsBiometricEnabledCaption
                              : AppStrings.settingsPasswordEnabledCaption,
                          style: AppTypography.label.copyWith(
                            color: AppColors.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              SizedBox(
                width: double.infinity,
                child: Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    onTap: _openChangePin,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: AppSpacing.targetMin,
                      ),
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              AppStrings.settingsChangePinLabel,
                              style: AppTypography.body.copyWith(
                                color: AppColors.ink,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              AppStrings.settingsChangePinSubtitle,
                              style: AppTypography.label.copyWith(
                                color: AppColors.inkMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          Section(
            title: AppStrings.settingsDisplaySecuritySectionTitle,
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
              SwitchListTile(
                title: const Text(AppStrings.settingsEnableBiometricLabel),
                value: _biometricEnabled,
                onChanged: _isUpdatingBiometric ? null : _updateBiometric,
              ),
            ],
          ),
          Section(
            title: AppStrings.settingsBackupSectionTitle,
            children: [
              SizedBox(
                width: double.infinity,
                child: Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    onTap: _openBackup,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: AppSpacing.targetMin,
                      ),
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              AppStrings.settingsBackupEncryptedLabel,
                              style: AppTypography.body.copyWith(
                                color: AppColors.ink,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              AppStrings.settingsBackupSubtitle,
                              style: AppTypography.label.copyWith(
                                color: AppColors.inkMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _openBackup() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => BackupScreen(controller: widget.backupController),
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
