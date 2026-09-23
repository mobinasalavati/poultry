import 'package:flutter/material.dart';

import '../../../app/app_strings.dart';
import '../../../app/design/number_field.dart';
import '../../../app/design/primary_action.dart';
import '../../../app/design/tokens.dart';
import '../../../core/date/jalali_date_service.dart';
import '../../../core/format/persian_numerals.dart';
import '../../../core/units/farm_units.dart';
import '../application/daily_log_controller.dart';
import '../domain/daily_log_models.dart';
import '../../flocks/domain/flock_models.dart';

final class DailyLogScreen extends StatefulWidget {
  const DailyLogScreen({
    required this.controller,
    required this.flockId,
    required this.currentLiveBirds,
    required this.date,
    this.feedUnit = FeedUnit.kilogram,
    this.waterUnit = WaterUnit.liter,
    this.onSaved,
    super.key,
  });

  final DailyLogController controller;
  final FlockId flockId;
  final int currentLiveBirds;
  final DateTime date;

  /// The farm-wide unit the feed field is typed and shown in — converted to
  /// canonical kilograms at save time. Set once during onboarding.
  final FeedUnit feedUnit;

  /// The farm-wide unit the water field is typed and shown in — converted to
  /// canonical liters at save time. Set once during onboarding.
  final WaterUnit waterUnit;
  final VoidCallback? onSaved;

  @override
  State<DailyLogScreen> createState() => _DailyLogScreenState();
}

final class _DailyLogScreenState extends State<DailyLogScreen> {
  final _mortalityController = TextEditingController();
  final _feedController = TextEditingController();
  final _waterController = TextEditingController();
  final _temperatureController = TextEditingController();
  final _weightGainController = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _mortalityController.dispose();
    _feedController.dispose();
    _waterController.dispose();
    _temperatureController.dispose();
    _weightGainController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.dailyLogTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: Text(
              '${AppStrings.dailyLogDateLabelPrefix}${formatJalali(widget.date)}',
              style: AppTypography.body.copyWith(color: AppColors.ink),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: NumberField(
              label: AppStrings.dailyLogMortalityLabel,
              unit: AppStrings.dailyLogBirdsUnit,
              controller: _mortalityController,
              allowDecimal: false,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: _mortalityStepper(),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: NumberField(
              label: AppStrings.dailyLogFeedLabel,
              unit: feedUnitLabel(widget.feedUnit),
              controller: _feedController,
              allowDecimal: true,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: NumberField(
              label: AppStrings.dailyLogWaterLabel,
              unit: waterUnitLabel(widget.waterUnit),
              controller: _waterController,
              allowDecimal: true,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: NumberField(
              label: AppStrings.dailyLogTemperatureLabel,
              unit: AppStrings.dailyLogTemperatureUnit,
              controller: _temperatureController,
              allowDecimal: true,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: NumberField(
              label: AppStrings.dailyLogWeightGainLabel,
              unit: AppStrings.dailyLogWeightGainUnit,
              controller: _weightGainController,
              allowDecimal: true,
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: Text(
                _error!,
                style: AppTypography.body.copyWith(color: AppColors.rust),
              ),
            ),
          PrimaryAction(
            label: AppStrings.save,
            icon: Icons.check,
            onPressed: _save,
            busy: _busy,
          ),
        ],
      ),
    );
  }

  /// ±1 / ±10 quick-adjust row for the mortality field only (per the plan:
  /// "It is the field most often filled with gloves, and the one where a
  /// typo is most costly. Do not add steppers to the other fields.").
  ///
  /// Laid out as a full-width row of four equally-sized buttons directly
  /// below the mortality [NumberField], rather than beside it, so each
  /// button keeps a comfortable glove-sized tap target
  /// ([AppSpacing.targetMin]) without competing for horizontal space with
  /// the field itself (which must stay wide enough to show its label, the
  /// typed value, and the قطعه unit suffix in RTL).
  Widget _mortalityStepper() {
    return Row(
      children: [
        Expanded(child: _stepperButton(AppStrings.dailyLogStepperMinus10, -10)),
        const SizedBox(width: AppSpacing.sm),
        Expanded(child: _stepperButton(AppStrings.dailyLogStepperMinus1, -1)),
        const SizedBox(width: AppSpacing.sm),
        Expanded(child: _stepperButton(AppStrings.dailyLogStepperPlus1, 1)),
        const SizedBox(width: AppSpacing.sm),
        Expanded(child: _stepperButton(AppStrings.dailyLogStepperPlus10, 10)),
      ],
    );
  }

  Widget _stepperButton(String label, int delta) {
    return OutlinedButton(
      onPressed: () => _stepMortality(delta),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(AppSpacing.targetMin),
        textStyle: AppTypography.action,
      ),
      child: Text(label),
    );
  }

  void _stepMortality(int delta) {
    final current = tryParsePersianInt(_mortalityController.text) ?? 0;
    var next = current + delta;
    if (next < 0) next = 0;
    _mortalityController.text = toPersianDigits('$next');
  }

  Future<void> _save() async {
    final mortality = tryParsePersianInt(_mortalityController.text);
    final feed = tryParsePersianDouble(_feedController.text);
    final water = tryParsePersianDouble(_waterController.text);
    final temperature = _temperatureController.text.trim().isEmpty
        ? null
        : tryParsePersianDouble(_temperatureController.text);
    final weightGain = _weightGainController.text.trim().isEmpty
        ? null
        : tryParsePersianDouble(_weightGainController.text);
    if (mortality == null || feed == null || water == null) {
      setState(() => _error = AppStrings.dailyLogInvalidValuesError);
      return;
    }

    setState(() => _busy = true);
    try {
      await widget.controller.saveDailyLog(
        currentLiveBirds: widget.currentLiveBirds,
        draft: DailyLogDraft(
          flockId: widget.flockId,
          date: widget.date,
          mortalityCount: mortality,
          feedKg: feedDisplayToKg(feed, widget.feedUnit),
          waterLiters: waterDisplayToLiters(water, widget.waterUnit),
          temperatureCelsius: temperature,
          liveWeightGainKg: weightGain,
        ),
      );
      if (mounted) {
        widget.onSaved?.call();
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        } else {
          // Unlike the pop branch above, the screen stays mounted here, so
          // `_busy` must be reset — otherwise the save button would stay
          // permanently disabled on a screen that's still meant to be used.
          setState(() {
            _error = null;
            _busy = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text(AppStrings.dailyLogSavedSnackbar)),
          );
        }
      }
    } on ArgumentError catch (error) {
      if (mounted) {
        setState(() {
          _error = error.message?.toString();
          _busy = false;
        });
      }
    }
  }
}
