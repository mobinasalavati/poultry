import 'package:flutter/material.dart';

import '../../../app/app_strings.dart';
import '../../../app/design/primary_action.dart';
import '../../../app/design/section.dart';
import '../../../app/design/tokens.dart';
import '../../../core/licensing/license_models.dart';
import '../../../core/licensing/license_repository.dart';

final class LicenseActivationScreen extends StatefulWidget {
  const LicenseActivationScreen({required this.repository, super.key});

  final LocalLicenseRepository repository;

  @override
  State<LicenseActivationScreen> createState() =>
      _LicenseActivationScreenState();
}

final class _LicenseActivationScreenState
    extends State<LicenseActivationScreen> {
  final _licenseController = TextEditingController();
  String? _message;
  bool _success = false;
  bool _busy = false;

  @override
  void dispose() {
    _licenseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.licenseActivationTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: [
          Section(
            title: AppStrings.licenseActivationSectionTitle,
            children: [
              const Text(
                AppStrings.licenseActivationInstructions,
                style: AppTypography.body,
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: _licenseController,
                maxLines: 5,
                decoration: const InputDecoration(
                  labelText: AppStrings.licenseActivationCodeLabel,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          PrimaryAction(
            label: AppStrings.licenseActivationAction,
            icon: Icons.check,
            onPressed: _activate,
            busy: _busy,
          ),
          if (_message != null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.lg),
              child: Text(
                _message!,
                style: AppTypography.body.copyWith(
                  color: _success ? AppColors.pine : AppColors.rust,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _activate() async {
    try {
      final signed = SignedLicense.fromSerialized(_licenseController.text);
      setState(() => _busy = true);
      final result = await widget.repository.activate(signed);
      if (!mounted) return;
      setState(() {
        _success = result.isValid;
        _message = result.isValid
            ? AppStrings.licenseActivationSuccessMessage
            : '${AppStrings.licenseActivationInvalidCodeLabelPrefix}${result.status.name}';
      });
    } on FormatException {
      if (mounted) {
        setState(() {
          _success = false;
          _message = AppStrings.licenseActivationInvalidFormatMessage;
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}
