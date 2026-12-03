import 'package:flutter/material.dart';

import '../../../app/app_strings.dart';
import '../../../app/design/jalali_date_picker.dart';
import '../../../app/design/number_field.dart';
import '../../../app/design/section.dart';
import '../../../app/design/tokens.dart';
import '../../../core/date/day_key.dart';
import '../../../core/date/jalali_date_service.dart';
import '../../../core/format/persian_numerals.dart';
import '../../../core/money/money.dart';
import '../../../core/money/money_format.dart';
import '../application/counterparty_controller.dart';
import '../domain/finance_models.dart';
import '../domain/settlement_models.dart';
import 'counterparty_picker.dart';

/// How a deal is paid when it is recorded.
enum DealSettlementMode { cashInFull, credit, partial }

/// State behind [DealSettlementFields]: the payment terms of one deal.
///
/// [editing] is the mode for correcting a deal that is already tracked: the
/// paid amount belongs to its documents then, so only the counterparty and
/// the due date are offered, and validation checks nothing.
final class DealSettlementFieldsController extends ChangeNotifier {
  DealSettlementFieldsController({
    required this.currencyUnit,
    this.editing = false,
  });

  final CurrencyUnit currencyUnit;
  final partialController = TextEditingController();

  /// Whether a deal that already has a settlement status is being corrected;
  /// see [reset].
  bool editing;
  DealSettlementMode _mode = DealSettlementMode.cashInFull;
  Counterparty? _counterparty;

  /// The counterparty a deal being corrected already has, kept so a save
  /// made before its name has loaded does not clear it.
  String? _counterpartyId;
  SettlementMethod _method = SettlementMethod.cash;
  DateTime? _dueDate;

  DealSettlementMode get mode => _mode;
  Counterparty? get counterparty => _counterparty;
  SettlementMethod get method => _method;

  /// Whether anything can remain unpaid, so a counterparty and due date make
  /// sense. A deal being corrected may have a balance, so it counts.
  bool get hasBalance => editing || _mode != DealSettlementMode.cashInFull;

  /// The chosen due day, or null when none is set or no balance can remain.
  DateTime? get dueDate {
    final picked = _dueDate;
    if (picked == null || !hasBalance) return null;
    return calendarDay(picked);
  }

  /// The raw pick, for showing in the form even while hidden state exists.
  DateTime? get pickedDueDate => _dueDate;

  /// Back to a blank form for a new deal, or (with [editing]) to the
  /// corrections of an existing one: its [counterpartyId] and [dueDate].
  void reset({
    bool editing = false,
    String? counterpartyId,
    DateTime? dueDate,
  }) {
    this.editing = editing;
    _mode = DealSettlementMode.cashInFull;
    _method = SettlementMethod.cash;
    _counterparty = null;
    _counterpartyId = counterpartyId;
    _dueDate = dueDate;
    partialController.clear();
    notifyListeners();
  }

  void setMode(DealSettlementMode mode) {
    if (_mode == mode) return;
    _mode = mode;
    notifyListeners();
  }

  void setCounterparty(Counterparty? counterparty) {
    _counterparty = counterparty;
    _counterpartyId = counterparty?.id;
    notifyListeners();
  }

  void setMethod(SettlementMethod method) {
    _method = method;
    notifyListeners();
  }

  void setDueDate(DateTime? dueDate) {
    _dueDate = dueDate;
    notifyListeners();
  }

  /// The error to show before saving a deal of [total], or null.
  String? validate({required MoneyRial total}) {
    if (editing) return null;
    switch (_mode) {
      case DealSettlementMode.cashInFull:
        return null;
      case DealSettlementMode.credit:
        return _counterparty == null
            ? AppStrings.errorCounterpartyRequiredForBalance
            : null;
      case DealSettlementMode.partial:
        final paid = _partialPaid();
        if (paid == null || paid.value <= 0) {
          return AppStrings.errorPartialPaymentRange;
        }
        if (paid.value > total.value) {
          return AppStrings.errorInitialPaymentExceedsTotal;
        }
        if (paid.value == total.value) {
          return AppStrings.errorPartialPaymentRange;
        }
        return _counterparty == null
            ? AppStrings.errorCounterpartyRequiredForBalance
            : null;
    }
  }

  /// The settlement to save with a deal of [total]. Call [validate] first.
  DealSettlement? build({required MoneyRial total}) {
    if (editing) {
      return DealSettlement(
        counterpartyId: _counterpartyId,
        paid: const MoneyRial(0),
      );
    }
    switch (_mode) {
      case DealSettlementMode.cashInFull:
        return DealSettlement(
          counterpartyId: _counterparty?.id,
          paid: total,
          method: _method,
        );
      case DealSettlementMode.credit:
        return DealSettlement(
          counterpartyId: _counterparty?.id,
          paid: const MoneyRial(0),
        );
      case DealSettlementMode.partial:
        return DealSettlement(
          counterpartyId: _counterparty?.id,
          paid: _partialPaid() ?? const MoneyRial(0),
          method: _method,
        );
    }
  }

  MoneyRial? _partialPaid() {
    final parsed = tryParsePersianInt(partialController.text);
    if (parsed == null) return null;
    return displayToRial(amount: parsed, unit: currencyUnit);
  }

  @override
  void dispose() {
    partialController.dispose();
    super.dispose();
  }
}

