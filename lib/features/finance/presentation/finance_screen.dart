import 'package:flutter/material.dart';

import '../../../app/app_strings.dart';
import '../../../app/design/jalali_date_picker.dart';
import '../../../app/design/ledger_row.dart';
import '../../../app/design/number_field.dart';
import '../../../app/design/entry_header.dart';
import '../../../app/design/entry_footer.dart';
import '../../../app/design/section.dart';
import '../../../app/design/tokens.dart';
import '../../../core/date/jalali_date_service.dart';
import '../../../core/format/persian_numerals.dart';
import '../../../core/money/money.dart';
import '../../../core/money/money_format.dart';
import '../../flocks/domain/flock_models.dart';
import '../application/counterparty_controller.dart';
import '../application/finance_controller.dart';
import '../application/settlement_controller.dart';
import '../domain/finance_category_suggestions.dart';
import '../domain/finance_models.dart';
import '../domain/settlement_invariants.dart';
import 'deal_settlement_fields.dart';
import 'finance_import_screen.dart';
import 'legacy_settlement_sheet.dart';

final class FinanceScreen extends StatefulWidget {
  const FinanceScreen({
    required this.controller,
    required this.counterparties,
    required this.settlements,
    required this.flockId,
    required this.date,
    this.contextLabel,
    required this.currencyUnit,
    this.initialDirection = FinanceDirection.expense,
    super.key,
  });
  final FinanceController controller;
  final CounterpartyController counterparties;
  final SettlementController settlements;
  final FlockId flockId;

  /// «farm · flock», shown in the header and on the import screen.
  final String? contextLabel;
  final DateTime date;
  final CurrencyUnit currencyUnit;
  final FinanceDirection initialDirection;
  @override
  State<FinanceScreen> createState() => _FinanceScreenState();
}

final class _FinanceScreenState extends State<FinanceScreen> {
  final _itemController = TextEditingController();
  final _amountController = TextEditingController();
  final _categoryController = TextEditingController();
  final _itemFocusNode = FocusNode();
  final _categoryFocusNode = FocusNode();
  late final _fields = DealSettlementFieldsController(
    currencyUnit: widget.currencyUnit,
  );
  FinanceDirection _direction = FinanceDirection.expense;
  late DateTime _entryDate;
  FinancialEntry? _editingEntry;
  String? _error;
  bool _busy = false;
  late Stream<List<FinancialEntry>> _entriesStream;

  @override
  void initState() {
    super.initState();
    _entryDate = widget.date;
    _direction = widget.initialDirection;
    _entriesStream = widget.controller.watchEntries(widget.flockId);
  }

