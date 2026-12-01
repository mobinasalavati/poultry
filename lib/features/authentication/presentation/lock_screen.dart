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
    final unlocked = await widget.authController.unlockWithPin(
      _pinController.text,
    );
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
      backgroundColor: AppColors.pine,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: constraints.maxHeight - AppSpacing.xxl,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
                    child: _LockHeader(),
                  ),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.xl),
                    decoration: BoxDecoration(
                      color: AppColors.paper,
                      borderRadius: BorderRadius.circular(
                        AppSpacing.cardRadius,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          AppStrings.lockWelcome,
                          textAlign: TextAlign.center,
                          style: AppTypography.title,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          AppStrings.lockEntryHint,
                          textAlign: TextAlign.center,
                          style: AppTypography.label.copyWith(
                            color: AppColors.inkMuted,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xl),
                        TextField(
                          controller: _pinController,
                          keyboardType: TextInputType.number,
                          obscureText: true,
                          textAlign: TextAlign.center,
                          textDirection: TextDirection.ltr,
                          style: AppTypography.metric,
                          enableSuggestions: false,
                          autocorrect: false,
                          textInputAction: TextInputAction.done,
                          onChanged: (_) {
                            if (_error != null) setState(() => _error = null);
                          },
                          onSubmitted: (_) => _submit(),
                          decoration: const InputDecoration(
                            labelText: AppStrings.lockPinLabel,
                            prefixIcon: Icon(Icons.lock_outline),
                            floatingLabelBehavior: FloatingLabelBehavior.always,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        if (message != null) ...[
                          Text(
                            message,
                            textAlign: TextAlign.center,
                            style: AppTypography.label.copyWith(
                              color: AppColors.rust,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                        ],
                        PrimaryAction(
                          label: AppStrings.lockSubmitAction,
                          icon: Icons.lock_open,
                          onPressed: _submitEnabled ? _submit : null,
                          busy: _busy,
                        ),
                        if (widget.biometricEnabled) ...[
                          const SizedBox(height: AppSpacing.sm),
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
                  const SizedBox(height: AppSpacing.xl),
                  Text(
                    AppStrings.lockPrivacyHint,
                    textAlign: TextAlign.center,
                    style: AppTypography.label.copyWith(
                      color: AppColors.paperRaised,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LockHeader extends StatelessWidget {
  const _LockHeader();
  @override
  Widget build(BuildContext context) => Column(
    children: [
      const CircleAvatar(
        radius: 28,
        backgroundColor: AppColors.mint,
        child: Icon(Icons.egg_outlined, size: 32, color: AppColors.pine),
      ),
      const SizedBox(height: AppSpacing.md),
      Text(
        AppStrings.lockAppTitle,
        style: AppTypography.title.copyWith(color: AppColors.paperRaised),
      ),
      const SizedBox(height: AppSpacing.xs),
      Text(
        AppStrings.lockWelcomeHint,
        style: AppTypography.label.copyWith(color: AppColors.paperRaised),
      ),
    ],
  );
}
