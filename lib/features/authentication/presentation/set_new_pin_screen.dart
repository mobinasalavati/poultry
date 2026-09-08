import 'package:flutter/material.dart';

import '../../../app/app_strings.dart';
import '../../../app/design/primary_action.dart';
import '../../../app/design/tokens.dart';
import '../../../core/security/pin_service.dart';
import '../application/auth_controller.dart';

/// Shown when an `AppProfiles` row exists but the phone's secure storage holds
/// no PIN hash — the storage was cleared (an app-data wipe on some devices, or
/// a restore onto a new device). `unlockWithPin` would then return `false`
/// forever, so the plain lock screen can never open. The database itself is
/// still readable because its encryption key is independent of the PIN, so the
/// safe recovery is to let the farmer set a new PIN now.
///
/// This is deliberately NOT a backdoor: reaching it requires physical
/// possession of an already-unlocked phone whose secure storage was already
/// wiped — strictly weaker than an attacker simply holding the device. Do not
/// "harden" this path away.
final class SetNewPinScreen extends StatefulWidget {
  const SetNewPinScreen({
    required this.authController,
    required this.onPinSet,
    super.key,
  });

  final AuthController authController;

  /// Called once, after the new PIN has been hashed and written to secure
  /// storage. The caller treats this exactly like a successful unlock.
  final VoidCallback onPinSet;

  @override
  State<SetNewPinScreen> createState() => _SetNewPinScreenState();
}

class _SetNewPinScreenState extends State<SetNewPinScreen> {
  final _pinController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _busy = false;
  bool _done = false;
  String? _error;

  @override
  void dispose() {
    _pinController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _clearError() {
    if (_error != null) setState(() => _error = null);
  }

  Future<void> _submit() async {
    if (_busy || _done) return;
    final pin = _pinController.text;
    if (pin != _confirmController.text) {
      setState(() => _error = AppStrings.setNewPinMismatchError);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      // Lenient passthrough, matching LockScreen: the raw text goes straight
      // to the controller, which normalises Persian/Arabic digits and
      // enforces the four-digit minimum via PinService.
      await widget.authController.configurePin(pin);
      if (!mounted) return;
      _done = true;
      setState(() => _busy = false);
      widget.onPinSet();
    } on PinValidationException {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = AppStrings.setNewPinTooShortError;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const _SetNewPinHeader(),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.xl),
                children: [
                  const Text(
                    AppStrings.setNewPinExplanation,
                    style: AppTypography.body,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  TextField(
                    controller: _pinController,
                    keyboardType: TextInputType.number,
                    obscureText: true,
                    textInputAction: TextInputAction.next,
                    onChanged: (_) => _clearError(),
                    decoration: const InputDecoration(
                      labelText: AppStrings.setNewPinLabel,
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
                      labelText: AppStrings.setNewPinConfirmLabel,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                      child: Text(
                        _error!,
                        style:
                            AppTypography.body.copyWith(color: AppColors.rust),
                      ),
                    ),
                  PrimaryAction(
                    label: AppStrings.setNewPinSubmitAction,
                    icon: Icons.lock_reset,
                    onPressed: _busy ? null : _submit,
                    busy: _busy,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The full-bleed amber band carrying the screen title. A plan-authorised use
/// of the saturated surface — this recovery screen stands in for the lock
/// screen in the cleared-storage case — matching the lock and onboarding
/// headers. Deliberately a private replica rather than a shared export.
class _SetNewPinHeader extends StatelessWidget {
  const _SetNewPinHeader();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.amber,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          vertical: AppSpacing.xl,
          horizontal: AppSpacing.lg,
        ),
        child: SizedBox(
          width: double.infinity,
          child: Text(
            AppStrings.setNewPinTitle,
            style: AppTypography.title.copyWith(color: AppColors.onAmber),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
