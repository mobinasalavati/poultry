import 'package:flutter/material.dart';

import '../../../app/app_strings.dart';
import '../../../app/design/number_field.dart';
import '../../../app/design/primary_action.dart';
import '../../../app/design/tokens.dart';
import '../../../core/format/persian_numerals.dart';
import '../application/flock_controller.dart';
import '../domain/flock_models.dart';

/// Ends an active flock's cycle: collects sold-bird count (required) and
/// sold weight (optional, since a farmer who skips it silently loses FCR/
/// cost-per-kg — hence the inline hint below the fields), confirms with the
/// farmer (this is not reversible in the app), then calls
/// [FlockController.completeActiveFlock] and pops back to the history
/// screen on success.
final class FlockCloseoutScreen extends StatefulWidget {
  const FlockCloseoutScreen({
    required this.controller,
    required this.flock,
    required this.liveBirds,
    super.key,
  });

  final FlockController controller;
  final Flock flock;

  /// The flock's current live-bird count, threaded in from wherever this
  /// screen was pushed (the dashboard already computes it for its own
  /// display) — used both to show "پرندگان زنده" and to validate that
  /// [soldBirds] can't exceed it.
  final int liveBirds;

  @override
  State<FlockCloseoutScreen> createState() => _FlockCloseoutScreenState();
}

final class _FlockCloseoutScreenState extends State<FlockCloseoutScreen> {
  final _soldBirdsController = TextEditingController();
  final _soldKgController = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _soldBirdsController.dispose();
    _soldKgController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.flockCloseoutTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: [
          Text(
            '${AppStrings.flockCloseoutFlockLabelPrefix}${widget.flock.name}',
            style: AppTypography.body.copyWith(color: AppColors.ink),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            '${AppStrings.flockCloseoutLiveBirdsLabelPrefix}${toPersianDigits(groupThousands('${widget.liveBirds}'))}',
            style: AppTypography.body.copyWith(color: AppColors.inkMuted),
          ),
          const SizedBox(height: AppSpacing.lg),
          NumberField(
            label: AppStrings.flockCloseoutSoldBirdsLabel,
            unit: AppStrings.flockCloseoutSoldBirdsUnit,
            controller: _soldBirdsController,
            groupThousands: true,
          ),
          const SizedBox(height: AppSpacing.md),
          NumberField(
            label: AppStrings.flockCloseoutSoldKgLabel,
            unit: AppStrings.flockCloseoutSoldKgUnit,
            controller: _soldKgController,
            allowDecimal: true,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            AppStrings.flockCloseoutWeightHint,
            style: AppTypography.label.copyWith(color: AppColors.inkMuted),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.md),
              child: Text(
                _error!,
                style: AppTypography.body.copyWith(color: AppColors.rust),
              ),
            ),
          const SizedBox(height: AppSpacing.lg),
          PrimaryAction(
            label: AppStrings.flockHistoryCompleteFlockAction,
            icon: Icons.check_circle_outline,
            onPressed: _complete,
            busy: _busy,
          ),
        ],
      ),
    );
  }

  Future<void> _complete() async {
    final soldBirds = tryParsePersianInt(_soldBirdsController.text);
    final soldKgText = _soldKgController.text.trim();
    final soldKg = soldKgText.isEmpty
        ? null
        : tryParsePersianDouble(soldKgText);
    if (soldBirds == null || soldBirds < 0 || soldBirds > widget.liveBirds) {
      setState(() => _error = AppStrings.flockCloseoutInvalidSoldBirdsError);
      return;
    }
    if (soldKgText.isNotEmpty && soldKg == null) {
      setState(() => _error = AppStrings.flockCloseoutInvalidSoldKgError);
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(AppStrings.flockCloseoutConfirmTitle),
        content: Text(
          '${AppStrings.flockCloseoutConfirmMessagePrefix}${widget.flock.name}'
          '${AppStrings.flockCloseoutConfirmMessageMiddle}${toPersianDigits(groupThousands('$soldBirds'))}'
          '${AppStrings.flockCloseoutConfirmMessageSuffix}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text(AppStrings.flockCloseoutCancelAction),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(AppStrings.flockCloseoutConfirmAction),
          ),
        ],
      ),
    );
    if (!(confirmed ?? false)) return;

    setState(() => _busy = true);
    try {
      await widget.controller.completeActiveFlock(
        FlockCloseout(
          flockId: widget.flock.id,
          closedAt: DateTime.now(),
          soldBirds: soldBirds,
          soldKg: soldKg,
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
