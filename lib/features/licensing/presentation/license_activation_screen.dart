import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/app_strings.dart';
import '../../../app/design/primary_action.dart';
import '../../../app/design/section.dart';
import '../../../app/design/tokens.dart';
import '../../../core/licensing/license_repository.dart';
import '../../../core/licensing/license_verifier.dart';

final class LicenseActivationScreen extends StatefulWidget {
  const LicenseActivationScreen({
    required this.repository,
    required this.onActivated,
    this.onOpenBackup,
    super.key,
  });

  final LicenseRepository repository;
  final VoidCallback onActivated;

  /// Provided when farm data already exists (`hasProfile == true`), keeping
  /// backup export reachable even if activation fails or is pending.
  final VoidCallback? onOpenBackup;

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
            title: AppStrings.licenseInstallationSectionTitle,
            children: [
              const Text(
                AppStrings.licenseInstallationHint,
                style: AppTypography.body,
              ),
              const SizedBox(height: AppSpacing.sm),
              Directionality(
                textDirection: TextDirection.ltr,
                child: SelectableText(
                  widget.repository.installationId,
                  style: AppTypography.label.copyWith(color: AppColors.ink),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, AppSpacing.targetSecondary),
                ),
                onPressed: _copyInstallationId,
                icon: const Icon(Icons.copy_outlined),
                label: const Text(AppStrings.licenseCopyInstallationIdAction),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Section(
            title: AppStrings.licenseActivationSectionTitle,
            children: [
              const Text(
                AppStrings.licenseActivationInstructions,
                style: AppTypography.body,
              ),
              const SizedBox(height: AppSpacing.md),
              Directionality(
                textDirection: TextDirection.ltr,
                child: TextField(
                  controller: _licenseController,
                  maxLines: 5,
                  decoration: const InputDecoration(
                    labelText: AppStrings.licenseActivationCodeLabel,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          PrimaryAction(
            label: AppStrings.licenseActivationAction,
            icon: Icons.check,
            onPressed: _busy ? null : _activate,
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
          if (widget.onOpenBackup != null) ...[
            const SizedBox(height: AppSpacing.xl),
            Section(
              title: AppStrings.licenseBackupSectionTitle,
              children: [
                const Text(
                  AppStrings.licenseBackupHint,
                  style: AppTypography.body,
                ),
                const SizedBox(height: AppSpacing.md),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, AppSpacing.targetSecondary),
                  ),
                  onPressed: widget.onOpenBackup,
                  icon: const Icon(Icons.backup_outlined),
                  label: const Text(AppStrings.licenseBackupAction),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _copyInstallationId() async {
    await Clipboard.setData(
      ClipboardData(text: widget.repository.installationId),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(AppStrings.licenseInstallationCopiedSnackbar),
      ),
    );
  }

  Future<void> _activate() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final result = await widget.repository.activateCode(
        _licenseController.text.trim(),
      );
      if (!mounted) return;
      setState(() {
        _success = result.isValid;
        _message = result.isValid
            ? AppStrings.licenseActivationSuccessMessage
            : _errorMessageFor(result.status);
      });
      if (result.isValid) {
        widget.onActivated();
      }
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

  String _errorMessageFor(LicenseVerificationStatus status) => switch (status) {
    LicenseVerificationStatus.valid =>
      AppStrings.licenseActivationSuccessMessage,
    LicenseVerificationStatus.invalidSignature =>
      AppStrings.licenseInvalidSignatureMessage,
    LicenseVerificationStatus.unsupportedEntitlement =>
      AppStrings.licenseUnsupportedEntitlementMessage,
    LicenseVerificationStatus.expired => AppStrings.licenseExpiredMessage,
    LicenseVerificationStatus.invalidPayload =>
      AppStrings.licenseActivationInvalidFormatMessage,
    LicenseVerificationStatus.wrongInstallation =>
      AppStrings.licenseWrongInstallationMessage,
  };
}
