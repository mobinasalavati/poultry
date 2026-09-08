import 'dart:async';

import 'package:flutter/material.dart';

import '../../../app/app_strings.dart';
import '../../../app/design/primary_action.dart';
import '../../../app/design/tokens.dart';
import '../../../core/format/persian_numerals.dart';
import '../application/auth_controller.dart';

/// The cold-start unlock gate. Attempts biometrics once (when enabled) and
/// otherwise falls back to an obscured numeric PIN field.
///
/// [onUnlocked] is invoked at most once, on the first successful unlock via
/// either path. Wiring this screen into app startup is a later task's job.
final class LockScreen extends StatefulWidget {
  const LockScreen({
    required this.authController,
    required this.biometricEnabled,
    required this.onUnlocked,
    super.key,
  });

  final AuthController authController;

  /// Whether the farmer opted into biometric unlock during onboarding. When
  /// true, biometrics are tried automatically on entry and a manual retry
  /// button is shown; the PIN path always stays available regardless.
  final bool biometricEnabled;

  /// Called once when the app is unlocked.
  final VoidCallback onUnlocked;

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  /// Consecutive PIN failures before the submit action is temporarily
  /// disabled. Kept in memory only — it resets on app restart by design, so
  /// a farmer can never be permanently locked out.
  static const _maxAttempts = 5;
  static const _lockoutDuration = Duration(seconds: 30);

  final _pinController = TextEditingController();

  bool _busy = false;
  bool _unlocked = false;
  int _failedAttempts = 0;
  String? _error;

  Timer? _lockoutTimer;
  int _lockoutRemaining = 0;

  @override
  void initState() {
    super.initState();
    if (widget.biometricEnabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _attemptBiometric());
    }
  }

  @override
  void dispose() {
    _lockoutTimer?.cancel();
    _pinController.dispose();
    super.dispose();
  }

  bool get _submitEnabled => !_busy && _lockoutRemaining == 0;

  void _handleUnlocked() {
    if (_unlocked) return;
    _unlocked = true;
    widget.onUnlocked();
  }

  Future<void> _attemptBiometric() async {
    if (_busy || _unlocked) return;
    setState(() => _busy = true);
    final unlocked = await widget.authController.unlockWithBiometrics();
    if (!mounted) return;
    setState(() => _busy = false);
    // On failure or unavailability, stay on the PIN field silently.
    if (unlocked) _handleUnlocked();
  }

  Future<void> _submit() async {
    if (!_submitEnabled) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final unlocked =
        await widget.authController.unlockWithPin(_pinController.text);
    if (!mounted) return;

    if (unlocked) {
      _failedAttempts = 0;
      setState(() => _busy = false);
      _handleUnlocked();
      return;
    }

    _failedAttempts += 1;
    _pinController.clear();
    setState(() {
      _busy = false;
      // Identical message whether the PIN was wrong or none is stored —
      // never reveal which.
      _error = AppStrings.lockWrongPinError;
      if (_failedAttempts >= _maxAttempts) _startLockout();
    });
  }

  void _startLockout() {
    _lockoutRemaining = _lockoutDuration.inSeconds;
    _lockoutTimer?.cancel();
    _lockoutTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        _lockoutRemaining -= 1;
        if (_lockoutRemaining <= 0) {
          _lockoutRemaining = 0;
          _failedAttempts = 0;
          _error = null;
          timer.cancel();
          _lockoutTimer = null;
        }
      });
    });
  }

  String? get _message {
    if (_lockoutRemaining > 0) {
      return '${AppStrings.lockRateLimitedMessagePrefix}'
          '${toPersianDigits('$_lockoutRemaining')}'
          '${AppStrings.lockRateLimitedMessageSuffix}';
    }
    return _error;
  }

  @override
  Widget build(BuildContext context) {
    final message = _message;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const _LockHeader(),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.xl),
                children: [
                  TextField(
                    controller: _pinController,
                    keyboardType: TextInputType.number,
                    obscureText: true,
                    textInputAction: TextInputAction.done,
                    onChanged: (_) {
                      if (_error != null) setState(() => _error = null);
                    },
                    onSubmitted: (_) => _submit(),
                    decoration: const InputDecoration(
                      labelText: AppStrings.lockPinLabel,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  if (message != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                      child: Text(
                        message,
                        style: AppTypography.body
                            .copyWith(color: AppColors.rust),
                      ),
                    ),
                  PrimaryAction(
                    label: AppStrings.lockSubmitAction,
                    icon: Icons.lock_open,
                    onPressed: _submitEnabled ? _submit : null,
                    busy: _busy,
                  ),
                  if (widget.biometricEnabled) ...[
                    const SizedBox(height: AppSpacing.lg),
                    TextButton.icon(
                      onPressed: _busy ? null : _attemptBiometric,
                      icon: const Icon(Icons.fingerprint),
                      label: const Text(
                        AppStrings.lockBiometricRetryAction,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The full-bleed amber band carrying the app title. A plan-authorized use
/// of the saturated surface, matching the onboarding header and the day band.
class _LockHeader extends StatelessWidget {
  const _LockHeader();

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
            AppStrings.lockAppTitle,
            style: AppTypography.title.copyWith(color: AppColors.onAmber),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
