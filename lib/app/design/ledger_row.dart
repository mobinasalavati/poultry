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
    this.cellSemanticLabels,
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

  /// Optional spoken descriptions, preserving direction without visual signs.
  final List<String?>? cellSemanticLabels;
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
                  Expanded(child: _cellText(i)),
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
          child: _cellText(i, amount: true),
        ),
      ],
    ],
  );

  Widget _cellText(int index, {bool amount = false}) {
    final text = Text(
      cells[index],
      textAlign: TextAlign.right,
      softWrap: !amount,
      maxLines: amount ? 1 : null,
      style: (amount ? AppTypography.amount : AppTypography.label).copyWith(
        color: _colorAt(index) ?? AppColors.ink,
      ),
    );
    final labels = cellSemanticLabels;
    final label = labels != null && index < labels.length
        ? labels[index]
        : null;
    return label == null
        ? text
        : Semantics(label: label, excludeSemantics: true, child: text);
  }

  Color? _colorAt(int index) {
    final colors = cellColors;
    if (colors == null || index >= colors.length) return null;
    return colors[index];
  }
}
