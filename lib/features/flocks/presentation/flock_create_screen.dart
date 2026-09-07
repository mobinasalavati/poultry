import 'package:flutter/material.dart';

import '../../../app/app_strings.dart';
import '../../../app/design/number_field.dart';
import '../../../app/design/primary_action.dart';
import '../../../app/design/tokens.dart';
import '../../../core/format/persian_numerals.dart';
import '../application/flock_controller.dart';
import '../domain/flock_models.dart';

final class FlockCreateScreen extends StatefulWidget {
  const FlockCreateScreen({required this.controller, super.key});

  final FlockController controller;

  @override
  State<FlockCreateScreen> createState() => _FlockCreateScreenState();
}

final class _FlockCreateScreenState extends State<FlockCreateScreen> {
  final _nameController = TextEditingController();
  final _birdsController = TextEditingController();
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
          name: _nameController.text,
          initialBirds: initialBirds,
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