  @override
  void dispose() {
    _itemController.dispose();
    _amountController.dispose();
    _categoryController.dispose();
    _itemFocusNode.dispose();
    _categoryFocusNode.dispose();
    _fields.dispose();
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
    bottomNavigationBar: EntryFooter(
      onSave: _save,
      busy: _busy,
      error: _error,
      label: _editingEntry == null
          ? AppStrings.save
          : AppStrings.financeUpdateAction,
      icon: _editingEntry == null ? Icons.add : Icons.check,
      secondary: _editingEntry == null
          ? null
          : TextButton(
              onPressed: _cancelEdit,
              child: const Text(AppStrings.financeCancelEditAction),
            ),
    ),
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.screenPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          EntryHeader(
            title: _editingEntry != null
                ? AppStrings.financeEditTitle
                : _direction == FinanceDirection.income
                ? AppStrings.recordIncome
                : AppStrings.recordExpense,
            subtitle:
                AppStrings.financeEntryDateLabelPrefix +
                formatJalali(_entryDate),
            icon: _direction == FinanceDirection.income
                ? Icons.south_west
                : Icons.north_east,
            contextLabel: widget.contextLabel,
            actionIcon: Icons.edit_calendar_outlined,
            actionTooltip: AppStrings.financePickDateTooltip,
            onAction: _busy ? null : _pickEntryDate,
          ),
          const SizedBox(height: AppSpacing.md),
          _directionSelector(),
          if (_directionLocked)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: Text(
                AppStrings.financeDirectionLockedHint,
                style: AppTypography.label.copyWith(color: AppColors.inkMuted),
              ),
            ),
          const SizedBox(height: AppSpacing.md),
          Section(
            title: AppStrings.financeNewEntry,
            children: [
              _categoryField(),
              const SizedBox(height: AppSpacing.md),
              _itemField(),
              const SizedBox(height: AppSpacing.md),
              NumberField(
                label: AppStrings.financeAmountLabel,
                unit: currencyLabel(widget.currencyUnit),
                controller: _amountController,
                groupThousands: true,
              ),
            ],
          ),
          // An unreviewed entry being corrected has no payment terms to show:
          // its status is decided from the list, not from this form.
          if (!_editingUnreviewed)
            DealSettlementFields(
              controller: _fields,
              counterparties: widget.counterparties,
              currencyUnit: widget.currencyUnit,
            ),
          _entriesSection(),
        ],
      ),
    ),
  );

  /// A deal whose status has been decided keeps its direction: the
  /// documents that settle it are receipts or payments accordingly.
  bool get _directionLocked => _editingEntry?.isTracked ?? false;

  bool get _editingUnreviewed {
    final entry = _editingEntry;
    return entry != null && !entry.isTracked;
  }

  Widget _directionSelector() {
    return SegmentedButton<FinanceDirection>(
      showSelectedIcon: false,
      multiSelectionEnabled: false,
      style: SegmentedButton.styleFrom(
        minimumSize: const Size.fromHeight(AppSpacing.targetSecondary),
        selectedBackgroundColor: AppColors.pine,
        selectedForegroundColor: AppColors.paperRaised,
        backgroundColor: AppColors.mint,
        foregroundColor: AppColors.inkMuted,
        side: BorderSide.none,
        textStyle: AppTypography.label.copyWith(
          fontFamily: Theme.of(context).textTheme.labelLarge?.fontFamily,
        ),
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
      onSelectionChanged: _directionLocked
          ? null
          : (selection) => setState(() => _direction = selection.first),
    );
  }

  /// No fixed backdating window: pre-placement costs (chicks, feed stock,
  /// bedding bought before the flock's own arrival date) need to reach back
  /// further than any short cap would allow. Matches the lower bound
  /// `flock_create_screen.dart`'s own arrival-date picker already uses —
  /// only future dates are blocked.
  Future<void> _pickEntryDate() async {
    final now = DateTime.now();
    final picked = await showJalaliDatePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: now,
      initialDate: _entryDate,
    );
    if (picked != null) {
      setState(() => _entryDate = picked);
    }
  }

  /// Expense categories suggest [expenseCategoryGroups]'s group names;
  /// income suggests [incomeCategorySuggestions]. Either way, typing
  /// anything not in the list is still accepted — this only narrows a
  /// dropdown, never validates against it.
  Widget _categoryField() {
    return Autocomplete<String>(
      textEditingController: _categoryController,
      focusNode: _categoryFocusNode,
      optionsBuilder: (value) {
        final options = _direction == FinanceDirection.income
            ? incomeCategorySuggestions
            : expenseCategoryGroups.keys.toList(growable: false);
        if (value.text.isEmpty) return options;
        return options.where((option) => option.contains(value.text));
      },
      fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) =>
          TextField(
            controller: controller,
            focusNode: focusNode,
            onSubmitted: (_) => onFieldSubmitted(),
            decoration: InputDecoration(
              labelText: _direction == FinanceDirection.income
                  ? AppStrings.financeCategoryLabelIncome
                  : AppStrings.financeCategoryLabelExpense,
            ),
          ),
    );
  }

  /// Item suggestions read the category field's *current* text at the
  /// moment the item field is queried — no listener needed, since
  /// [optionsBuilder] is a closure invoked fresh on every keystroke here.
  /// Income has no item groups, so it always falls back to free text.
  Widget _itemField() {
    return Autocomplete<String>(
      textEditingController: _itemController,
      focusNode: _itemFocusNode,
      optionsBuilder: (value) {
        if (_direction == FinanceDirection.income) return const [];
        final options = expenseItemSuggestionsFor(
          _categoryController.text.trim(),
        );
        if (value.text.isEmpty) return options;
        return options.where((option) => option.contains(value.text));
      },
      fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) =>
          TextField(
            controller: controller,
            focusNode: focusNode,
            onSubmitted: (_) => onFieldSubmitted(),
            decoration: InputDecoration(
              labelText: _direction == FinanceDirection.income
                  ? AppStrings.financeItemLabelIncome
                  : AppStrings.financeItemLabelExpense,
            ),
          ),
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

  Widget _entryRow(FinancialEntry entry) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _ledgerRow(entry),
      _statusLine(entry),
      if (entry.isSaleOwned)
        Text(
          AppStrings.financeSaleOwnedNote,
          style: AppTypography.label.copyWith(color: AppColors.inkMuted),
        ),
    ],
  );

  /// Where the deal stands, under its row: not yet reviewed (with the action
  /// that decides it), settled, or what is still owed.
  Widget _statusLine(FinancialEntry entry) {
    final muted = AppTypography.label.copyWith(color: AppColors.inkMuted);
    if (!entry.isTracked) {
      return Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.sm,
        children: [
          Text(AppStrings.financeUnreviewedLabel, style: muted),
          TextButton(
            onPressed: () => _decideStatus(entry),
            style: TextButton.styleFrom(
              minimumSize: const Size(0, AppSpacing.targetMin),
            ),
            child: const Text(AppStrings.financeDecideStatusAction),
          ),
        ],
      );
    }
    final remaining = entry.remaining!;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Text(
        remaining.value == 0
            ? AppStrings.financeSettledLabel
            : '${AppStrings.dealRemainingLabel}'
                  '${formatMoney(remaining, widget.currencyUnit)}',
        style: muted,
      ),
    );
  }

  Future<void> _decideStatus(FinancialEntry entry) => showLegacySettlementSheet(
    context,
    entry: entry,
    settlements: widget.settlements,
    counterparties: widget.counterparties,
    currencyUnit: widget.currencyUnit,
  );

  /// A sale-owned entry is changed only from the sales screen, so its row
  /// carries no edit or delete action.
  Widget _ledgerRow(FinancialEntry entry) => LedgerRow(
    date: entry.entryDate,
    stacked: true,
    cells: [entry.category, formatMoney(entry.amount, widget.currencyUnit)],
    cellSemanticLabels: [
      null,
      '${entry.direction == FinanceDirection.income ? AppStrings.financeIncomeLabel : AppStrings.financeExpenseLabel}: ${formatMoney(entry.amount, widget.currencyUnit)}',
    ],
    cellColors: [
      null,
      entry.direction == FinanceDirection.income
          ? AppColors.pine
          : AppColors.rust,
    ],
    trailing: entry.isSaleOwned
        ? null
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.edit_outlined),
                tooltip: AppStrings.financeEditTooltip,
                onPressed: () => _startEdit(entry),
                constraints: const BoxConstraints(
                  minWidth: AppSpacing.targetMin,
                  minHeight: AppSpacing.targetMin,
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

  /// Prefills the form from [entry] and switches the primary action to
  /// update mode. [_save] branches on [_editingEntryId] to call `update`
  /// instead of `save`.
  void _startEdit(FinancialEntry entry) {
    // A picked date is local midnight and a stored one an instant, so the
    // form starts from the deal's own calendar day: an unchanged save then
    // keeps the day it had.
    DateTime? localDay(DateTime? stored) {
      if (stored == null) return null;
      final day = dealDay(stored);
      return DateTime(day.year, day.month, day.day);
    }

    setState(() {
      _editingEntry = entry;
      _direction = entry.direction;
      _categoryController.text = entry.category;
      _itemController.text = entry.item ?? '';
      final displayValue = rialToDisplay(entry.amount, widget.currencyUnit);
      _amountController.text = toPersianDigits(
        groupThousandsDigits('$displayValue'),
      );
      _entryDate = localDay(entry.entryDate)!;
      if (entry.isTracked) {
        _fields.reset(
          editing: true,
          counterpartyId: entry.counterpartyId,
          dueDate: localDay(entry.dueDate),
        );
      }
      _error = null;
    });
    if (entry.isTracked && entry.counterpartyId != null) {
      _loadCounterpartyName(entry);
    }
  }

  /// The row shows the other party's name, which the entry only knows by id.
  /// Archived people are included: the deal keeps pointing at them.
  Future<void> _loadCounterpartyName(FinancialEntry entry) async {
    try {
      final all = await widget.counterparties
          .watchAll(includeArchived: true)
          .first;
      if (!mounted || _editingEntry?.id != entry.id) return;
      for (final person in all) {
        if (person.id == entry.counterpartyId) {
          _fields.setCounterparty(person);
          return;
        }
      }
    } on Object {
      // The name is cosmetic; the id is already kept, so a save is still safe.
    }
  }

  void _cancelEdit() {
    _fields.reset();
    setState(() {
      _editingEntry = null;
      _itemController.clear();
      _categoryController.clear();
      _amountController.clear();
      _direction = FinanceDirection.expense;
      _entryDate = widget.date;
      _error = null;
    });
  }

  Future<void> _confirmDelete(FinancialEntry entry) async {
    final description = entry.item ?? entry.category;
    // Confirm deletion using the same unsigned amount as the transaction row.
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
      } catch (error) {
        // No busy guard needed here (delete is idempotent by id — a
        // double-confirm just deletes an already-gone row harmlessly), but
        // a failure should still be visible rather than a silent no-op. A
        // StateError carries its own reason (e.g. the entry belongs to a
        // sale), which is more useful than the generic text.
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                error is StateError
                    ? error.message
                    : AppStrings.financeDeleteFailedSnackbar,
              ),
            ),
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
          contextLabel: widget.contextLabel,
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (_busy) return;
    final amount = tryParsePersianInt(_amountController.text);
    if (amount == null ||
        _itemController.text.trim().isEmpty ||
        _categoryController.text.trim().isEmpty) {
      setState(() => _error = AppStrings.financeValidationError);
      return;
    }
    final editing = _editingEntry;
    final editingId = editing?.id;
    final total = displayToRial(amount: amount, unit: widget.currencyUnit);
    final DealSettlement? settlement;
    final DateTime? dueDate;
    final PaymentMethod? paymentMethod;
    if (editing != null && !editing.isTracked) {
      // Correcting an unreviewed entry changes only what it always could:
      // its payment method and due date pass through untouched.
      settlement = null;
      dueDate = editing.dueDate;
      paymentMethod = editing.paymentMethod;
    } else {
      final invalid = _fields.validate(total: total);
      if (invalid != null) {
        setState(() => _error = invalid);
        return;
      }
      settlement = _fields.build(total: total);
      dueDate = _fields.dueDate;
      paymentMethod = null;
    }
    setState(() => _busy = true);
    final draft = FinancialEntryDraft(
      flockId: widget.flockId,
      item: _itemController.text,
      category: _categoryController.text,
      amount: total,
      direction: _direction,
      entryDate: _entryDate,
      paymentMethod: paymentMethod,
      dueDate: dueDate,
      settlement: settlement,
    );
    try {
      if (editingId == null) {
        await widget.controller.saveFinancialEntry(draft);
      } else {
        await widget.controller.updateFinancialEntry(editingId, draft);
      }
      if (mounted) {
        _itemController.clear();
        _categoryController.clear();
        _amountController.clear();
        _fields.reset();
        setState(() {
          _error = null;
          if (editingId != null) {
            _editingEntry = null;
            _entryDate = widget.date;
          }
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              editingId == null
                  ? AppStrings.financeSavedSnackbar
                  : AppStrings.financeUpdatedSnackbar,
            ),
          ),
        );
      }
    } on ArgumentError catch (error) {
      if (mounted) setState(() => _error = error.message?.toString());
    } on StateError catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = AppStrings.dailyLogSaveError);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}
