import 'package:flutter/material.dart';

import '../../../app/design/section.dart';
import '../../../app/design/tokens.dart';
import '../../../core/money/money.dart';

final class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    required this.farmName,
    required this.currencyUnit,
    required this.biometricEnabled,
    required this.onCurrencyChanged,
    required this.onBiometricChanged,
    super.key,
  });

  final String farmName;
  final CurrencyUnit currencyUnit;
  final bool biometricEnabled;
  final Future<bool> Function(CurrencyUnit unit) onCurrencyChanged;
  final Future<bool> Function(bool enabled) onBiometricChanged;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

final class _SettingsScreenState extends State<SettingsScreen> {
  late CurrencyUnit _currencyUnit;
  late bool _biometricEnabled;
  bool _isUpdatingCurrency = false;
  bool _isUpdatingBiometric = false;

  @override
  void initState() {
    super.initState();
    _currencyUnit = widget.currencyUnit;
    _biometricEnabled = widget.biometricEnabled;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تنظیمات')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: [
          Section(
            title: 'اطلاعات حساب مزرعه',
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.account_circle_outlined,
                    color: AppColors.inkMuted,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.farmName,
                          style: AppTypography.body.copyWith(
                            color: AppColors.ink,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          _biometricEnabled
                              ? 'ورود با اثر انگشت فعال است'
                              : 'ورود با رمز عبور فعال است',
                          style: AppTypography.label.copyWith(
                            color: AppColors.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          Section(
            title: 'نمایش و امنیت',
            children: [
              DropdownButtonFormField<CurrencyUnit>(
                initialValue: _currencyUnit,
                decoration: const InputDecoration(
                  labelText: 'واحد نمایش مبلغ',
                ),
                items: const [
                  DropdownMenuItem(
                    value: CurrencyUnit.toman,
                    child: Text('تومان'),
                  ),
                  DropdownMenuItem(
                    value: CurrencyUnit.rial,
                    child: Text('ریال'),
                  ),
                ],
                onChanged: _isUpdatingCurrency ? null : _updateCurrency,
              ),
              SwitchListTile(
                title: const Text('فعال‌سازی اثر انگشت'),
                value: _biometricEnabled,
                onChanged: _isUpdatingBiometric ? null : _updateBiometric,
              ),
            ],
          ),
          Section(
            title: 'پشتیبان‌گیری',
            children: [
              Text(
                'پشتیبان‌گیری رمزگذاری‌شده',
                style: AppTypography.body.copyWith(color: AppColors.ink),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'اطلاعات مزرعه فقط روی دستگاه شما نگهداری می‌شود',
                style: AppTypography.label.copyWith(
                  color: AppColors.inkMuted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _updateCurrency(CurrencyUnit? unit) async {
    if (unit == null || _isUpdatingCurrency) return;
    setState(() => _isUpdatingCurrency = true);
    final applied = await widget.onCurrencyChanged(unit);
    if (mounted) {
      setState(() {
        _isUpdatingCurrency = false;
        if (applied) _currencyUnit = unit;
      });
      if (!applied) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('ذخیره واحد نمایش مبلغ انجام نشد')),
        );
      }
    }
  }

  Future<void> _updateBiometric(bool enabled) async {
    setState(() => _isUpdatingBiometric = true);
    final applied = await widget.onBiometricChanged(enabled);
    if (mounted) {
      setState(() {
        _isUpdatingBiometric = false;
        if (applied) _biometricEnabled = enabled;
      });
      if (!applied && enabled) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('اثر انگشت در این دستگاه در دسترس نیست')),
        );
      }
    }
  }
}
