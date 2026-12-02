import 'package:flutter/material.dart';

import '../../../app/app_strings.dart';
import '../../../app/design/jalali_date_picker.dart';
import '../../../app/design/metric_row.dart';
import '../../../app/design/money_value.dart';
import '../../../app/design/primary_action.dart';
import '../../../app/design/section.dart';
import '../../../app/design/tokens.dart';
import '../../../core/date/jalali_date_service.dart';
import '../../../core/format/persian_numerals.dart';
import '../../../core/money/money.dart';
import '../application/flock_controller.dart';
import '../domain/flock_models.dart';

/// Ends an active flock's cycle. Nothing is typed in here: the sold birds,
/// weight and money all come from the cycle's sales, logs and finance entries
/// (see [CloseoutPreview]). The farmer reviews them, picks the closing day,
/// confirms (closing is not reversible in the app) and the screen pops.
///
/// While birds remain on the farm the action is disabled and a button leads to
/// the sales screen instead — closing never invents a sale.
final class FlockCloseoutScreen extends StatefulWidget {
  const FlockCloseoutScreen({
    required this.controller,
    required this.flock,
    required this.onOpenSales,
    this.currencyUnit = CurrencyUnit.toman,
    this.now,
    super.key,
  });

  final FlockController controller;
  final Flock flock;

  /// Opens the sales screen for [flock]; the preview is reloaded afterwards.
  final Future<void> Function() onOpenSales;
  final CurrencyUnit currencyUnit;

  /// The moment treated as "today" (injectable for tests).
  final DateTime? now;

  @override
  State<FlockCloseoutScreen> createState() => _FlockCloseoutScreenState();
}

