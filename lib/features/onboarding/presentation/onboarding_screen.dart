import 'package:flutter/material.dart';

import '../../../app/app_strings.dart';
import '../../../app/design/primary_action.dart';
import '../../../app/design/tokens.dart';
import '../../../core/money/money.dart';
import '../../../core/security/pin_service.dart';
import '../application/onboarding_controller.dart';
import '../domain/onboarding_models.dart';

final class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    required this.controller,
    required this.onCompleted,
    super.key,
  });

  final OnboardingController controller;
  final VoidCallback onCompleted;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

final class _OnboardingScreenState extends State<OnboardingScreen> {
  final _farmNameController = TextEditingController();
  final _pinController = TextEditingController();
  bool _isSaving = false;
  String? _error;

  @override
  void dispose() {
    _farmNameController.dispose();
    _pinController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.onboardingTitle)),
      body: Column(
        children: [
          // Full-bleed amber header, deliberately a second saturated
          // surface (plan-authorized exception for this one-time entry
          // screen only — see task-11 brief). Kept as a non-scrolling
          // element above the form's ListView, mirroring DayBand's own
          // full-bleed + padding convention exactly, so the amber block's
          // edges never get inset by the scroll view's own padding.
          const _OnboardingHeader(),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.xl),
              children: [
                const Text(
                  AppStrings.onboardingIntro,
                  style: AppTypography.title,
                ),
                const SizedBox(height: AppSpacing.xl),
                TextField(
                  controller: _farmNameController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: AppStrings.onboardingFarmNameLabel,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                TextField(
                  controller: _pinController,
                  keyboardType: TextInputType.number,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: AppStrings.onboardingPinLabel,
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
                  label: AppStrings.onboardingSaveAction,
                  icon: Icons.check,
                  onPressed: _isSaving ? null : _save,
                  busy: _isSaving,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    setState(() {
      _isSaving = true;
      _error = null;
    });
    try {
      await widget.controller.initialize(
        OnboardingDraft(
          displayName: _farmNameController.text,
          pin: _pinController.text,
          currencyUnit: CurrencyUnit.toman,
          enableBiometric: false,
        ),
      );
      if (mounted) widget.onCompleted();
    } on ArgumentError catch (error) {
      if (mounted) setState(() => _error = error.message?.toString());
    } on PinValidationException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = AppStrings.onboardingGenericError);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }
}

/// The full-bleed amber header shown once, at the app's very first screen.
///
/// A deliberate, plan-authorized second saturated surface (see the
/// exception carved out for this screen in the design plan) — the day band
/// remains the only saturated surface in the steady-state app, but
/// onboarding is a one-time entry point never shown alongside it.
class _OnboardingHeader extends StatelessWidget {
  const _OnboardingHeader();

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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                AppStrings.onboardingAppName,
                style: AppTypography.title.copyWith(color: AppColors.onAmber),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                AppStrings.onboardingAppTagline,
                style: AppTypography.label.copyWith(
                  color: AppColors.onAmber.withValues(alpha: 0.7),
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
