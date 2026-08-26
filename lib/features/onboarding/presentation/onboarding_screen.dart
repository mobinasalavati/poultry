import 'package:flutter/material.dart';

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
      appBar: AppBar(title: const Text('راه‌اندازی مزرعه')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'اطلاعات اولیه مزرعه را وارد کنید.',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _farmNameController,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(labelText: 'نام مزرعه'),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _pinController,
            keyboardType: TextInputType.number,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'رمز عبور حداقل چهار رقم'),
          ),
          const SizedBox(height: 16),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          FilledButton(
            onPressed: _isSaving ? null : _save,
            child: _isSaving
                ? const SizedBox(
                    height: 24,
                    width: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('ذخیره و شروع'),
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
      if (mounted) setState(() => _error = 'راه‌اندازی انجام نشد');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }
}
