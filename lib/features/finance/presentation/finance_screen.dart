import 'package:flutter/material.dart';

import '../../../app/app_strings.dart';
import '../../../core/format/persian_numerals.dart';
import '../../../core/money/money.dart';
import '../../../core/money/money_format.dart';
import '../../flocks/domain/flock_models.dart';
import '../application/finance_controller.dart';
import '../domain/finance_models.dart';

final class FinanceScreen extends StatefulWidget {
  const FinanceScreen({
    required this.controller,
    required this.flockId,
    required this.date,
    required this.currencyUnit,
    super.key,
  });
  final FinanceController controller;
  final FlockId flockId;
  final DateTime date;
  final CurrencyUnit currencyUnit;
  @override
  State<FinanceScreen> createState() => _FinanceScreenState();
}

final class _FinanceScreenState extends State<FinanceScreen> {
  final _itemController = TextEditingController();
  final _amountController = TextEditingController();
  final _categoryController = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _itemController.dispose();
    _amountController.dispose();
    _categoryController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('مالی')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          TextField(controller: _itemController, decoration: const InputDecoration(labelText: 'چه چیزی خریداری شد؟')),
          const SizedBox(height: 12),
          TextField(controller: _categoryController, decoration: const InputDecoration(labelText: 'دسته‌بندی هزینه')),
          const SizedBox(height: 12),
          TextField(controller: _amountController, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: 'مبلغ (${currencyLabel(widget.currencyUnit)})')),
          if (_error != null) Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Text(_error!)),
          const SizedBox(height: 12),
          FilledButton(onPressed: _save, child: const Text(AppStrings.save)),
        ]),
      );

  Future<void> _save() async {
    final amount = tryParsePersianInt(_amountController.text);
    if (amount == null || _itemController.text.trim().isEmpty || _categoryController.text.trim().isEmpty) {
      setState(() => _error = 'نام خرید، دسته‌بندی و مبلغ را وارد کنید');
      return;
    }
    try {
      await widget.controller.saveFinancialEntry(FinancialEntryDraft(
        flockId: widget.flockId,
        item: _itemController.text,
        category: _categoryController.text,
        amount: displayToRial(amount: amount, unit: widget.currencyUnit),
        direction: FinanceDirection.expense,
        entryDate: widget.date,
        paymentMethod: PaymentMethod.cash,
      ));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('ثبت شد')));
        Navigator.of(context).pop();
      }
    } on ArgumentError catch (error) {
      if (mounted) setState(() => _error = error.message?.toString());
    }
  }
}
