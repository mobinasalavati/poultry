import 'package:flutter/material.dart';

import '../../core/date/jalali_date_service.dart';
import 'tokens.dart';

/// A single ruled ledger row: a Jalali date on the leading side and a
/// right-aligned, tabular-figure column of [cells] values.
///
/// Flat by design — no card, no elevation, no radius. Meant to be stacked
/// directly in a list; each row draws its own 1px [AppColors.rule] hairline
/// beneath it so consecutive rows read as a ruled ledger sheet. [cells] are
/// laid out with one [Expanded] per value (equal width), so the same column
/// position lines up vertically across stacked rows as long as callers pass
/// the same number of cells in the same order for every row.
final class LedgerRow extends StatelessWidget {
  const LedgerRow({required this.date, required this.cells, super.key});

  final DateTime date;
  final List<String> cells;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.rule, width: 1)),
      ),
      child: Row(
        children: [
          Text(
            formatJalali(date),
            style: AppTypography.body.copyWith(color: AppColors.ink),
          ),
          const SizedBox(width: AppSpacing.md),
          for (final cell in cells)
            Expanded(
              child: Text(
                cell,
                textAlign: TextAlign.right,
                style: AppTypography.label.copyWith(color: AppColors.ink),
              ),
            ),
        ],
      ),
    );
  }
}
