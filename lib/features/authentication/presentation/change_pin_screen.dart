import 'package:flutter/material.dart';

import '../../../app/app_strings.dart';
import '../../../app/design/primary_action.dart';
import '../../../app/design/tokens.dart';
import '../../../core/security/pin_service.dart';
import '../application/auth_controller.dart';

/// Pushed from the settings screen's account section. Lets the farmer replace
/// the stored PIN: current PIN -> new PIN -> confirm new PIN.
///
/// The current PIN is verified with [AuthController.unlockWithPin] *before*
/// [AuthController.configurePin] is ever called, so a wrong current PIN leaves
/// the stored hash byte-for-byte untouched. `configurePin` itself validates the
/// new PIN before writing, so a too-short/invalid new PIN also leaves the hash
/// untouched.
///
/// Deliberately NOT a cold-start gate — it is a normal pushed screen with an
/// `AppBar`, matching `SettingsScreen`/`BackupScreen`; no amber band here.
final class ChangePinScreen extends StatefulWidget {
  const ChangePinScreen({
    required this.authController,
    this.onChanged,
    super.key,
  });

  final AuthController authController;

  /// Called once, after the new PIN has been hashed and written to secure
  /// storage, just before the screen pops.
  final VoidCallback? onChanged;

  @override
  State<ChangePinScreen> createState() => _ChangePinScreenState();
}

class _ChangePinScreenState extends State<ChangePinScreen> {
  final _currentController = TextEditingController();
  final _newController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _busy = false;
  bool _done = false;
  String? _error;

  @override
  void dispose() {
    _currentController.dispose();
    _newController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _clearError() {
    if (_error != null) setState(() => _error = null);
  }

  Future<void> _submit() async {
    if (_busy || _done) return;

    final current = _currentController.text;
    final next = _newController.text;

    if (next != _confirmController.text) {
      setState(() => _error = AppStrings.changePinMismatchError);
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    // 1. Verify the CURRENT PIN first. `unlockWithPin` never throws and returns
    //    false for wrong-or-absent. On this path nothing is written.
    final currentOk = await widget.authController.unlockWithPin(current);
    if (!mounted) return;
    if (!currentOk) {
      setState(() {
        _busy = false;
        _error = AppStrings.changePinWrongCurrentError;
      });
      return;
    }

    // 2. Only now overwrite the stored hash. `configurePin` validates the new
    //    PIN (>= 4 digits, digits only) before writing, so a
    //    `PinValidationException` here still leaves the stored hash untouched.
    //    Raw field text is passed straight through; `PinService` normalises
    //    Persian/Arabic digits downstream.
    try {
      await widget.authController.configurePin(next);
    } on PinValidationException {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = AppStrings.changePinTooShortError;
      });
      return;
    }
    if (!mounted) return;

    _done = true;
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    widget.onChanged?.call();
    messenger.showSnackBar(
      const SnackBar(content: Text(AppStrings.changePinSuccessSnackbar)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.changePinTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: [
          TextField(
            controller: _currentController,
            keyboardType: TextInputType.number,
            obscureText: true,
            textInputAction: TextInputAction.next,
            onChanged: (_) => _clearError(),
            decoration: const InputDecoration(
              labelText: AppStrings.changePinCurrentLabel,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          TextField(
            controller: _newController,
            keyboardType: TextInputType.number,
            obscureText: true,
            textInputAction: TextInputAction.next,
            onChanged: (_) => _clearError(),
            decoration: const InputDecoration(
              labelText: AppStrings.changePinNewLabel,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          TextField(
            controller: _confirmController,
            keyboardType: TextInputType.number,
            obscureText: true,
            textInputAction: TextInputAction.done,
            onChanged: (_) => _clearError(),
            onSubmitted: (_) => _submit(),
            decoration: const InputDecoration(
              labelText: AppStrings.changePinConfirmLabel,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.lg),
              child: Text(
                _error!,
                style: AppTypography.body.copyWith(color: AppColors.rust),
              ),
            ),
          PrimaryAction(
            label: AppStrings.changePinSubmitAction,
            icon: Icons.lock_reset,
            onPressed: _busy ? null : _submit,
            busy: _busy,
          ),
        ],
      ),
    );
  }
}
