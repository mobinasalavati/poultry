import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../../app/app_strings.dart';
import '../../../app/design/primary_action.dart';
import '../../../app/design/tokens.dart';
import '../../../core/format/persian_numerals.dart';
import '../../../core/money/money.dart';
import '../../../core/money/money_format.dart';
import '../../flocks/domain/flock_models.dart';
import '../application/finance_controller.dart';
import '../application/finance_import_parser.dart';
import '../domain/finance_import_models.dart';
import '../domain/finance_models.dart';

/// Imports a shopping-list `.xlsx` file into finance expense entries for
/// [flockId]. Two phases in one screen: pick a payment method and a file
/// (producing a parsed [ImportedRow] preview), then confirm to save only
/// the rows that parsed cleanly — mirrors `BackupScreen`'s single-screen,
/// multi-phase restore flow.
final class FinanceImportScreen extends StatefulWidget {
  const FinanceImportScreen({
    required this.controller,
    required this.flockId,
    required this.currencyUnit,
    this.contextLabel,
    this.pickFile,
    super.key,
  });

  final FinanceController controller;
  final FlockId flockId;
  final CurrencyUnit currencyUnit;

  /// «farm · flock» line shown above the content.
  final String? contextLabel;

  /// Overrides `FilePicker.pickFile` — production code never passes this
  /// (defaults to the real plugin call); tests inject a fake to avoid
  /// `MissingPluginException` under `flutter_test` (same seam as
  /// `BackupScreen.pickFile`).
  final Future<PlatformFile?> Function({
    required FileType type,
    List<String>? allowedExtensions,
  })? pickFile;

  @override
  State<FinanceImportScreen> createState() => _FinanceImportScreenState();
}

final class _FinanceImportScreenState extends State<FinanceImportScreen> {
  PaymentMethod _paymentMethod = PaymentMethod.cash;
  List<ImportedRow>? _rows;
  String? _error;
  bool _busy = false;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text(AppStrings.financeImportScreenTitle)),
        body: ListView(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          children: [
            if (widget.contextLabel != null) ...[
              Text(
                widget.contextLabel!,
                style: AppTypography.label.copyWith(color: AppColors.inkMuted),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            ..._rows == null ? _pickFileView() : _previewView(_rows!),
          ],
        ),
      );

  List<Widget> _pickFileView() => [
        Text(
          AppStrings.financePaymentMethodLabel,
          style: AppTypography.label.copyWith(color: AppColors.inkMuted),
        ),
        const SizedBox(height: AppSpacing.sm),
        _paymentMethodSelector(),
        const SizedBox(height: AppSpacing.xs),
        Text(
          AppStrings.financeImportPaymentMethodHint,
          style: AppTypography.label.copyWith(color: AppColors.inkMuted),
        ),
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
          label: AppStrings.financeImportPickFileAction,
          icon: Icons.upload_file,
          onPressed: _busy ? null : _handlePickFile,
          busy: _busy,
        ),
      ];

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

  Future<void> _handlePickFile() async {
    setState(() {
      _error = null;
      _busy = true;
    });
    try {
      final file = await (widget.pickFile ?? FilePicker.pickFile)(
        type: FileType.custom,
        allowedExtensions: const ['xlsx'],
      );
      if (file == null) return; // Cancelled: no error.
      final bytes = await file.readAsBytes();
      final rows = parseFinanceImportWorkbook(
        bytes,
        flockId: widget.flockId,
        paymentMethod: _paymentMethod,
        currencyUnit: widget.currencyUnit,
      );
      if (mounted) setState(() => _rows = rows);
    } on ArgumentError catch (error) {
      if (mounted) setState(() => _error = error.message?.toString());
    } catch (_) {
      if (mounted) setState(() => _error = AppStrings.financeImportGenericError);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  List<Widget> _previewView(List<ImportedRow> rows) {
    final readyCount = rows.where((row) => row.isReady).length;
    final skippedCount = rows.length - readyCount;
    return [
      Text(
        '${toPersianDigits('$readyCount')}${AppStrings.financeImportSummaryReadySuffix}'
        '${AppStrings.financeImportSummarySeparator}'
        '${toPersianDigits('$skippedCount')}${AppStrings.financeImportSummarySkippedSuffix}',
        style: AppTypography.body.copyWith(color: AppColors.ink),
      ),
      const SizedBox(height: AppSpacing.md),
      for (final row in rows) _previewRow(row),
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
        label: AppStrings.financeImportConfirmAction,
        icon: Icons.check,
        onPressed: (_busy || readyCount == 0) ? null : () => _confirmImport(rows),
        busy: _busy,
      ),
      Padding(
        padding: const EdgeInsets.only(top: AppSpacing.sm),
        child: TextButton(
          onPressed: _busy ? null : () => setState(() => _rows = null),
          child: const Text(AppStrings.financeImportCancelPreviewAction),
        ),
      ),
    ];
  }

  Widget _previewRow(ImportedRow row) {
    final rowLabel =
        '${AppStrings.financeImportRowLabelPrefix}${toPersianDigits('${row.rowNumber}')}';
    final draft = row.draft;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            rowLabel,
            style: AppTypography.label.copyWith(color: AppColors.inkMuted),
          ),
          if (draft != null)
            Text(
              '${row.rawDate} — ${draft.category}'
              '${draft.item != null ? ' / ${draft.item}' : ''}'
              ' — ${formatMoney(draft.amount, widget.currencyUnit)}',
              style: AppTypography.body.copyWith(color: AppColors.ink),
            )
          else
            Text(
              '${row.rawItem.isEmpty ? row.rawDate : row.rawItem} — ${row.skipReason}',
              style: AppTypography.body.copyWith(color: AppColors.rust),
            ),
        ],
      ),
    );
  }

  Future<void> _confirmImport(List<ImportedRow> rows) async {
    setState(() {
      _error = null;
      _busy = true;
    });
    final drafts = [for (final row in rows) if (row.draft != null) row.draft!];
    try {
      await widget.controller.saveAllFinancialEntries(drafts);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text(AppStrings.financeImportSuccessSnackbar)),
        );
        Navigator.of(context).pop();
      }
    } on ArgumentError catch (error) {
      if (mounted) setState(() => _error = error.message?.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}
