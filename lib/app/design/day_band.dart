import 'package:flutter/material.dart';

import '../../core/format/persian_numerals.dart';
import 'tokens.dart';

/// The signature element: day of the broiler cycle, cycle progress, and
/// today's logging status. The only saturated surface in the app.
final class DayBand extends StatelessWidget {
  const DayBand({
    required this.dayOfCycle,
    required this.cycleLength,
    required this.loggedToday,
    required this.onLogToday,
    super.key,
  });

  final int dayOfCycle;
  final int cycleLength;
  final bool loggedToday;
  final VoidCallback onLogToday;

  @override
  Widget build(BuildContext context) {
    final progressFraction = cycleLength <= 0
        ? 0.0
        : (dayOfCycle / cycleLength).clamp(0.0, 1.0).toDouble();
    final disableAnimations = MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    return ColoredBox(
      color: AppColors.amber,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          vertical: AppSpacing.xl,
          horizontal: AppSpacing.lg,
        ),
        child: SizedBox(
          width: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                toPersianDigits('$dayOfCycle'),
                style: AppTypography.dayNumber.copyWith(color: AppColors.onAmber),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'روز از ${toPersianDigits('$cycleLength')}',
                style: AppTypography.label.copyWith(
                  color: AppColors.onAmber.withValues(alpha: 0.7),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.lg),
              _ProgressRule(
                fraction: progressFraction,
                disableAnimations: disableAnimations,
              ),
              const SizedBox(height: AppSpacing.lg),
              _StatusRow(loggedToday: loggedToday, onLogToday: onLogToday),
            ],
          ),
        ),
      ),
    );
  }
}

/// The 3dp progress rule showing cycle-completion fraction. The one
/// animation in the app: fills from 0 to [fraction] over 400ms, unless the
/// platform requests reduced motion, in which case it jumps straight there.
class _ProgressRule extends StatelessWidget {
  const _ProgressRule({required this.fraction, required this.disableAnimations});

  final double fraction;
  final bool disableAnimations;

  static const double _height = 3;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: _height,
      width: double.infinity,
      child: Stack(
        alignment: AlignmentDirectional.centerStart,
        children: [
          ColoredBox(
            color: AppColors.onAmber.withValues(alpha: 0.3),
            child: const SizedBox(height: _height, width: double.infinity),
          ),
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: fraction),
            duration: disableAnimations ? Duration.zero : const Duration(milliseconds: 400),
            curve: Curves.easeOut,
            builder: (context, value, child) {
              return FractionallySizedBox(
                alignment: AlignmentDirectional.centerStart,
                widthFactor: value,
                child: ColoredBox(
                  color: AppColors.onAmber,
                  child: const SizedBox(height: _height),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Status dot + label, plus the "log today" action when not yet logged.
class _StatusRow extends StatelessWidget {
  const _StatusRow({required this.loggedToday, required this.onLogToday});

  final bool loggedToday;
  final VoidCallback onLogToday;

  @override
  Widget build(BuildContext context) {
    final dot = Container(
      width: AppSpacing.sm,
      height: AppSpacing.sm,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: loggedToday ? AppColors.onAmber : AppColors.rust,
      ),
    );
    final statusText = Text(
      loggedToday ? 'امروز ثبت شد' : 'امروز ثبت نشده',
      style: AppTypography.body.copyWith(color: AppColors.onAmber),
    );

    if (loggedToday) {
      return Row(
        children: [
          dot,
          const SizedBox(width: AppSpacing.sm),
          Flexible(child: statusText),
        ],
      );
    }

    // At large device font-scaling settings, the dot + label + "log today"
    // action no longer fit on one line at any reasonable width (a
    // `RenderFlex` overflow at 1.5x/2.0x textScaler). Rather than shrinking
    // the type scale, stack the label above the action once the scale
    // factor crosses a threshold; below it, this renders exactly as before
    // (a single row with the action pushed to the trailing edge).
    // `scale(14) / 14` reads back the effective linear scale factor
    // regardless of the sample value, for both `TextScaler.linear` (used in
    // tests) and the platform's own scaler.
    final textScaleFactor = MediaQuery.textScalerOf(context).scale(14) / 14;
    final stackVertically = textScaleFactor > 1.3;

    final statusLine = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        dot,
        const SizedBox(width: AppSpacing.sm),
        Flexible(child: statusText),
      ],
    );

    if (stackVertically) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          statusLine,
          const SizedBox(height: AppSpacing.sm),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: _LogTodayAction(onPressed: onLogToday),
          ),
        ],
      );
    }

    return Row(
      children: [
        dot,
        const SizedBox(width: AppSpacing.sm),
        statusText,
        const Spacer(),
        _LogTodayAction(onPressed: onLogToday),
      ],
    );
  }
}

/// The glove-friendly "log today" tap target shown while today is unlogged.
class _LogTodayAction extends StatelessWidget {
  const _LogTodayAction({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: AppSpacing.targetPrimary,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'ثبت امروز',
                  style: AppTypography.action.copyWith(color: AppColors.onAmber),
                ),
                const SizedBox(width: AppSpacing.xs),
                const Icon(Icons.arrow_back, color: AppColors.onAmber, size: AppSpacing.xl),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
