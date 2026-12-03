import 'package:flutter/material.dart';

import '../../../app/app_strings.dart';
import '../../../app/design/number_field.dart';
import '../../../app/design/entry_header.dart';
import '../../../app/design/entry_footer.dart';
import '../../../app/design/section.dart';
import '../../../app/design/tokens.dart';
import '../../../core/date/jalali_date_service.dart';
import '../../../core/format/persian_numerals.dart';
import '../../../core/units/farm_units.dart';
import '../../flocks/domain/flock_models.dart';
import '../application/daily_log_controller.dart';
import '../domain/daily_log_models.dart';

final class DailyLogScreen extends StatefulWidget {
  const DailyLogScreen({
    required this.controller,
    required this.flockId,
    required this.currentLiveBirds,
    required this.date,
    this.contextLabel,
    this.feedUnit = FeedUnit.kilogram,
    this.waterUnit = WaterUnit.liter,
    this.onSaved,
    super.key,
  });
  final DailyLogController controller;
  final FlockId flockId;

  /// «farm · flock», shown in the header.
  final String? contextLabel;
  final int currentLiveBirds;
  final DateTime date;
  final FeedUnit feedUnit;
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
  bool _loading = true;
  bool _loaded = false;
  late int _currentLiveBirds = widget.currentLiveBirds;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final log = await widget.controller.loadForDate(
        widget.flockId,
        widget.date,
      );
      if (!mounted) return;
      if (log != null) {
        String number(num value) => toPersianDigits(
          value == value.roundToDouble()
              ? value.toInt().toString()
              : value.toString(),
        );
        _mortalityController.text = number(log.mortalityCount);
        _feedController.text = number(
          feedKgToDisplay(log.feedKg, widget.feedUnit),
        );
        _waterController.text = number(
          waterLitersToDisplay(log.waterLiters, widget.waterUnit),
        );
        _temperatureController.text = log.temperatureCelsius == null
            ? ''
            : number(log.temperatureCelsius!);
        _weightGainController.text = log.liveWeightGainKg == null
            ? ''
            : number(log.liveWeightGainKg!);
      }
      setState(() {
        _loading = false;
        _loaded = true;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _loaded = false;
          _error = AppStrings.dailyLogLoadError;
        });
      }
    }
  }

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
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(AppStrings.dailyLogTitle)),
    bottomNavigationBar: EntryFooter(
      onSave: _loaded ? _save : null,
      busy: _busy,
      error: _loaded ? _error : null,
    ),
    body: ListView(
      padding: const EdgeInsets.all(AppSpacing.screenPadding),
      children: [
        EntryHeader(
          title: AppStrings.dailyLogHeaderTitle,
          subtitle:
              AppStrings.dailyLogDateLabelPrefix + formatJalali(widget.date),
          icon: Icons.edit_note,
          contextLabel: widget.contextLabel,
        ),
        const SizedBox(height: AppSpacing.md),
        if (_loading) const LinearProgressIndicator(),
        if (!_loaded && _error != null)
          Text(
            _error!,
            style: AppTypography.body.copyWith(color: AppColors.rust),
          ),
        if (!_loading && !_loaded)
          TextButton(onPressed: _load, child: const Text(AppStrings.retry)),
        AbsorbPointer(
          absorbing: !_loaded || _busy,
          child: Column(
            children: [
              Section(
                title: AppStrings.dailyLogMainGroup,
                children: [
                  NumberField(
                    label: AppStrings.dailyLogMortalityLabel,
                    unit: AppStrings.dailyLogBirdsUnit,
                    controller: _mortalityController,
                    allowDecimal: false,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _mortalityStepper(),
                  const SizedBox(height: AppSpacing.lg),
                  NumberField(
                    label: AppStrings.dailyLogFeedLabel,
                    unit: feedUnitLabel(widget.feedUnit),
                    controller: _feedController,
                    allowDecimal: true,
                    helper: AppStrings.dailyLogFeedHelper,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  NumberField(
                    label: AppStrings.dailyLogWaterLabel,
                    unit: waterUnitLabel(widget.waterUnit),
                    controller: _waterController,
                    allowDecimal: true,
                  ),
                ],
              ),
              Section(
                title: AppStrings.dailyLogOptionalGroup,
                children: [
                  NumberField(
                    label: AppStrings.dailyLogTemperatureLabel,
                    unit: AppStrings.dailyLogTemperatureUnit,
                    controller: _temperatureController,
                    allowDecimal: true,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  NumberField(
                    label: AppStrings.dailyLogWeightGainLabel,
                    unit: AppStrings.dailyLogWeightGainUnit,
                    controller: _weightGainController,
                    allowDecimal: true,
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _mortalityStepper() => Row(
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

  Widget _stepperButton(String label, int delta) => OutlinedButton(
    onPressed: () {
      final value =
          (tryParsePersianInt(_mortalityController.text) ?? 0) + delta;
      _mortalityController.text = toPersianDigits(
        (value < 0 ? 0 : value).toString(),
      );
    },
    style: OutlinedButton.styleFrom(
      minimumSize: const Size(0, AppSpacing.targetMin),
      padding: EdgeInsets.zero,
      textStyle: AppTypography.action.copyWith(
        fontFamily: Theme.of(context).textTheme.labelLarge?.fontFamily,
      ),
      foregroundColor: AppColors.pine,
      backgroundColor: AppColors.mint,
      side: BorderSide.none,
    ),
    child: Text(label),
  );

  Future<void> _save() async {
    if (_busy || !_loaded) return;
    final mortality = tryParsePersianInt(_mortalityController.text);
    final feed = tryParsePersianDouble(_feedController.text);
    final water = tryParsePersianDouble(_waterController.text);
    final temperature = _temperatureController.text.trim().isEmpty
        ? null
        : tryParsePersianDouble(_temperatureController.text);
    final weightGain = _weightGainController.text.trim().isEmpty
        ? null
        : tryParsePersianDouble(_weightGainController.text);
    if (mortality == null ||
        feed == null ||
        water == null ||
        (_temperatureController.text.trim().isNotEmpty &&
            temperature == null) ||
        (_weightGainController.text.trim().isNotEmpty && weightGain == null)) {
      setState(() => _error = AppStrings.dailyLogInvalidValuesError);
      return;
    }
    setState(() => _busy = true);
    try {
      final previous = await widget.controller.loadForDate(
        widget.flockId,
        widget.date,
      );
      await widget.controller.saveDailyLog(
        currentLiveBirds: _currentLiveBirds,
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
      if (!mounted) return;
      _currentLiveBirds += (previous?.mortalityCount ?? 0) - mortality;
      widget.onSaved?.call();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(AppStrings.dailyLogSavedSnackbar)),
      );
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      } else {
        setState(() {
          _error = null;
          _busy = false;
        });
      }
    } on ArgumentError catch (error) {
      if (mounted) {
        setState(() {
          _error = error.message?.toString();
          _busy = false;
        });
      }
    } on StateError catch (error) {
      // e.g. a mortality count that would leave fewer than zero live birds.
      if (mounted) {
        setState(() {
          _error = error.message;
          _busy = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = AppStrings.dailyLogSaveError;
          _busy = false;
        });
      }
    }
  }
}
