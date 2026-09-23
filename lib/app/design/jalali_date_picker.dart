import 'package:flutter/material.dart';
import 'package:shamsi_date/shamsi_date.dart';

import '../../core/format/persian_numerals.dart';
import 'tokens.dart';

/// Shows a Jalali (Persian) calendar dialog and returns the picked date, or
/// null if the farmer cancels — the day-only contract of Flutter's own
/// [showDatePicker], which has no Jalali calendar (the app was previously
/// using it directly, forcing farmers to navigate a Gregorian grid to find
/// e.g. "20 days ago" in their own calendar). Built on the already-present
/// `shamsi_date` package rather than a new dependency.
Future<DateTime?> showJalaliDatePicker({
  required BuildContext context,
  required DateTime firstDate,
  required DateTime lastDate,
  required DateTime initialDate,
}) {
  return showDialog<DateTime>(
    context: context,
    builder: (_) => _JalaliDatePickerDialog(
      firstDate: firstDate,
      lastDate: lastDate,
      initialDate: initialDate,
    ),
  );
}

int _monthIndex(Jalali date) => date.year * 12 + date.month;

const _weekdayLabels = ['ش', 'ی', 'د', 'س', 'چ', 'پ', 'ج'];
const _monthNames = [
  'فروردین',
  'اردیبهشت',
  'خرداد',
  'تیر',
  'مرداد',
  'شهریور',
  'مهر',
  'آبان',
  'آذر',
  'دی',
  'بهمن',
  'اسفند',
];

final class _JalaliDatePickerDialog extends StatefulWidget {
  const _JalaliDatePickerDialog({
    required this.firstDate,
    required this.lastDate,
    required this.initialDate,
  });

  final DateTime firstDate;
  final DateTime lastDate;
  final DateTime initialDate;

  @override
  State<_JalaliDatePickerDialog> createState() =>
      _JalaliDatePickerDialogState();
}

final class _JalaliDatePickerDialogState
    extends State<_JalaliDatePickerDialog> {
  late Jalali _displayedMonth;
  late Jalali _selected;
  late final Jalali _min;
  late final Jalali _max;

  @override
  void initState() {
    super.initState();
    _selected = Jalali.fromDateTime(widget.initialDate);
    _displayedMonth = _selected;
    _min = Jalali.fromDateTime(widget.firstDate);
    _max = Jalali.fromDateTime(widget.lastDate);
  }

  bool get _canGoPrevious => _monthIndex(_displayedMonth) > _monthIndex(_min);
  bool get _canGoNext => _monthIndex(_displayedMonth) < _monthIndex(_max);

  @override
  Widget build(BuildContext context) {
    final firstOfMonth = _displayedMonth.withDay(1);
    // Jalali weekDay: 1 = شنبه (the first column here) .. 7 = جمعه.
    final leadingBlanks = firstOfMonth.weekDay - 1;
    final daysInMonth = _displayedMonth.monthLength;

    return Dialog(
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: SizedBox(
            width: 320,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.chevron_right),
                      onPressed: _canGoPrevious
                          ? () => setState(
                              () => _displayedMonth = _displayedMonth.addMonths(
                                -1,
                              ),
                            )
                          : null,
                    ),
                    Expanded(
                      child: Text(
                        '${_monthNames[_displayedMonth.month - 1]} ${toPersianDigits('${_displayedMonth.year}')}',
                        textAlign: TextAlign.center,
                        style: AppTypography.body.copyWith(
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.chevron_left),
                      onPressed: _canGoNext
                          ? () => setState(
                              () => _displayedMonth = _displayedMonth.addMonths(
                                1,
                              ),
                            )
                          : null,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                GridView.count(
                  crossAxisCount: 7,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    for (final label in _weekdayLabels)
                      Center(
                        child: Text(
                          label,
                          style: AppTypography.label.copyWith(
                            color: AppColors.inkMuted,
                          ),
                        ),
                      ),
                    for (var i = 0; i < leadingBlanks; i++)
                      const SizedBox.shrink(),
                    for (var day = 1; day <= daysInMonth; day++) _dayCell(day),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('لغو'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _dayCell(int day) {
    final cell = Jalali(_displayedMonth.year, _displayedMonth.month, day);
    final enabled = cell >= _min && cell <= _max;
    final selected =
        cell.year == _selected.year &&
        cell.month == _selected.month &&
        cell.day == _selected.day;

    return InkWell(
      onTap: enabled
          ? () => Navigator.of(context).pop(cell.toDateTime())
          : null,
      child: Center(
        child: Container(
          width: AppSpacing.xl,
          height: AppSpacing.xl,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: selected ? AppColors.amber : null,
          ),
          alignment: Alignment.center,
          child: Text(
            toPersianDigits('$day'),
            style: AppTypography.body.copyWith(
              color: !enabled
                  ? AppColors.inkMuted.withValues(alpha: 0.4)
                  : selected
                  ? AppColors.onAmber
                  : AppColors.ink,
            ),
          ),
        ),
      ),
    );
  }
}
