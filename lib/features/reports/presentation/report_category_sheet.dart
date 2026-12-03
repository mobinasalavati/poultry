import 'package:flutter/material.dart';

import '../../../app/app_strings.dart';
import '../../../app/design/ledger_row.dart';
import '../../../app/design/money_value.dart';
import '../../../app/design/tokens.dart';
import '../../../core/money/money.dart';
import '../../../core/money/money_format.dart';
import '../../finance/domain/finance_models.dart';
import '../domain/report_chart_data.dart';

/// Read-only list of one expense category's entries for the report range,
/// with an unsigned total. [entries] is the whole period's list; the sheet
/// keeps only the expense entries of exactly [category].
final class CategoryEntriesSheet extends StatelessWidget {
  const CategoryEntriesSheet({
    required this.category,
    required this.entries,
    required this.currencyUnit,
    super.key,
  });

  final String category;
  final List<FinancialEntry> entries;
  final CurrencyUnit currencyUnit;

  @override
  Widget build(BuildContext context) {
    final rows = expenseEntriesForCategory(entries, category);
    final total = rows.fold<int>(0, (sum, entry) => sum + entry.amount.value);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(category, style: AppTypography.title),
        const SizedBox(height: AppSpacing.md),
        MoneyValue(
          amount: MoneyRial(total),
          unit: currencyUnit,
          color: AppColors.rust,
          prefix: AppStrings.reportsCategorySheetTotalPrefix,
        ),
        const SizedBox(height: AppSpacing.md),
        for (final entry in rows)
          LedgerRow(
            stacked: true,
            date: entry.entryDate,
            cells: [
              entry.item ?? entry.category,
              formatMoney(entry.amount, currencyUnit),
            ],
            cellSemanticLabels: [
              null,
              '${AppStrings.reportsExpenseLegendLabel}: ${formatMoney(entry.amount, currencyUnit)}',
            ],
            cellColors: const [null, AppColors.rust],
          ),
      ],
    );
  }
}

/// Opens [CategoryEntriesSheet] as a bottom sheet.
Future<void> showCategoryEntriesSheet({
  required BuildContext context,
  required String category,
  required List<FinancialEntry> entries,
  required CurrencyUnit currencyUnit,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  builder: (_) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: CategoryEntriesSheet(
        category: category,
        entries: entries,
        currencyUnit: currencyUnit,
      ),
    ),
  ),
);
