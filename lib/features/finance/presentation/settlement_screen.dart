import 'package:flutter/material.dart';

import '../../../app/app_strings.dart';
import '../../../app/design/entry_footer.dart';
import '../../../app/design/entry_header.dart';
import '../../../app/design/jalali_date_picker.dart';
import '../../../app/design/number_field.dart';
import '../../../app/design/section.dart';
import '../../../app/design/tokens.dart';
import '../../../core/date/jalali_date_service.dart';
import '../../../core/format/persian_numerals.dart';
import '../../../core/money/money.dart';
import '../../../core/money/money_format.dart';
import '../application/settlement_controller.dart';
import '../domain/finance_models.dart';
import '../domain/settlement_calculations.dart';
import '../domain/settlement_models.dart';

/// Records (or edits) one receipt or payment document and spreads it over the
/// counterparty's open deals.
///
/// Money is held as exact rial in [_amount] and [_shares]; the text fields are
/// only a view in the display unit. A field is parsed only when the user types
/// in it, so a 15-rial remainder never goes through a rounded toman text.
final class SettlementScreen extends StatefulWidget {
  const SettlementScreen({
    required this.controller,
    required this.counterparty,
    required this.direction,
    required this.currencyUnit,
    this.editing,
    super.key,
  });

  final SettlementController controller;
  final Counterparty counterparty;
  final SettlementDirection direction;
  final CurrencyUnit currencyUnit;
  final Settlement? editing;

  @override
  State<SettlementScreen> createState() => _SettlementScreenState();
}

final class _SettlementScreenState extends State<SettlementScreen> {
  late DateTime _date = widget.editing?.date ?? DateTime.now();
  late SettlementMethod _method =
      widget.editing?.method ?? SettlementMethod.cash;
  late MoneyRial _amount = widget.editing?.amount ?? const MoneyRial(0);
  late final _amountController = TextEditingController(
    text: _amount.value == 0 ? '' : _display(_amount),
  );
  late final _note = TextEditingController(text: widget.editing?.note);
  final _shares = <String, MoneyRial>{};
  final _shareControllers = <String, TextEditingController>{};
  List<OpenDeal>? _deals;
  bool _sharesEdited = false;
  bool _programmatic = false;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _amountController.addListener(_onAmountText);
    _load();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _note.dispose();
    for (final controller in _shareControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  String _display(MoneyRial amount) => toPersianDigits(
    groupThousandsDigits(rialToDisplay(amount, widget.currencyUnit).toString()),
  );

  Future<void> _load() async {
    try {
      final loaded = await widget.controller.openDealsFor(
        widget.counterparty.id,
        widget.direction,
        includingSettlementId: widget.editing?.id,
      );
      if (!mounted) return;
      final deals = sortOpenDeals(loaded);
      final editing = widget.editing;
      setState(() {
        _deals = deals;
        for (final deal in deals) {
          final id = deal.entry.id;
          final controller = TextEditingController();
          controller.addListener(() => _onShareText(id));
          _shareControllers[id] = controller;
        }
        if (editing != null) {
          for (final share in editing.allocations) {
            _shares[share.entryId] = share.amount;
          }
          _syncShareFields();
        } else {
          _suggest();
        }
      });
    } on Object {
      if (mounted) setState(() => _error = AppStrings.settlementLoadError);
    }
  }

  void _syncShareFields() {
    _programmatic = true;
    for (final entry in _shareControllers.entries) {
      final share = _shares[entry.key];
      entry.value.text = share == null || share.value == 0
          ? ''
          : _display(share);
    }
    _programmatic = false;
  }

  /// Spreads the amount oldest-due-first, replacing every share field.
  void _suggest() {
    final deals = _deals;
    if (deals == null) return;
    final suggestion = suggestAllocations(amount: _amount, deals: deals);
    _shares
      ..clear()
      ..addEntries(
        suggestion.allocations.map((s) => MapEntry(s.entryId, s.amount)),
      );
    _syncShareFields();
  }

  void _onAmountText() {
    if (_programmatic) return;
    final parsed = tryParsePersianInt(_amountController.text);
    setState(() {
      _amount = displayToRial(amount: parsed ?? 0, unit: widget.currencyUnit);
      _error = null;
      if (!_sharesEdited) _suggest();
    });
  }

  void _onShareText(String entryId) {
    if (_programmatic) return;
    final parsed = tryParsePersianInt(_shareControllers[entryId]!.text);
    setState(() {
      _sharesEdited = true;
      _error = null;
      _shares[entryId] = displayToRial(
        amount: parsed ?? 0,
        unit: widget.currencyUnit,
      );
    });
  }

  int get _totalRemaining => (_deals ?? const <OpenDeal>[]).fold<int>(
    0,
    (sum, deal) => sum + deal.remaining.value,
  );

  int get _sharesSum =>
      _shares.values.fold<int>(0, (sum, share) => sum + share.value);

  void _wholeRemaining() {
    setState(() {
      _amount = MoneyRial(_totalRemaining);
      _programmatic = true;
      _amountController.text = _amount.value == 0 ? '' : _display(_amount);
      _programmatic = false;
      _sharesEdited = false;
      _error = null;
      _suggest();
    });
  }

  Future<void> _pickDate() async {
    final picked = await showJalaliDatePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDate: _date.isAfter(DateTime.now()) ? DateTime.now() : _date,
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _save() async {
    final deals = _deals ?? const <OpenDeal>[];
    final draft = SettlementDraft(
      direction: widget.direction,
      counterpartyId: widget.counterparty.id,
      date: _date,
      amount: _amount,
      method: _method,
      note: _blankToNull(_note.text),
      allocations: [
        for (final deal in deals)
          if ((_shares[deal.entry.id]?.value ?? 0) > 0)
            SettlementAllocationDraft(
              entryId: deal.entry.id,
              amount: _shares[deal.entry.id]!,
            ),
      ],
    );
    await _run(() async {
      final editing = widget.editing;
      if (editing == null) {
        await widget.controller.create(draft);
      } else {
        await widget.controller.update(editing.id, draft);
      }
    });
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(AppStrings.settlementDeleteConfirmTitle),
        content: const Text(AppStrings.settlementDeleteConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text(AppStrings.settlementCancelAction),
          ),
          TextButton(
            key: const Key('settlement-delete-confirm'),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(AppStrings.settlementDeleteConfirmAction),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _run(() => widget.controller.delete(widget.editing!.id));
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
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
            AppStrings.settlementLoadError;
      });
    }
  }

