import 'package:flutter/material.dart';

import '../../../app/app_strings.dart';
import '../../../app/design/farm_card.dart';
import '../../../app/design/primary_action.dart';
import '../../../app/design/tokens.dart';
import '../application/farm_controller.dart';
import '../application/farm_selection_controller.dart';
import '../domain/farm_models.dart';
import '../domain/farm_overview.dart';
import 'farm_labels.dart';

/// Every farm, archived ones included, with add / edit / archive /
/// reactivate / delete. Also the screen the app shows when no farm is active.
final class FarmManagementScreen extends StatefulWidget {
  const FarmManagementScreen({
    required this.controller,
    required this.selection,
    this.emptyState = false,
    this.startWithAdd = false,
    super.key,
  });

  final FarmController controller;
  final FarmSelectionController selection;

  /// True when every farm is archived: adds the explanatory line.
  final bool emptyState;

  /// Opens the add dialog as soon as the screen is shown.
  final bool startWithAdd;

  @override
  State<FarmManagementScreen> createState() => _FarmManagementScreenState();
}

final class _FarmManagementScreenState extends State<FarmManagementScreen> {
  late final Stream<List<FarmOverview>> _overviews = widget.controller
      .watchOverviews();
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    if (widget.startWithAdd) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _add();
      });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(AppStrings.farmsTitle)),
    body: StreamBuilder<List<FarmOverview>>(
      stream: _overviews,
      builder: (context, snapshot) {
        final overviews = snapshot.data ?? const <FarmOverview>[];
        return ListView(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          children: [
            if (widget.emptyState) ...[
              Text(
                AppStrings.farmAllArchivedMessage,
                style: AppTypography.body.copyWith(color: AppColors.ink),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            if (_error != null) ...[
              Text(
                _error!,
                style: AppTypography.body.copyWith(color: AppColors.rust),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            PrimaryAction(
              label: AppStrings.farmNewAction,
              icon: Icons.add,
              onPressed: _busy ? null : _add,
            ),
            const SizedBox(height: AppSpacing.lg),
            for (final overview in overviews) ...[
              _FarmRow(
                overview: overview,
                busy: _busy,
                onEdit: () => _edit(overview.farm),
                onArchive: () =>
                    _run(() => widget.controller.archive(overview.farm.id)),
                onReactivate: () =>
                    _run(() => widget.controller.reactivate(overview.farm.id)),
                onDelete: () => _confirmDelete(overview.farm),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
          ],
        );
      },
    ),
  );

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } on Object catch (error) {
      if (mounted) setState(() => _error = _messageOf(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _add() async {
    final created = await showDialog<Farm>(
      context: context,
      builder: (_) => _FarmFormDialog(
        title: AppStrings.farmNewAction,
        initialKind: FarmKind.owned,
        onSubmit: (name, kind) {
          // The kind is never guessed: a cleared choice is refused inline.
          if (kind == null) {
            throw ArgumentError(AppStrings.errorFarmKindRequired);
          }
          return widget.controller.create(FarmDraft(name: name, kind: kind));
        },
      ),
    );
    if (created == null) return;
    // Someone who just created a farm wants to work in it.
    try {
      await widget.selection.select(created.id);
    } on StateError {
      // The farm list stream reconciles the selection on its own.
    }
  }

  Future<void> _edit(Farm farm) => showDialog<Farm>(
    context: context,
    builder: (_) => _FarmFormDialog(
      title: AppStrings.farmEditTitle,
      initialName: farm.name,
      initialKind: farm.kind == FarmKind.unspecified ? null : farm.kind,
      onSubmit: (name, kind) async {
        // A null kind leaves the stored one alone, so a farm whose kind was
        // never set can still be renamed.
        await widget.controller.update(farm.id, name: name, kind: kind);
        return farm;
      },
    ),
  );

  Future<void> _confirmDelete(Farm farm) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(AppStrings.farmDeleteConfirmTitle),
        content: const Text(AppStrings.farmDeleteConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text(AppStrings.farmCancelAction),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(AppStrings.farmDeleteAction),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _run(() => widget.controller.delete(farm.id));
  }
}

/// The message a failed farm operation shows. The repository throws
/// `ArgumentError`/`StateError` whose message is already Persian.
String _messageOf(Object error) {
  final message = switch (error) {
    ArgumentError(:final message) => message?.toString(),
    StateError(:final message) => message,
    _ => null,
  };
  return message ?? AppStrings.dashboardFetchError;
}

final class _FarmRow extends StatelessWidget {
  const _FarmRow({
    required this.overview,
    required this.busy,
    required this.onEdit,
    required this.onArchive,
    required this.onReactivate,
    required this.onDelete,
  });

  final FarmOverview overview;
  final bool busy;
  final VoidCallback onEdit;
  final VoidCallback onArchive;
  final VoidCallback onReactivate;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final farm = overview.farm;
    final muted = AppTypography.label.copyWith(color: AppColors.inkMuted);
    return FarmCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(farm.name, style: AppTypography.title),
          const SizedBox(height: AppSpacing.xs),
          Text(farmKindLabel(farm.kind), style: muted),
          if (!farm.isActive) Text(farmStatusLabel(farm.status), style: muted),
          Wrap(
            spacing: AppSpacing.sm,
            children: [
              TextButton(
                onPressed: busy ? null : onEdit,
                child: const Text(AppStrings.farmEditAction),
              ),
              if (farm.isActive)
                TextButton(
                  onPressed: busy ? null : onArchive,
                  child: const Text(AppStrings.farmArchiveAction),
                )
              else
                TextButton(
                  onPressed: busy ? null : onReactivate,
                  child: const Text(AppStrings.farmReactivateAction),
                ),
              if (overview.flockCount == 0)
                TextButton(
                  onPressed: busy ? null : onDelete,
                  child: const Text(AppStrings.farmDeleteAction),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Name + kind form. Runs [onSubmit] itself so a refusal (duplicate name, …)
/// stays inline instead of closing the dialog.
final class _FarmFormDialog extends StatefulWidget {
  const _FarmFormDialog({
    required this.title,
    required this.onSubmit,
    this.initialName = '',
    this.initialKind,
  });

  final String title;
  final String initialName;
  final FarmKind? initialKind;
  final Future<Farm> Function(String name, FarmKind? kind) onSubmit;

  @override
  State<_FarmFormDialog> createState() => _FarmFormDialogState();
}

final class _FarmFormDialogState extends State<_FarmFormDialog> {
  late final _name = TextEditingController(text: widget.initialName);
  late FarmKind? _kind = widget.initialKind;
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _name,
            decoration: const InputDecoration(
              labelText: AppStrings.farmNameLabel,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          const Text(AppStrings.farmKindLabel, style: AppTypography.label),
          const SizedBox(height: AppSpacing.xs),
          SegmentedButton<FarmKind>(
            emptySelectionAllowed: true,
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(
                value: FarmKind.owned,
                label: Text(AppStrings.farmKindOwned),
              ),
              ButtonSegment(
                value: FarmKind.rented,
                label: Text(AppStrings.farmKindRented),
              ),
            ],
            selected: {?_kind},
            onSelectionChanged: (selection) =>
                setState(() => _kind = selection.firstOrNull),
          ),
          if (_error != null) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              _error!,
              style: AppTypography.body.copyWith(color: AppColors.rust),
            ),
          ],
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: _busy ? null : () => Navigator.pop(context),
        child: const Text(AppStrings.farmCancelAction),
      ),
      TextButton(
        onPressed: _busy ? null : _submit,
        child: const Text(AppStrings.farmSaveAction),
      ),
    ],
  );

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final farm = await widget.onSubmit(_name.text, _kind);
      if (mounted) Navigator.pop(context, farm);
    } on Object catch (error) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = _messageOf(error);
        });
      }
    }
  }
}
