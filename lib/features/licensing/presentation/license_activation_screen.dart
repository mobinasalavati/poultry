import 'package:flutter/material.dart';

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

  @override
  void dispose() {
    _licenseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('فعال‌سازی مجوز')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('کد مجوز خریداری‌شده را وارد کنید.'),
          const SizedBox(height: 12),
          TextField(
            controller: _licenseController,
            maxLines: 5,
            decoration: const InputDecoration(labelText: 'کد مجوز'),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _activate,
            child: const Text('فعال‌سازی'),
          ),
          if (_message != null)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Text(
                _message!,
                style: TextStyle(
                  color: _success
                      ? Theme.of(context).colorScheme.primary
                      : Theme.of(context).colorScheme.error,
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
      final result = await widget.repository.activate(signed);
      if (!mounted) return;
      setState(() {
        _success = result.isValid;
        _message = result.isValid
            ? 'فعال‌سازی موفق شد'
            : 'کد مجوز معتبر نیست: ${result.status.name}';
      });
    } on FormatException {
      if (mounted) {
        setState(() {
          _success = false;
          _message = 'قالب کد مجوز معتبر نیست';
        });
      }
    }
  }
}