  String? _blankToNull(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.editing;
    final receipt = widget.direction == SettlementDirection.receipt;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          editing != null
              ? AppStrings.settlementEditTitle
              : receipt
              ? AppStrings.settlementReceiptTitle
              : AppStrings.settlementPaymentTitle,
        ),
      ),
      bottomNavigationBar: EntryFooter(
        onSave: _busy || _deals == null ? null : _save,
        busy: _busy,
        error: _error,
        secondary: editing == null
            ? null
            : TextButton(
                key: const Key('settlement-delete'),
                onPressed: _busy ? null : _confirmDelete,
                child: const Text(AppStrings.settlementDeleteAction),
              ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            EntryHeader(
              title: widget.counterparty.name,
              subtitle:
                  AppStrings.settlementDateLabelPrefix + formatJalali(_date),
              icon: receipt ? Icons.south_west : Icons.north_east,
              actionIcon: Icons.edit_calendar_outlined,
              actionTooltip: AppStrings.settlementPickDateTooltip,
              onAction: _busy ? null : _pickDate,
            ),
            const SizedBox(height: AppSpacing.md),
            Section(
              title: AppStrings.settlementAmountLabel,
              children: [
                NumberField(
                  key: const Key('settlement-amount-field'),
                  label: AppStrings.settlementAmountLabel,
                  unit: currencyLabel(widget.currencyUnit),
                  controller: _amountController,
                  groupThousands: true,
                ),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton(
                    key: const Key('settlement-whole-remaining'),
                    onPressed: _busy || _deals == null ? null : _wholeRemaining,
                    child: const Text(
                      AppStrings.settlementWholeRemainingAction,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                const Text(
                  AppStrings.settlementMethodLabel,
                  style: AppTypography.label,
                ),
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
                      (
                        SettlementMethod.check,
                        AppStrings.settlementMethodCheck,
                      ),
                      (
                        SettlementMethod.other,
                        AppStrings.settlementMethodOther,
                      ),
                    ])
                      ChoiceChip(
                        label: Text(label),
                        selected: _method == method,
                        onSelected: (_) => setState(() => _method = method),
                      ),
                  ],
                ),
                if (_method == SettlementMethod.check)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xs),
                    child: Text(
                      AppStrings.settlementMethodHintCheck,
                      style: AppTypography.label.copyWith(
                        color: AppColors.inkMuted,
                      ),
                    ),
                  ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: _note,
                  decoration: const InputDecoration(
                    labelText: AppStrings.settlementNoteLabel,
                  ),
                ),
              ],
            ),
            _dealsSection(),
          ],
        ),
      ),
    );
  }

  Widget _dealsSection() {
    final deals = _deals;
    if (deals == null) {
      return const Padding(
        padding: EdgeInsets.all(AppSpacing.lg),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    final unit = widget.currencyUnit;
    final difference = (_amount.value - _sharesSum).abs();
    return Section(
      title: AppStrings.settlementDealsTitle,
      children: [
        if (deals.isEmpty)
          Text(
            AppStrings.settlementNoOpenDeals,
            style: AppTypography.body.copyWith(color: AppColors.inkMuted),
          ),
        for (final deal in deals)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${deal.entry.category} · ${deal.farmName} · '
                  '${deal.flockName}',
                  style: AppTypography.body,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '${AppStrings.dealRemainingLabel}'
                  '${formatMoney(deal.remaining, unit)}',
                  style: AppTypography.label.copyWith(
                    color: AppColors.inkMuted,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                NumberField(
                  key: Key('settlement-share-${deal.entry.id}'),
                  label: AppStrings.settlementShareLabel,
                  unit: currencyLabel(unit),
                  controller: _shareControllers[deal.entry.id]!,
                  groupThousands: true,
                ),
              ],
            ),
          ),
        if (deals.isNotEmpty) ...[
          Text(
            '${AppStrings.settlementSharesSummaryPrefix}'
            '${formatMoney(MoneyRial(_sharesSum), unit)}'
            '${AppStrings.settlementSharesSummarySeparator}'
            '${formatMoney(_amount, unit)}',
            style: AppTypography.body,
          ),
          if (_amount.value != _sharesSum)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: Text(
                '${AppStrings.settlementSharesDifferencePrefix}'
                '${formatMoney(MoneyRial(difference), unit)}',
                style: AppTypography.label.copyWith(color: AppColors.rust),
              ),
            ),
          if (_amount.value > _totalRemaining)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: Text(
                '${AppStrings.settlementMaxAllowedPrefix}'
                '${formatMoney(MoneyRial(_totalRemaining), unit)}',
                style: AppTypography.label.copyWith(color: AppColors.rust),
              ),
            ),
        ],
      ],
    );
  }
}
