import 'package:flutter/material.dart';

import '../../../app/app_strings.dart';
import '../../../core/date/jalali_date_service.dart';
import '../../../core/format/persian_numerals.dart';
import '../application/daily_log_controller.dart';
import '../domain/daily_log_models.dart';
import '../../flocks/domain/flock_models.dart';

final class DailyLogScreen extends StatefulWidget {
  const DailyLogScreen({
    required this.controller,
    required this.flockId,
    required this.currentLiveBirds,
    required this.date,
    this.onSaved,
    super.key,
  });

  final DailyLogController controller;
  final FlockId flockId;
  final int currentLiveBirds;
  final DateTime date;
  final VoidCallback? onSaved;

  @override
  State<DailyLogScreen> createState() => _DailyLogScreenState();
}

final class _DailyLogScreenState extends State<DailyLogScreen> {
  final _mortalityController = TextEditingController();
  final _feedController = TextEditingController();
  final _waterController = TextEditingController();
  final _temperatureController = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _mortalityController.dispose();
    _feedController.dispose();
    _waterController.dispose();
    _temperatureController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ثبت روزانه')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text('تاریخ: ${formatJalali(widget.date)}'),
          ),
          _numberField(_mortalityController, 'تلفات (قطعه)'),
          _numberField(_feedController, 'دان (کیلوگرم)'),
          _numberField(_waterController, 'آب (لیتر)'),
          _numberField(
            _temperatureController,
            'دمای سالن (درجه سانتی‌گراد)',
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          FilledButton(
            onPressed: _save,
            child: const Text(AppStrings.save),
          ),
        ],
      ),
    );
  }

  Widget _numberField(TextEditingController controller, String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(labelText: label),
      ),
    );
  }

  Future<void> _save() async {
    final mortality = tryParsePersianInt(_mortalityController.text);
    final feed = tryParsePersianDouble(_feedController.text);
    final water = tryParsePersianDouble(_waterController.text);
    final temperature = _temperatureController.text.trim().isEmpty
        ? null
        : tryParsePersianDouble(_temperatureController.text);
    if (mortality == null || feed == null || water == null) {
      setState(() => _error = 'مقادیر ثبت‌شده معتبر نیستند');
      return;
    }

    try {
      await widget.controller.saveDailyLog(
        currentLiveBirds: widget.currentLiveBirds,
        draft: DailyLogDraft(
          flockId: widget.flockId,
          date: widget.date,
          mortalityCount: mortality,
          feedKg: feed,
          waterLiters: water,
          temperatureCelsius: temperature,
        ),
      );
      if (mounted) {
        widget.onSaved?.call();
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        } else {
          setState(() => _error = null);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('ثبت شد')),
          );
        }
      }
    } on ArgumentError catch (error) {
      if (mounted) {
        setState(() => _error = error.message?.toString());
      }
    }
  }
}
