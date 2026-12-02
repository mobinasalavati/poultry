import 'package:flutter/material.dart';

import '../../../app/app_strings.dart';
import '../../../app/design/jalali_date_picker.dart';
import '../../../app/design/number_field.dart';
import '../../../app/design/primary_action.dart';
import '../../../app/design/tokens.dart';
import '../../../core/date/jalali_date_service.dart';
import '../../../core/format/persian_numerals.dart';
import '../../farms/domain/farm_models.dart';
import '../application/flock_controller.dart';
import '../domain/flock_models.dart';

final class FlockCreateScreen extends StatefulWidget {
  const FlockCreateScreen({
    required this.controller,
    required this.farmId,
    this.contextLabel,
    super.key,
  });

  final FlockController controller;

  /// The farm the new flock belongs to.
  final FarmId farmId;

  /// The farm name, shown above the form.
  final String? contextLabel;

  @override
  State<FlockCreateScreen> createState() => _FlockCreateScreenState();
}

final class _FlockCreateScreenState extends State<FlockCreateScreen> {
  final _nameController = TextEditingController();
  final _birdsController = TextEditingController();
  DateTime _arrivalDate = DateTime.now();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _nameController.dispose();
    _birdsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.flockCreateTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: [
          if (widget.contextLabel != null) ...[
            Text(
              widget.contextLabel!,
              style: AppTypography.label.copyWith(color: AppColors.inkMuted),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(
              labelText: AppStrings.flockCreateNameLabel,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          NumberField(
            label: AppStrings.flockCreateBirdsLabel,
            unit: AppStrings.flockCreateBirdsUnit,
            controller: _birdsController,
            groupThousands: true,
          ),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton(
            onPressed: _pickArrivalDate,
            child: Text(
              '${AppStrings.flockCreateArrivalDateLabelPrefix}${formatJalali(_arrivalDate)}',
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: Text(
                _error!,
                style: AppTypography.body.copyWith(color: AppColors.rust),
              ),
            ),
          const SizedBox(height: AppSpacing.md),
          PrimaryAction(
            label: AppStrings.flockCreateTitle,
            icon: Icons.add,
            onPressed: _create,
            busy: _busy,
          ),
        ],
      ),
    );
  }

  Future<void> _pickArrivalDate() async {
    final picked = await showJalaliDatePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDate: _arrivalDate,
    );
    if (picked != null) setState(() => _arrivalDate = picked);
  }

  Future<void> _create() async {
    final initialBirds = tryParsePersianInt(_birdsController.text);
    if (initialBirds == null) {
      setState(() => _error = AppStrings.flockCreateInvalidBirdsError);
      return;
    }
    setState(() => _busy = true);
    try {
      await widget.controller.createActiveFlock(
        FlockDraft(
          farmId: widget.farmId,
          name: _nameController.text,
          initialBirds: initialBirds,
          arrivalDate: _arrivalDate,
        ),
      );
      if (mounted) Navigator.of(context).pop();
    } on ArgumentError catch (error) {
      if (mounted) {
        setState(() {
          _error = error.message?.toString();
          _busy = false;
        });
      }
    } on StateError catch (error) {
      if (mounted) {
        setState(() {
          _error = error.message;
          _busy = false;
        });
      }
    }
  }
}
