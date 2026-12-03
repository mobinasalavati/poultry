import 'package:flutter/material.dart';

import '../../../app/app_strings.dart';
import '../../../app/design/primary_action.dart';
import '../../../app/design/tokens.dart';
import '../application/counterparty_controller.dart';
import '../domain/settlement_models.dart';

/// Adds a counterparty, or edits [existing] (and archives / restores it).
/// Returns the saved person, or null when the sheet is dismissed.
Future<Counterparty?> showCounterpartyEditSheet(
  BuildContext context, {
  required CounterpartyController controller,
  Counterparty? existing,
}) => showModalBottomSheet<Counterparty>(
  context: context,
  isScrollControlled: true,
  builder: (_) =>
      _CounterpartyEditSheet(controller: controller, existing: existing),
);

final class _CounterpartyEditSheet extends StatefulWidget {
  const _CounterpartyEditSheet({required this.controller, this.existing});

  final CounterpartyController controller;
  final Counterparty? existing;

  @override
  State<_CounterpartyEditSheet> createState() => _CounterpartyEditSheetState();
}

final class _CounterpartyEditSheetState extends State<_CounterpartyEditSheet> {
  late final _name = TextEditingController(text: widget.existing?.name);
  late final _phone = TextEditingController(text: widget.existing?.phone);
  late final _note = TextEditingController(text: widget.existing?.note);
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final existing = widget.existing;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.only(
          left: AppSpacing.lg,
          right: AppSpacing.lg,
          top: AppSpacing.lg,
          bottom: MediaQuery.viewInsetsOf(context).bottom + AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              existing == null
                  ? AppStrings.counterpartyAddAction
                  : AppStrings.counterpartyEditTitle,
              style: AppTypography.title,
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              key: const Key('counterparty-name-field'),
              controller: _name,
              decoration: const InputDecoration(
                labelText: AppStrings.counterpartyNameLabel,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              key: const Key('counterparty-phone-field'),
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: AppStrings.counterpartyPhoneLabel,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              key: const Key('counterparty-note-field'),
              controller: _note,
              decoration: const InputDecoration(
                labelText: AppStrings.counterpartyNoteLabel,
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: AppSpacing.md),
              Text(
                _error!,
                style: AppTypography.body.copyWith(color: AppColors.rust),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            PrimaryAction(
              key: const Key('counterparty-save'),
              label: AppStrings.counterpartySaveAction,
              icon: Icons.check,
              busy: _busy,
              onPressed: _save,
            ),
            if (existing != null) ...[
              const SizedBox(height: AppSpacing.sm),
              TextButton(
                key: const Key('counterparty-archive'),
                onPressed: _busy ? null : () => _setArchived(existing),
                child: Text(
                  existing.archived
                      ? AppStrings.counterpartyUnarchiveAction
                      : AppStrings.counterpartyArchiveAction,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  CounterpartyDraft get _draft =>
      CounterpartyDraft(name: _name.text, phone: _phone.text, note: _note.text);

  Future<void> _save() async {
    await _run(() async {
      final existing = widget.existing;
      if (existing == null) return widget.controller.create(_draft);
      await widget.controller.update(existing.id, _draft);
      final name = _name.text.trim();
      return Counterparty(
        id: existing.id,
        name: name,
        phone: _blankToNull(_phone.text),
        note: _blankToNull(_note.text),
        archived: existing.archived,
      );
    });
  }

  Future<void> _setArchived(Counterparty existing) => _run(() async {
    await widget.controller.setArchived(existing.id, !existing.archived);
    return Counterparty(
      id: existing.id,
      name: existing.name,
      phone: existing.phone,
      note: existing.note,
      archived: !existing.archived,
    );
  });

  Future<void> _run(Future<Counterparty> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final saved = await action();
      if (mounted) Navigator.pop(context, saved);
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error =
            switch (error) {
              ArgumentError(:final message) => message?.toString(),
              StateError(:final message) => message,
              _ => null,
            } ??
            AppStrings.dashboardFetchError;
      });
    }
  }

  String? _blankToNull(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
