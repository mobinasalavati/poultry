import 'package:flutter/material.dart';

import '../../core/format/persian_numerals.dart';
import '../app_strings.dart';
import 'farm_card.dart';
import 'primary_action.dart';
import 'tokens.dart';

/// Farm identity and cycle context followed by today's actionable status.
final class DayBand extends StatelessWidget {
  const DayBand({
    required this.dayOfCycle,
    required this.cycleLength,
    required this.loggedToday,
    required this.onLogToday,
    this.farmName,
    this.flockName,
    this.enabled = true,
    super.key,
  });
  final int dayOfCycle;
  final int cycleLength;
  final bool loggedToday;
  final VoidCallback onLogToday;
  final String? farmName;
  final String? flockName;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final fraction = cycleLength <= 0
        ? 0.0
        : (dayOfCycle / cycleLength).clamp(0.0, 1.0);
    final reducedMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.xl),
            decoration: BoxDecoration(
              color: AppColors.pine,
              borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.egg_outlined,
                            color: AppColors.paperRaised,
                            size: 32,
                          ),
                          if (farmName != null) ...[
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              farmName!,
                              style: AppTypography.title.copyWith(
                                color: AppColors.paperRaised,
                              ),
                            ),
                          ],
                          if (flockName != null)
                            Text(
                              flockName!,
                              style: AppTypography.label.copyWith(
                                color: AppColors.paperRaised,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.lg),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          AppStrings.dayOfCycle,
                          style: AppTypography.label.copyWith(
                            color: AppColors.paperRaised,
                          ),
                        ),
                        Text(
                          toPersianDigits(dayOfCycle.toString()),
                          style: AppTypography.metric.copyWith(
                            color: AppColors.paperRaised,
                          ),
                        ),
                        Text(
                          AppStrings.cycleOfPrefix +
                              toPersianDigits(cycleLength.toString()),
                          style: AppTypography.label.copyWith(
                            color: AppColors.paperRaised,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                SizedBox(
                  height: 4,
                  child: Stack(
                    alignment: AlignmentDirectional.centerStart,
                    children: [
                      const ColoredBox(
                        color: AppColors.inkMuted,
                        child: SizedBox.expand(),
                      ),
                      TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: fraction),
                        duration: reducedMotion
                            ? Duration.zero
                            : const Duration(milliseconds: 400),
                        curve: Curves.easeOut,
                        builder: (context, value, child) =>
                            FractionallySizedBox(
                              alignment: AlignmentDirectional.centerStart,
                              widthFactor: value,
                              child: const ColoredBox(
                                color: AppColors.amber,
                                child: SizedBox(height: 4),
                              ),
                            ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          FarmCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      loggedToday
                          ? Icons.check_circle_outline
                          : Icons.edit_note,
                      color: AppColors.pine,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        loggedToday
                            ? AppStrings.todayRecorded
                            : AppStrings.todayUnrecorded,
                        style: AppTypography.title.copyWith(
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  AppStrings.todayHint,
                  style: AppTypography.label.copyWith(
                    color: AppColors.inkMuted,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: AppSpacing.targetPrimary,
                  ),
                  child: PrimaryAction(
                    label: loggedToday
                        ? AppStrings.todayEdit
                        : AppStrings.logToday,
                    icon: loggedToday ? Icons.edit_outlined : Icons.add,
                    onPressed: enabled ? onLogToday : null,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
