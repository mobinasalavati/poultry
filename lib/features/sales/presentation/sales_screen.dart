import 'package:flutter/material.dart';

import '../../../app/app_strings.dart';
import '../../../app/design/entry_footer.dart';
import '../../../app/design/entry_header.dart';
import '../../../app/design/jalali_date_picker.dart';
import '../../../app/design/ledger_row.dart';
import '../../../app/design/number_field.dart';
import '../../../app/design/section.dart';
import '../../../app/design/tokens.dart';
import '../../../core/date/jalali_date_service.dart';
import '../../../core/format/persian_numerals.dart';
import '../../../core/money/money.dart';
import '../../../core/money/money_format.dart';
import '../../finance/application/counterparty_controller.dart';
import '../../finance/application/settlement_controller.dart';
import '../../finance/domain/finance_models.dart';
import '../../finance/domain/settlement_invariants.dart';
import '../../finance/domain/settlement_models.dart';
import '../../finance/presentation/deal_settlement_fields.dart';
import '../../finance/presentation/legacy_settlement_sheet.dart';
import '../../flocks/domain/flock_models.dart';
import '../application/sales_controller.dart';
import '../domain/sale_models.dart';

/// Records, edits and deletes the staged sales of one flock. Mirrors
/// `FinanceScreen`: a context header, a form, and the list of what was saved.
final class SalesScreen extends StatefulWidget {
  const SalesScreen({
    required this.controller,
    required this.counterparties,
    required this.settlements,
    required this.flockId,
    required this.contextLabel,
    required this.currencyUnit,
    required this.initialBirds,
    this.date,
    super.key,
  });

  final SalesController controller;
  final CounterpartyController counterparties;
  final SettlementController settlements;
  final FlockId flockId;

  /// «farm · flock», shown in the header.
  final String contextLabel;
  final CurrencyUnit currencyUnit;

  /// The flock's intake count, shown beside the remaining live birds.
  final int initialBirds;

  /// The date the form starts on; defaults to today.
  final DateTime? date;

  @override
  State<SalesScreen> createState() => _SalesScreenState();
}