/// The «payment terms» section of a deal form: cash in full, credit or part
/// paid; the other party; the paid amount and its method; the due date.
final class DealSettlementFields extends StatelessWidget {
  const DealSettlementFields({
    required this.controller,
    required this.counterparties,
    required this.currencyUnit,
    this.showDueDate = true,
    this.counterpartyLabel = AppStrings.dealCounterpartyLabel,
    this.counterpartyOptionalLabel = AppStrings.dealCounterpartyOptionalLabel,
    super.key,
  });

  final DealSettlementFieldsController controller;
  final CounterpartyController counterparties;
  final CurrencyUnit currencyUnit;
  final bool showDueDate;

  /// What the other party is called on this form (a sale says «خریدار»), with
  /// the variant used while the deal is paid in full and naming one is
  /// optional.
  final String counterpartyLabel;
  final String counterpartyOptionalLabel;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final editing = controller.editing;
      final mode = controller.mode;
      final paysSomething = !editing && mode != DealSettlementMode.credit;
      return Section(
        title: AppStrings.dealTermsTitle,
        children: [
          if (!editing) ...[
            SizedBox(width: double.infinity, child: _modeSelector()),
            const SizedBox(height: AppSpacing.xs),
            Text(
              AppStrings.dealTotalHelper,
              style: AppTypography.label.copyWith(color: AppColors.inkMuted),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          if (mode == DealSettlementMode.partial && !editing) ...[
            NumberField(
              key: const Key('deal-paid-field'),
              label: AppStrings.dealPaidAmountLabel,
              unit: currencyLabel(currencyUnit),
              controller: controller.partialController,
              groupThousands: true,
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          if (paysSomething) ...[
            const Text(AppStrings.dealMethodLabel, style: AppTypography.label),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.sm,
              children: [
                for (final (method, label) in [
                  (SettlementMethod.cash, AppStrings.settlementMethodCash),
                  (
                    SettlementMethod.transfer,
                    AppStrings.settlementMethodTransfer,
                  ),
                  (SettlementMethod.other, AppStrings.settlementMethodOther),
                ])
                  ChoiceChip(
                    label: Text(label),
                    selected: controller.method == method,
                    onSelected: (_) => controller.setMethod(method),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              AppStrings.dealChequeHint,
              style: AppTypography.label.copyWith(color: AppColors.inkMuted),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          _counterpartyRow(context),
          if (controller.hasBalance && showDueDate) ...[
            const SizedBox(height: AppSpacing.sm),
            _dueRow(context),
          ],
        ],
      );
    },
  );

  /// Chips that wrap rather than a segmented bar: three Persian labels do not
  /// fit one row on a narrow phone with large text.
  Widget _modeSelector() => Wrap(
    spacing: AppSpacing.sm,
    runSpacing: AppSpacing.xs,
    children: [
      for (final (mode, label) in [
        (DealSettlementMode.cashInFull, AppStrings.dealModeCashInFull),
        (DealSettlementMode.credit, AppStrings.dealModeCredit),
        (DealSettlementMode.partial, AppStrings.dealModePartial),
      ])
        ChoiceChip(
          label: Text(label),
          selected: controller.mode == mode,
          onSelected: (_) => controller.setMode(mode),
        ),
    ],
  );

  Widget _counterpartyRow(BuildContext context) => _PickerRow(
    rowKey: const Key('deal-counterparty-row'),
    label: controller.hasBalance
        ? counterpartyLabel
        : counterpartyOptionalLabel,
    value: controller.counterparty?.name ?? AppStrings.dealCounterpartyPickHint,
    icon: Icons.person_outline,
    onTap: () async {
      final picked = await showCounterpartyPicker(
        context,
        controller: counterparties,
        selectedId: controller.counterparty?.id,
      );
      if (picked != null) controller.setCounterparty(picked);
    },
  );

  Widget _dueRow(BuildContext context) {
    final due = controller.pickedDueDate;
    return _PickerRow(
      rowKey: const Key('deal-due-row'),
      label: AppStrings.dealDueDateLabel,
      value: due == null ? AppStrings.dealDueDateNotSet : formatJalali(due),
      icon: Icons.event_outlined,
      onClear: due == null ? null : () => controller.setDueDate(null),
      helper: AppStrings.dealDueHelper,
      onTap: () async {
        final now = DateTime.now();
        final picked = await showJalaliDatePicker(
          context: context,
          firstDate: DateTime(2020),
          lastDate: DateTime(now.year + 5, now.month, now.day),
          initialDate: due ?? now,
        );
        if (picked != null) controller.setDueDate(picked);
      },
    );
  }
}

final class _PickerRow extends StatelessWidget {
  const _PickerRow({
    required this.rowKey,
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
    this.onClear,
    this.helper,
  });

  final Key rowKey;
  final String label;
  final String value;
  final IconData icon;
  final VoidCallback onTap;
  final VoidCallback? onClear;
  final String? helper;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      InkWell(
        key: rowKey,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSpacing.targetMin),
          child: Row(
            children: [
              Icon(icon, color: AppColors.pine),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: AppTypography.label.copyWith(
                        color: AppColors.inkMuted,
                      ),
                    ),
                    Text(value, style: AppTypography.body),
                  ],
                ),
              ),
              ?(onClear == null
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close),
                      tooltip: AppStrings.dealDueDateClearTooltip,
                      onPressed: onClear,
                    )),
            ],
          ),
        ),
      ),
      if (helper != null)
        Text(
          helper!,
          style: AppTypography.label.copyWith(color: AppColors.inkMuted),
        ),
    ],
  );
}
