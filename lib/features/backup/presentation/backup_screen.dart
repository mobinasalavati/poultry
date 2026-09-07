import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../../app/app_strings.dart';
import '../../../app/design/primary_action.dart';
import '../../../app/design/section.dart';
import '../../../app/design/tokens.dart';
import '../../../core/backup/backup_service.dart';
import '../../../core/date/jalali_date_service.dart';
import '../../../core/format/persian_numerals.dart';
import '../application/backup_controller.dart';

/// The single screen for both directions of the backup flow: exporting an
/// encrypted `.pfbackup` file, and restoring farm data from one.
///
/// Restoring replaces all farm data, so the restore side deliberately never
/// collapses to a single tap: pick a file, inspect+confirm a summary of what
/// it contains, then confirm the app's own PIN — only that last step writes
/// anything to the database (see [_handleRestore]).
final class BackupScreen extends StatefulWidget {
  const BackupScreen({
    required this.controller,
    this.pickFile,
    this.saveFile,
    super.key,
  });

  final BackupController controller;

  /// Overrides `FilePicker.pickFile` — production code never passes this
  /// (defaults to the real plugin call); tests inject a fake to avoid
  /// `MissingPluginException` under `flutter_test`.
  final Future<PlatformFile?> Function({required FileType type})? pickFile;

  /// Overrides `FilePicker.saveFile` — same reasoning as [pickFile].
  final Future<Uri?> Function({
    required String dialogTitle,
    required String fileName,
    required Uint8List bytes,
  })? saveFile;

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

final class _BackupScreenState extends State<BackupScreen> {
  final _exportPasswordController = TextEditingController();
  final _exportPasswordConfirmController = TextEditingController();

  String? _exportError;
  bool _exportBusy = false;
  bool _restoreBusy = false;

  /// Set once a restore has succeeded. The in-memory app state is stale at
  /// that point (every screen's cached data refers to what was just
  /// overwritten), so this screen deliberately stops offering any further
  /// interaction rather than attempting to hot-reload app state.
  bool _restoreCompleted = false;

