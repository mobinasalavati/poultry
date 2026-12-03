import 'package:flutter/material.dart';

import '../../../app/app_strings.dart';
import '../../../app/design/jalali_date_picker.dart';
import '../../../app/design/primary_action.dart';
import '../../../app/design/tokens.dart';
import '../../../core/date/jalali_date_service.dart';
import '../../../core/money/money.dart';
import '../application/counterparty_controller.dart';
import '../application/settlement_controller.dart';
import '../domain/finance_models.dart';
import '../domain/settlement_invariants.dart';
import 'deal_settlement_fields.dart';

/// Decides the settlement status of one *unreviewed* entry: paid in full,
/// unpaid, or part paid. The decision is final (it fixes the deal's
/// direction), which the sheet says up front.
///
/// Resolves to true when the status was recorded.
Future<bool> showLegacySettlementSheet(
  BuildContext context, {
  required FinancialEntry entry,
  required SettlementController settlements,
  required CounterpartyController counterparties,
  required CurrencyUnit currencyUnit,
}) async {
  final recorded = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _LegacySettlementSheet(
      entry: entry,
      settlements: settlements,
      counterparties: counterparties,
      currencyUnit: currencyUnit,
    ),
  );
  return recorded ?? false;
}

final class _LegacySettlementSheet extends StatefulWidget {
  const _LegacySettlementSheet({
    required this.entry,
    required this.settlements,
    required this.counterparties,
    required this.currencyUnit,
  });

  final FinancialEntry entry;
  final SettlementController settlements;
  final CounterpartyController counterparties;
  final CurrencyUnit currencyUnit;

  @override
  State<_LegacySettlementSheet> createState() => _LegacySettlementSheetState();
}

final class _LegacySettlementSheetState extends State<_LegacySettlementSheet> {
  late final DealSettlementFieldsController _fields =
      DealSettlementFieldsController(currencyUnit: widget.currencyUnit);

  /// The deal's own calendar day, which is the default paid-on day: an old
  /// entry was normally paid when it was recorded.
  late final DateTime _dealDay = dealDay(widget.entry.entryDate);
  late DateTime _paidOn = _dealDay;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _fields.dispose();
    super.dispose();
  }

  Future<void> _pickPaidOn() async {
    final now = DateTime.now();
    final first = DateTime(_dealDay.year, _dealDay.month, _dealDay.day);
    final picked = await showJalaliDatePicker(
      context: context,
      firstDate: first,
      lastDate: now.isBefore(first) ? first : now,
      initialDate: first,
    );
    if (picked != null) setState(() => _paidOn = picked);
  }

  Future<void> _confirm() async {
    if (_busy) return;
    final total = widget.entry.amount;
    final invalid = _fields.validate(total: total);
    if (invalid != null) {
      setState(() => _error = invalid);
      return;
    }
    final settlement = _fields.build(total: total)!;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.settlements.settleLegacyEntry(
        widget.entry.id,
        settlement,
        paidOn: settlement.paid.value > 0 ? _paidOn : null,
        dueDate: _fields.dueDate,
      );
      if (mounted) Navigator.pop(context, true);
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error =
            switch (error) {
              ArgumentError(:final message) => message?.toString(),
              StateError(:final message) => message,
              _ => null,
            } ??
            AppStrings.dailyLogSaveError;
      });
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(AppStrings.legacySheetTitle, style: AppTypography.title),
            const SizedBox(height: AppSpacing.xs),
            Text(
              AppStrings.legacyFinalNote,
              style: AppTypography.label.copyWith(color: AppColors.inkMuted),
            ),
            const SizedBox(height: AppSpacing.md),
            DealSettlementFields(
              controller: _fields,
              counterparties: widget.counterparties,
              currencyUnit: widget.currencyUnit,
            ),
            ListenableBuilder(
              listenable: _fields,
              builder: (context, _) {
                if (_fields.mode == DealSettlementMode.credit) {
                  return const SizedBox.shrink();
                }
                return InkWell(
                  key: const Key('legacy-paid-on-row'),
                  onTap: _busy ? null : _pickPaidOn,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: AppSpacing.targetMin,
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.event_outlined, color: AppColors.pine),
                        const SizedBox(width: AppSpacing.sm),
                        Text(
                          '${AppStrings.legacyPaidOnLabel}${formatJalali(_paidOn)}',
                          style: AppTypography.body,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.sm),
                child: Text(
                  _error!,
                  style: AppTypography.label.copyWith(color: AppColors.rust),
                ),
              ),
            const SizedBox(height: AppSpacing.md),
            PrimaryAction(
              key: const Key('legacy-confirm'),
              label: AppStrings.legacyConfirmAction,
              icon: Icons.check,
              onPressed: _confirm,
              busy: _busy,
            ),
          ],
        ),
      ),
    ),
  );
}
