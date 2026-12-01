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
  const LedgerRow({
    required this.date,
    required this.cells,
    this.cellColors,
    this.stacked = false,
    this.trailing,
    super.key,
  });

  final DateTime date;
  final List<String> cells;

  /// Optional per-cell colour override, same length/order as [cells].
  /// A `null` entry (or a missing trailing entry, if this list is
  /// shorter than [cells]) falls back to the default [AppColors.ink].
  final List<Color?>? cellColors;
  final bool stacked;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.rule, width: 1)),
      ),
      child: stacked
          ? _stackedContent()
          : Row(
              children: [
                Text(
                  formatJalali(date),
                  style: AppTypography.body.copyWith(color: AppColors.ink),
                ),
                const SizedBox(width: AppSpacing.md),
                for (var i = 0; i < cells.length; i++)
                  Expanded(
                    child: Text(
                      cells[i],
                      textAlign: TextAlign.right,
                      style: AppTypography.label.copyWith(
                        color: _colorAt(i) ?? AppColors.ink,
                      ),
                    ),
                  ),
              ],
            ),
    );
  }

  Widget _stackedContent() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (cells.isNotEmpty)
                  Text(
                    cells.first,
                    style: AppTypography.body.copyWith(
                      color: _colorAt(0) ?? AppColors.ink,
                    ),
                  ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  formatJalali(date),
                  style: AppTypography.label.copyWith(
                    color: AppColors.inkMuted,
                  ),
                ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
      for (var i = 1; i < cells.length; i++) ...[
        const SizedBox(height: AppSpacing.xs),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Text(
            cells[i],
            textAlign: TextAlign.right,
            softWrap: false,
            maxLines: 1,
            style: AppTypography.amount.copyWith(
              color: _colorAt(i) ?? AppColors.ink,
            ),
          ),
        ),
      ],
    ],
  );

  Color? _colorAt(int index) {
    final colors = cellColors;
    if (colors == null || index >= colors.length) return null;
    return colors[index];
  }
}
