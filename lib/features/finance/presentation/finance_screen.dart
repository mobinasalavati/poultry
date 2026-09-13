import 'package:flutter/material.dart';

import '../../../app/app_strings.dart';
import '../../../app/design/ledger_row.dart';
import '../../../app/design/number_field.dart';
import '../../../app/design/primary_action.dart';
import '../../../app/design/section.dart';
import '../../../app/design/tokens.dart';
import '../../../core/format/persian_numerals.dart';
import '../../../core/money/money.dart';
import '../../../core/money/money_format.dart';
import '../../flocks/domain/flock_models.dart';
import '../application/finance_controller.dart';
import '../domain/finance_models.dart';
import 'finance_import_screen.dart';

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
  FinanceDirection _direction = FinanceDirection.expense;
  PaymentMethod _paymentMethod = PaymentMethod.cash;
  String? _error;
  bool _busy = false;
  late Stream<List<FinancialEntry>> _entriesStream;

  @override
  void initState() {
    super.initState();
    _entriesStream = widget.controller.watchEntries(widget.flockId);
  }

  @override
  void dispose() {
    _itemController.dispose();
    _amountController.dispose();
    _categoryController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text(AppStrings.financeTitle),
          actions: [
            IconButton(
              icon: const Icon(Icons.upload_file),
              tooltip: AppStrings.financeImportAction,
              onPressed: _openImport,
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          children: [
            _directionSelector(),
            const SizedBox(height: AppSpacing.lg),
            TextField(
              controller: _itemController,
              decoration: InputDecoration(
                labelText: _direction == FinanceDirection.income
                    ? AppStrings.financeItemLabelIncome
                    : AppStrings.financeItemLabelExpense,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _categoryController,
              decoration: InputDecoration(
                labelText: _direction == FinanceDirection.income
                    ? AppStrings.financeCategoryLabelIncome
                    : AppStrings.financeCategoryLabelExpense,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            NumberField(
              label: AppStrings.financeAmountLabel,
              unit: currencyLabel(widget.currencyUnit),
              controller: _amountController,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              AppStrings.financePaymentMethodLabel,
              style: AppTypography.label.copyWith(color: AppColors.inkMuted),
            ),
            const SizedBox(height: AppSpacing.sm),
            _paymentMethodSelector(),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.md),
                child: Text(
                  _error!,
                  style: AppTypography.body.copyWith(color: AppColors.rust),
                ),
              ),
            const SizedBox(height: AppSpacing.lg),
            PrimaryAction(
              label: AppStrings.save,
              icon: Icons.add,
              onPressed: _save,
              busy: _busy,
            ),
            const SizedBox(height: AppSpacing.xl),
            _entriesSection(),
          ],
        ),
      );

  Widget _directionSelector() {
    return SegmentedButton<FinanceDirection>(
      showSelectedIcon: false,
      multiSelectionEnabled: false,
      style: SegmentedButton.styleFrom(
        minimumSize: const Size.fromHeight(AppSpacing.targetSecondary),
        textStyle: AppTypography.label,
      ),
      segments: const [
        ButtonSegment(
          value: FinanceDirection.expense,
          label: Text(AppStrings.financeExpenseLabel),
        ),
        ButtonSegment(
          value: FinanceDirection.income,
          label: Text(AppStrings.financeIncomeLabel),
        ),
      ],
      selected: {_direction},
      onSelectionChanged: (selection) =>
          setState(() => _direction = selection.first),
    );
  }

  Widget _paymentMethodSelector() {
    return SegmentedButton<PaymentMethod>(
      showSelectedIcon: false,
      multiSelectionEnabled: false,
      style: SegmentedButton.styleFrom(
        minimumSize: const Size.fromHeight(AppSpacing.targetSecondary),
        textStyle: AppTypography.label,
      ),
      segments: const [
        ButtonSegment(
          value: PaymentMethod.cash,
          label: Text(AppStrings.financePaymentMethodCash),
        ),
        ButtonSegment(
          value: PaymentMethod.check,
          label: Text(AppStrings.financePaymentMethodCheck),
        ),
        ButtonSegment(
          value: PaymentMethod.credit,
          label: Text(AppStrings.financePaymentMethodCredit),
        ),
      ],
      selected: {_paymentMethod},
      onSelectionChanged: (selection) =>
          setState(() => _paymentMethod = selection.first),
    );
  }

  Widget _entriesSection() {
    return Section(
      title: AppStrings.financeRecentEntriesTitle,
      children: [
        StreamBuilder<List<FinancialEntry>>(
          stream: _entriesStream,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Text(
                AppStrings.financeFetchError,
                style: AppTypography.body.copyWith(color: AppColors.rust),
              );
            }
            final entries = snapshot.data ?? const <FinancialEntry>[];
            if (entries.isEmpty) {
              return Text(
                AppStrings.financeNoEntriesMessage,
                style: AppTypography.body.copyWith(color: AppColors.inkMuted),
              );
            }
            return Column(
              children: [for (final entry in entries) _entryRow(entry)],
            );
          },
        ),
      ],
    );
  }

  Widget _entryRow(FinancialEntry entry) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        children: [
          Expanded(
            child: LedgerRow(
              date: entry.entryDate,
              cells: [
                entry.category,
                formatMoney(_signedAmount(entry), widget.currencyUnit),
              ],
              cellColors: [
                null,
                entry.direction == FinanceDirection.income
                    ? AppColors.pine
                    : AppColors.rust,
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: AppStrings.financeDeleteConfirmAction,
            onPressed: () => _confirmDelete(entry),
            constraints: const BoxConstraints(
              minWidth: AppSpacing.targetMin,
              minHeight: AppSpacing.targetMin,
            ),
          ),
        ],
      ),
    );
  }

  /// Negates the amount for an expense so [formatMoney]'s own established
  /// ASCII `-` sign convention (plan-008 ruling) shows direction — a
  /// deliberate choice not to introduce a different sign glyph just for
  /// this screen. Colour ([AppColors.pine]/[AppColors.rust]) is the primary
  /// visual cue for direction; this signed amount is the secondary one.
  MoneyRial _signedAmount(FinancialEntry entry) => entry.direction == FinanceDirection.income
      ? entry.amount
      : MoneyRial(-entry.amount.value);

  Future<void> _confirmDelete(FinancialEntry entry) async {
    final description = entry.item ?? entry.category;
    // Unsigned on purpose: this sentence is about which record disappears,
    // not its direction — the sign/colour signal belongs in the ledger row
    // ([_signedAmount], used there), not in a deletion confirmation.
    final amountText = formatMoney(entry.amount, widget.currencyUnit);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(AppStrings.financeDeleteConfirmTitle),
        content: Text(
          '${AppStrings.financeDeleteConfirmMessagePrefix}$description'
          '${AppStrings.financeDeleteConfirmMessageMiddle}$amountText'
          '${AppStrings.financeDeleteConfirmMessageSuffix}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text(AppStrings.financeDeleteCancelAction),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(AppStrings.financeDeleteConfirmAction),
          ),
        ],
      ),
    );
    if (confirmed ?? false) {
      try {
        await widget.controller.deleteEntry(entry.id);
      } catch (_) {
        // No busy guard needed here (delete is idempotent by id — a
        // double-confirm just deletes an already-gone row harmlessly), but
        // a failure should still be visible rather than a silent no-op.
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text(AppStrings.financeDeleteFailedSnackbar)),
          );
        }
      }
    }
  }

  Future<void> _openImport() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => FinanceImportScreen(
          controller: widget.controller,
          flockId: widget.flockId,
          currencyUnit: widget.currencyUnit,
        ),
      ),
    );
  }

  Future<void> _save() async {
    final amount = tryParsePersianInt(_amountController.text);
    if (amount == null ||
        _itemController.text.trim().isEmpty ||
        _categoryController.text.trim().isEmpty) {
      setState(() => _error = AppStrings.financeValidationError);
      return;
    }
    setState(() => _busy = true);
    try {
      await widget.controller.saveFinancialEntry(FinancialEntryDraft(
        flockId: widget.flockId,
        item: _itemController.text,
        category: _categoryController.text,
        amount: displayToRial(amount: amount, unit: widget.currencyUnit),
        direction: _direction,
        entryDate: widget.date,
        paymentMethod: _paymentMethod,
      ));
      if (mounted) {
        _itemController.clear();
        _categoryController.clear();
        _amountController.clear();
        setState(() => _error = null);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text(AppStrings.financeSavedSnackbar)),
        );
      }
    } on ArgumentError catch (error) {
      if (mounted) setState(() => _error = error.message?.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}