  @override
  void dispose() {
    _exportPasswordController.dispose();
    _exportPasswordConfirmController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.backupScreenTitle)),
      body: _restoreCompleted ? _restoreCompletedView() : _formView(),
    );
  }

  Widget _restoreCompletedView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Text(
          AppStrings.backupRestoreSuccessMessage,
          textAlign: TextAlign.center,
          style: AppTypography.body.copyWith(color: AppColors.ink),
        ),
      ),
    );
  }

  Widget _formView() {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.screenPadding),
      children: [
        Section(
          title: AppStrings.backupExportSectionTitle,
          children: [
            TextField(
              controller: _exportPasswordController,
              obscureText: true,
              onChanged: (_) => _clearExportError(),
              decoration: const InputDecoration(
                labelText: AppStrings.backupPasswordLabel,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _exportPasswordConfirmController,
              obscureText: true,
              onChanged: (_) => _clearExportError(),
              decoration: const InputDecoration(
                labelText: AppStrings.backupPasswordConfirmLabel,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              AppStrings.backupExportPasswordHint,
              style: AppTypography.label.copyWith(color: AppColors.inkMuted),
            ),
            if (_exportError != null)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.md),
                child: Text(
                  _exportError!,
                  style: AppTypography.body.copyWith(color: AppColors.rust),
                ),
              ),
            const SizedBox(height: AppSpacing.lg),
            PrimaryAction(
              label: AppStrings.backupExportAction,
              icon: Icons.save,
              onPressed: _exportBusy ? null : _handleExport,
              busy: _exportBusy,
            ),
          ],
        ),
        Section(
          title: AppStrings.backupRestoreSectionTitle,
          children: [
            Text(
              AppStrings.backupRestoreWarning,
              style: AppTypography.body.copyWith(color: AppColors.rust),
            ),
            const SizedBox(height: AppSpacing.lg),
            PrimaryAction(
              label: AppStrings.backupPickFileAction,
              icon: Icons.upload_file,
              onPressed: _restoreBusy ? null : _handleRestore,
              busy: _restoreBusy,
            ),
          ],
        ),
      ],
    );
  }

  /// Clears a stale export validation error as soon as the farmer starts
  /// editing either password field, rather than leaving it displayed until
  /// the next tap of the export button. No-op if there's nothing to clear.
  void _clearExportError() {
    if (_exportError != null) {
      setState(() => _exportError = null);
    }
  }

  Future<void> _handleExport() async {
    final password = _exportPasswordController.text;
    final confirmation = _exportPasswordConfirmController.text;

    // (a) both fields non-empty and equal.
    if (password.isEmpty || confirmation.isEmpty || password != confirmation) {
      setState(() => _exportError = AppStrings.backupPasswordMismatchError);
      return;
    }
    // (b) length >= 8. Checked after (a) so that two empty-but-equal fields
    // surface the more specific "too short" message.
    if (password.length < 8) {
      setState(() => _exportError = AppStrings.backupPasswordTooShortError);
      return;
    }

    setState(() {
      _exportError = null;
      _exportBusy = true;
    });
    try {
      final bytes = await widget.controller.export(password: password);
      // formatJalali returns Persian digits with '/' separators — unsafe as
      // a filename. toLatinDigits + replacing '/' with '-' gives a clean
      // ASCII filename using only existing public helpers.
      final fileName =
          'poultryfarm-backup-${toLatinDigits(formatJalali(DateTime.now())).replaceAll('/', '-')}.pfbackup';
      final savedUri = await (widget.saveFile ?? FilePicker.saveFile)(
        dialogTitle: AppStrings.backupExportAction,
        fileName: fileName,
        bytes: bytes,
      );
      if (savedUri == null) {
        // User cancelled the save-file dialog: a plain cancellation, not an
        // error.
        return;
      }
      _showMessage(AppStrings.backupExportSuccessMessage);
    } catch (_) {
      _showMessage(AppStrings.backupErrorGeneric);
    } finally {
      if (mounted) setState(() => _exportBusy = false);
    }
  }

  Future<void> _handleRestore() async {
    setState(() => _restoreBusy = true);
    try {
      final file = await (widget.pickFile ?? FilePicker.pickFile)(
        type: FileType.any,
      );
      if (file == null) return; // Cancelled: no error.
      final bytes = await file.readAsBytes();

      final password = await _promptForText(
        title: AppStrings.backupRestorePasswordDialogTitle,
        label: AppStrings.backupRestorePasswordLabel,
      );
      if (password == null) return; // Cancelled: no error.

      final BackupSummary summary;
      try {
        summary = await widget.controller.inspect(bytes, password: password);
      } catch (error) {
        _showMessage(_mapRestoreError(error));
        return;
      }

      final confirmed = await _confirmRestoreSummary(summary);
      if (!confirmed) return; // Dismissed/cancelled: must not call restore.

      final pin = await _promptForText(
        title: AppStrings.backupRestorePinDialogTitle,
        label: AppStrings.backupRestorePinLabel,
        keyboardType: TextInputType.number,
      );
      if (pin == null) return; // Cancelled: nothing written.

      // Only past this point is anything written to the database.
      try {
        await widget.controller.restore(bytes, password: password, pin: pin);
      } catch (error) {
        _showMessage(_mapRestoreError(error));
        return;
      }

      if (mounted) setState(() => _restoreCompleted = true);
    } catch (_) {
      _showMessage(AppStrings.backupErrorGeneric);
    } finally {
      if (mounted) setState(() => _restoreBusy = false);
    }
  }

  Future<bool> _confirmRestoreSummary(BackupSummary summary) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(AppStrings.backupRestoreSummaryTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${AppStrings.backupRestoreSummaryExportedAtPrefix}'
              '${formatJalali(summary.exportedAt)}',
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              '${AppStrings.backupRestoreSummaryFlockCountPrefix}'
              '${toPersianDigits('${summary.flockCount}')}',
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              '${AppStrings.backupRestoreSummaryActiveFlockCountPrefix}'
              '${toPersianDigits('${summary.activeFlockCount}')}',
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              AppStrings.backupRestoreWarning,
              style: AppTypography.body.copyWith(color: AppColors.rust),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text(AppStrings.backupRestoreCancelAction),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(AppStrings.backupRestoreConfirmAction),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  Future<String?> _promptForText({
    required String title,
    required String label,
    TextInputType? keyboardType,
  }) async {
    final controller = TextEditingController();
    try {
      return await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(title),
          content: TextField(
            controller: controller,
            obscureText: true,
            keyboardType: keyboardType,
            decoration: InputDecoration(labelText: label),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text(AppStrings.backupDialogCancelAction),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(controller.text),
              child: const Text(AppStrings.backupDialogConfirmAction),
            ),
          ],
        ),
      );
    } finally {
      controller.dispose();
    }
  }

  /// Maps a `BackupRestoreException`'s `.message` (or a stray `ArgumentError`
  /// — see `BackupCrypto`) to the exact Persian string this repo shows for
  /// it. Never surfaces the raw English message.
  String _mapRestoreError(Object error) {
    if (error is BackupRestoreException) {
      final message = error.message;
      if (message.startsWith('Unable to read backup: ')) {
        return AppStrings.backupErrorUnreadableOrWrongPassword;
      }
      if (message == 'Invalid backup document' ||
          message == 'Backup flock data is invalid') {
        return AppStrings.backupErrorInvalidFormat;
      }
      if (message == 'Backup contains more than one active flock') {
        return AppStrings.backupErrorTooManyActiveFlocks;
      }
      if (message == 'Current PIN verification failed') {
        return AppStrings.backupErrorWrongPin;
      }
      return AppStrings.backupErrorGeneric;
    }
    if (error is ArgumentError) {
      return AppStrings.backupErrorUnreadableOrWrongPassword;
    }
    return AppStrings.backupErrorGeneric;
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
}