final class _FlockCloseoutScreenState extends State<FlockCloseoutScreen> {
  late final DateTime _today;
  CloseoutPreview? _preview;
  DateTime? _date;
  String? _error;
  bool _loadFailed = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final now = widget.now ?? DateTime.now();
    _today = DateTime(now.year, now.month, now.day);
    _load();
  }

  /// The earliest closing day as a local calendar day (what the picker uses).
  DateTime _earliest(CloseoutPreview preview) {
    final day = preview.earliestCloseDate;
    return DateTime(day.year, day.month, day.day);
  }

  Future<void> _load() async {
    try {
      final preview = await widget.controller.closeoutPreview(widget.flock.id);
      if (!mounted) return;
      final earliest = _earliest(preview);
      final chosen = _date ?? _today;
      setState(() {
        _preview = preview;
        // A record added since the last load may have moved the floor above
        // the previously chosen day.
        _date = chosen.isBefore(earliest) ? earliest : chosen;
        _loadFailed = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadFailed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final preview = _preview;
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.flockCloseoutTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: [
          Text(
            '${AppStrings.flockCloseoutFlockLabelPrefix}${widget.flock.name}',
            style: AppTypography.body.copyWith(color: AppColors.ink),
          ),
          const SizedBox(height: AppSpacing.lg),
          if (_loadFailed)
            Text(
              AppStrings.flockCloseoutLoadError,
              style: AppTypography.body.copyWith(color: AppColors.rust),
            )
          else if (preview == null)
            const Center(child: CircularProgressIndicator())
          else
            ..._content(preview),
        ],
      ),
    );
  }

  List<Widget> _content(CloseoutPreview preview) {
    final soldKg = preview.soldKg;
    final net = preview.totalIncome - preview.totalExpenses;
    final isLoss = net.value < 0;
    final hasBirdsLeft = preview.liveBirds > 0;
    return [
      Section(
        title: AppStrings.flockCloseoutSalesSectionTitle,
        children: [
          MetricRow(
            label: AppStrings.flockCloseoutSalesCountLabel,
            value: _count(preview.salesCount),
          ),
          const SizedBox(height: AppSpacing.sm),
          MetricRow(
            label: AppStrings.flockCloseoutSoldBirdsLabel,
            value: _count(preview.soldBirds),
            unit: AppStrings.flockCloseoutSoldBirdsUnit,
          ),
          const SizedBox(height: AppSpacing.sm),
          MetricRow(
            label: AppStrings.flockCloseoutSoldKgLabel,
            value: soldKg == null
                ? AppStrings.flockCloseoutInsufficientData
                : toPersianDigits(groupThousands(soldKg.toStringAsFixed(1))),
            unit: soldKg == null ? null : AppStrings.flockCloseoutSoldKgUnit,
          ),
          if (soldKg == null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: Text(
                AppStrings.flockCloseoutWeightHint,
                style: AppTypography.label.copyWith(color: AppColors.inkMuted),
              ),
            ),
          const SizedBox(height: AppSpacing.sm),
          MetricRow(
            label: AppStrings.flockCloseoutRemainingBirdsLabel,
            value: _count(preview.liveBirds),
            unit: AppStrings.flockCloseoutSoldBirdsUnit,
            tone: hasBirdsLeft ? MetricTone.negative : MetricTone.neutral,
          ),
        ],
      ),
      const SizedBox(height: AppSpacing.md),
      Section(
        title: AppStrings.flockCloseoutMoneySectionTitle,
        children: [
          _moneyRow(
            AppStrings.flockCloseoutExpensesLabel,
            preview.totalExpenses,
          ),
          const SizedBox(height: AppSpacing.sm),
          _moneyRow(AppStrings.flockCloseoutIncomeLabel, preview.totalIncome),
          const SizedBox(height: AppSpacing.sm),
          MoneyValue(
            amount: net,
            unit: widget.currencyUnit,
            prefix: AppStrings.profitOrLossLabelPrefix(isLoss),
            color: isLoss ? AppColors.rust : AppColors.pine,
          ),
        ],
      ),
      const SizedBox(height: AppSpacing.lg),
      Row(
        children: [
          Expanded(
            child: Text(
              AppStrings.flockCloseoutDateLabelPrefix + formatJalali(_date!),
              style: AppTypography.body.copyWith(color: AppColors.ink),
            ),
          ),
          IconButton(
            tooltip: AppStrings.flockCloseoutPickDateTooltip,
            onPressed: _busy ? null : () => _pickDate(preview),
            icon: const Icon(Icons.edit_calendar_outlined),
          ),
        ],
      ),
      if (hasBirdsLeft) ...[
        const SizedBox(height: AppSpacing.md),
        Text(
          AppStrings.flockCloseoutBirdsRemainMessage,
          style: AppTypography.body.copyWith(color: AppColors.rust),
        ),
        const SizedBox(height: AppSpacing.md),
        OutlinedButton(
          onPressed: _openSales,
          child: const Text(AppStrings.flockCloseoutOpenSalesAction),
        ),
      ],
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
        label: AppStrings.flockHistoryCompleteFlockAction,
        icon: Icons.check_circle_outline,
        onPressed: hasBirdsLeft ? null : () => _complete(preview),
        busy: _busy,
      ),
    ];
  }

  Widget _moneyRow(String label, MoneyRial amount) => Row(
    children: [
      Expanded(
        child: Text(
          label,
          style: AppTypography.body.copyWith(color: AppColors.inkMuted),
        ),
      ),
      MoneyValue(
        amount: amount,
        unit: widget.currencyUnit,
        style: AppTypography.body,
      ),
    ],
  );

  String _count(int value) => toPersianDigits(groupThousands('$value'));

  Future<void> _pickDate(CloseoutPreview preview) async {
    final earliest = _earliest(preview);
    final picked = await showJalaliDatePicker(
      context: context,
      firstDate: earliest,
      lastDate: _today.isBefore(earliest) ? earliest : _today,
      initialDate: _date!,
    );
    if (picked != null && mounted) {
      setState(() => _date = DateTime(picked.year, picked.month, picked.day));
    }
  }

  Future<void> _openSales() async {
    await widget.onOpenSales();
    if (mounted) await _load();
  }

  Future<void> _complete(CloseoutPreview preview) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(AppStrings.flockCloseoutConfirmTitle),
        content: Text(
          '${AppStrings.flockCloseoutConfirmMessagePrefix}${widget.flock.name}'
          '${AppStrings.flockCloseoutConfirmMessageMiddle}${_count(preview.soldBirds)}'
          '${AppStrings.flockCloseoutConfirmMessageSuffix}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text(AppStrings.flockCloseoutCancelAction),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(AppStrings.flockCloseoutConfirmAction),
          ),
        ],
      ),
    );
    if (!(confirmed ?? false)) return;

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.controller.completeActiveFlock(widget.flock.id, _date!);
      if (mounted) Navigator.of(context).pop();
    } on ArgumentError catch (error) {
      if (mounted) {
        setState(() {
          _error = error.message?.toString();
          _busy = false;
        });
      }
    } on StateError catch (error) {
      if (mounted) {
        setState(() {
          _error = error.message;
          _busy = false;
        });
      }
    }
  }
}