final class _SalesScreenState extends State<SalesScreen> {
  final _birdsController = TextEditingController();
  final _weightController = TextEditingController();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  late DateTime _date;
  late final Stream<List<Sale>> _salesStream;
  late final Stream<List<Counterparty>> _peopleStream;
  late final _fields = DealSettlementFieldsController(
    currencyUnit: widget.currencyUnit,
  );
  Sale? _editing;
  FinancialEntry? _adoptedEntry;
  int? _liveBirds;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _date = widget.date ?? DateTime.now();
    _salesStream = widget.controller.watchSales(widget.flockId);
    // Archived buyers are included: a past sale still names who bought.
    _peopleStream = widget.counterparties.watchAll(includeArchived: true);
    _refreshLiveBirds();
  }

  @override
  void dispose() {
    _birdsController.dispose();
    _weightController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    _fields.dispose();
    super.dispose();
  }

  Future<void> _refreshLiveBirds() async {
    try {
      final live = await widget.controller.liveBirds(widget.flockId);
      if (mounted) setState(() => _liveBirds = live);
    } catch (_) {
      // The remaining-birds line is informational; a failed read just hides it.
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(AppStrings.saleTitle)),
    bottomNavigationBar: EntryFooter(
      onSave: _save,
      busy: _busy,
      error: _error,
      label: _editing == null ? AppStrings.save : AppStrings.saleUpdateAction,
      icon: _editing == null ? Icons.add : Icons.check,
      secondary: _editing == null
          ? null
          : TextButton(
              onPressed: _cancelEdit,
              child: const Text(AppStrings.saleCancelEditAction),
            ),
    ),
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.screenPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          EntryHeader(
            title: _editing == null
                ? AppStrings.saleNewTitle
                : AppStrings.saleEditTitle,
            subtitle: AppStrings.saleDateLabelPrefix + formatJalali(_date),
            icon: Icons.sell_outlined,
            contextLabel: widget.contextLabel,
            actionIcon: Icons.edit_calendar_outlined,
            actionTooltip: AppStrings.salePickDateTooltip,
            onAction: _busy ? null : _pickDate,
          ),
          const SizedBox(height: AppSpacing.md),
          if (_liveBirds != null)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: Text(
                '${AppStrings.saleRemainingBirdsLabelPrefix}'
                '${toPersianDigits(groupThousands('$_liveBirds'))}'
                '${AppStrings.saleOfInfix}'
                '${toPersianDigits(groupThousands('${widget.initialBirds}'))}',
                style: AppTypography.body.copyWith(color: AppColors.ink),
              ),
            ),
          Section(
            title: AppStrings.saleFormSectionTitle,
            children: [
              NumberField(
                label: AppStrings.saleBirdsLabel,
                unit: AppStrings.saleBirdsUnit,
                controller: _birdsController,
              ),
              const SizedBox(height: AppSpacing.md),
              NumberField(
                label: AppStrings.saleWeightLabel,
                unit: AppStrings.saleWeightUnit,
                controller: _weightController,
                allowDecimal: true,
              ),
              _helper(AppStrings.saleWeightHelper),
              const SizedBox(height: AppSpacing.md),
              _amountField(),
              _helper(AppStrings.saleAmountHelper),
              _adoptControls(),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: _noteController,
                decoration: const InputDecoration(
                  labelText: AppStrings.saleNoteLabel,
                ),
              ),
            ],
          ),
          _settlementSection(),
          _salesSection(),
        ],
      ),
    ),
  );

  /// New sale: the payment terms. Adopting an income entry keeps that entry's
  /// own status. Editing: the buyer and due date of a decided sale; an
  /// unreviewed one offers the status action instead (nothing else applies
  /// to it).
  Widget _settlementSection() {
    final editing = _editing;
    if (editing == null && _adoptedEntry != null) {
      return Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.md),
        child: Text(
          AppStrings.saleAdoptedSettlementNote,
          style: AppTypography.label.copyWith(color: AppColors.inkMuted),
        ),
      );
    }
    if (editing != null && !_isTracked(editing)) {
      return Section(
        title: AppStrings.dealTermsTitle,
        children: [
          Text(
            AppStrings.saleEditDecideStatusNote,
            style: AppTypography.label.copyWith(color: AppColors.inkMuted),
          ),
          TextButton(
            key: const Key('sale-form-decide-status'),
            onPressed: () => _decideStatus(editing),
            child: const Text(AppStrings.financeDecideStatusAction),
          ),
        ],
      );
    }
    return DealSettlementFields(
      controller: _fields,
      counterparties: widget.counterparties,
      currencyUnit: widget.currencyUnit,
      counterpartyLabel: AppStrings.saleBuyerLabel,
      counterpartyOptionalLabel: AppStrings.saleBuyerOptionalLabel,
    );
  }

  bool _isTracked(Sale sale) =>
      sale.settlementState == EntrySettlementState.tracked;

  /// The sale's income entry as the status sheet needs it: only its id,
  /// amount, direction and day matter there.
  Future<void> _decideStatus(Sale sale) async {
    final decided = await showLegacySettlementSheet(
      context,
      entry: FinancialEntry(
        id: sale.financialEntryId,
        flockId: sale.flockId,
        category: saleIncomeCategory,
        amount: sale.totalAmount,
        direction: FinanceDirection.income,
        entryDate: sale.date,
        paymentMethod: PaymentMethod.cash,
      ),
      settlements: widget.settlements,
      counterparties: widget.counterparties,
      currencyUnit: widget.currencyUnit,
    );
    if (decided && mounted && _editing?.id == sale.id) {
      // Its status is decided now; the form starts over from the list.
      setState(_resetForm);
    }
  }

  Widget _helper(String text) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.xs),
    child: Text(
      text,
      style: AppTypography.label.copyWith(color: AppColors.inkMuted),
    ),
  );

  /// With an adopted income entry the amount is that entry's amount and
  /// cannot be typed over (the sale and the entry must agree).
  Widget _amountField() => NumberField(
    label: AppStrings.saleAmountLabel,
    unit: currencyLabel(widget.currencyUnit),
    controller: _amountController,
    groupThousands: true,
    readOnly: _adoptedEntry != null,
  );

  Widget _adoptControls() {
    final adopted = _adoptedEntry;
    if (_editing != null) return const SizedBox.shrink();
    if (adopted != null) {
      return Padding(
        padding: const EdgeInsets.only(top: AppSpacing.sm),
        child: Row(
          children: [
            Expanded(
              child: Text(
                '${AppStrings.saleAdoptedNotePrefix}'
                '${formatMoney(adopted.amount, widget.currencyUnit)}',
                style: AppTypography.label.copyWith(color: AppColors.pine),
              ),
            ),
            TextButton(
              onPressed: _clearAdopted,
              child: const Text(AppStrings.saleAdoptClearAction),
            ),
          ],
        ),
      );
    }
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: TextButton(
        onPressed: _busy ? null : _chooseAdoptable,
        child: const Text(AppStrings.saleAdoptAction),
      ),
    );
  }

  Widget _salesSection() => Section(
    title: AppStrings.saleListTitle,
    children: [
      StreamBuilder<List<Sale>>(
        stream: _salesStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Text(
              AppStrings.saleFetchError,
              style: AppTypography.body.copyWith(color: AppColors.rust),
            );
          }
          final sales = snapshot.data ?? const <Sale>[];
          if (sales.isEmpty) {
            return Text(
              AppStrings.saleNoSalesMessage,
              style: AppTypography.body.copyWith(color: AppColors.inkMuted),
            );
          }
          return StreamBuilder<List<Counterparty>>(
            stream: _peopleStream,
            builder: (context, people) {
              final names = {
                for (final person in people.data ?? const <Counterparty>[])
                  person.id: person.name,
              };
              return Column(
                children: [for (final sale in sales) _saleRow(sale, names)],
              );
            },
          );
        },
      ),
    ],
  );

  Widget _saleRow(Sale sale, Map<String, String> names) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _ledgerRow(sale),
      if (names[sale.counterpartyId] != null)
        Text(names[sale.counterpartyId]!, style: AppTypography.body),
      _statusLine(sale),
    ],
  );

  /// Where the sale's money stands, under its row.
  Widget _statusLine(Sale sale) {
    final muted = AppTypography.label.copyWith(color: AppColors.inkMuted);
    final remaining = sale.remaining;
    if (remaining == null) {
      return Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.sm,
        children: [
          Text(AppStrings.financeUnreviewedLabel, style: muted),
          TextButton(
            onPressed: () => _decideStatus(sale),
            style: TextButton.styleFrom(
              minimumSize: const Size(0, AppSpacing.targetMin),
            ),
            child: const Text(AppStrings.financeDecideStatusAction),
          ),
        ],
      );
    }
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

  Widget _ledgerRow(Sale sale) {
    final perKg = sale.pricePerKg;
    return LedgerRow(
      date: sale.date,
      stacked: true,
      cells: [
        '${toPersianDigits(groupThousands('${sale.birds}'))}'
            ' ${AppStrings.saleBirdsUnit}',
        formatMoney(sale.totalAmount, widget.currencyUnit),
        if (perKg != null)
          '${formatMoney(perKg, widget.currencyUnit)}'
              '${AppStrings.salePerKgSuffix}',
      ],
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: AppStrings.saleEditTooltip,
            onPressed: () => _startEdit(sale),
            constraints: const BoxConstraints(
              minWidth: AppSpacing.targetMin,
              minHeight: AppSpacing.targetMin,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: AppStrings.saleDeleteTooltip,
            onPressed: () => _confirmDelete(sale),
            constraints: const BoxConstraints(
              minWidth: AppSpacing.targetMin,
              minHeight: AppSpacing.targetMin,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickDate() async {
    final picked = await showJalaliDatePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDate: _date,
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _chooseAdoptable() async {
    final List<FinancialEntry> entries;
    try {
      entries = await widget.controller.adoptableIncome(widget.flockId);
    } catch (_) {
      if (mounted) setState(() => _error = AppStrings.saleFetchError);
      return;
    }
    if (!mounted) return;
    final chosen = await showModalBottomSheet<FinancialEntry>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            const Text(AppStrings.saleAdoptSheetTitle, style: AppTypography.title),
            const SizedBox(height: AppSpacing.md),
            if (entries.isEmpty)
              Text(
                AppStrings.saleAdoptEmptyMessage,
                style: AppTypography.body.copyWith(color: AppColors.inkMuted),
              ),
            for (final entry in entries)
              ListTile(
                title: Text(
                  formatMoney(entry.amount, widget.currencyUnit),
                  style: AppTypography.body,
                ),
                subtitle: Text(
                  formatJalali(entry.entryDate),
                  style: AppTypography.label,
                ),
                onTap: () => Navigator.pop(sheetContext, entry),
              ),
          ],
        ),
      ),
    );
    if (chosen == null || !mounted) return;
    setState(() {
      _adoptedEntry = chosen;
      _amountController.text = toPersianDigits(
        groupThousandsDigits(
          '${rialToDisplay(chosen.amount, widget.currencyUnit)}',
        ),
      );
      _error = null;
    });
  }

  void _clearAdopted() {
    setState(() {
      _adoptedEntry = null;
      _amountController.clear();
    });
  }

  void _startEdit(Sale sale) {
    DateTime? localDay(DateTime? stored) => stored == null
        ? null
        : DateTime(stored.year, stored.month, stored.day);
    setState(() {
      _editing = sale;
      if (_isTracked(sale)) {
        _fields.reset(
          editing: true,
          counterpartyId: sale.counterpartyId,
          dueDate: localDay(sale.dueDate == null ? null : dealDay(sale.dueDate!)),
        );
      } else {
        _fields.reset();
      }
      _adoptedEntry = null;
      _date = sale.date;
      _birdsController.text = toPersianDigits('${sale.birds}');
      final weight = sale.totalWeightKg;
      _weightController.text = weight == null ? '' : toPersianDigits('$weight');
      _amountController.text = toPersianDigits(
        groupThousandsDigits(
          '${rialToDisplay(sale.totalAmount, widget.currencyUnit)}',
        ),
      );
      _noteController.text = sale.note ?? '';
      _error = null;
    });
    if (_isTracked(sale) && sale.counterpartyId != null) {
      _loadBuyerName(sale);
    }
  }

  /// The row shows the buyer's name, which the sale only knows by id.
  Future<void> _loadBuyerName(Sale sale) async {
    try {
      final all = await _peopleStream.first;
      if (!mounted || _editing?.id != sale.id) return;
      for (final person in all) {
        if (person.id == sale.counterpartyId) {
          _fields.setCounterparty(person);
          return;
        }
      }
    } on Object {
      // Cosmetic: the id is already kept, so a save is still safe.
    }
  }

  void _resetForm() {
    _birdsController.clear();
    _weightController.clear();
    _amountController.clear();
    _noteController.clear();
    _editing = null;
    _fields.reset();
    _adoptedEntry = null;
    _date = widget.date ?? DateTime.now();
    _error = null;
  }

  void _cancelEdit() => setState(_resetForm);

  Future<void> _confirmDelete(Sale sale) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(AppStrings.saleDeleteConfirmTitle),
        content: const Text(AppStrings.saleDeleteConfirmMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text(AppStrings.saleDeleteCancelAction),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(AppStrings.saleDeleteConfirmAction),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await widget.controller.delete(sale.id);
      if (_editing?.id == sale.id && mounted) setState(_resetForm);
      await _refreshLiveBirds();
    } on StateError catch (error) {
      _showSnack(error.message);
    } catch (_) {
      _showSnack(AppStrings.saleDeleteFailedSnackbar);
    }
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _save() async {
    if (_busy) return;
    final birds = tryParsePersianInt(_birdsController.text);
    final amountText = _amountController.text.trim();
    final amount = tryParsePersianInt(amountText);
    final weightText = _weightController.text.trim();
    final weight = weightText.isEmpty ? null : tryParsePersianDouble(weightText);
    if (birds == null ||
        amount == null ||
        (weightText.isNotEmpty && weight == null)) {
      setState(() => _error = AppStrings.saleValidationError);
      return;
    }
    final editing = _editing;
    final editingId = editing?.id;
    final total = displayToRial(amount: amount, unit: widget.currencyUnit);
    // An adopted entry keeps its own status, and so does an unreviewed sale
    // being corrected; every other save carries the payment terms.
    final carriesTerms = editing == null
        ? _adoptedEntry == null
        : _isTracked(editing);
    DealSettlement? settlement;
    DateTime? dueDate;
    if (carriesTerms) {
      final invalid = _fields.validate(total: total);
      if (invalid != null) {
        setState(() => _error = invalid);
        return;
      }
      settlement = _fields.build(total: total);
      dueDate = _fields.dueDate;
    }
    setState(() => _busy = true);
    final draft = SaleDraft(
      flockId: widget.flockId,
      date: _date,
      birds: birds,
      totalWeightKg: weight,
      totalAmount: total,
      note: _noteController.text,
      adoptEntryId: _adoptedEntry?.id,
      settlement: settlement,
      dueDate: dueDate,
    );
    try {
      await widget.controller.save(draft, editingId: editingId);
      if (!mounted) return;
      setState(_resetForm);
      _showSnack(
        editingId == null
            ? AppStrings.saleSavedSnackbar
            : AppStrings.saleUpdatedSnackbar,
      );
      await _refreshLiveBirds();
    } on ArgumentError catch (error) {
      if (mounted) setState(() => _error = error.message?.toString());
    } on StateError catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = AppStrings.saleSaveError);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}
