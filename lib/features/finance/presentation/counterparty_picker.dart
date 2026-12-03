import 'package:flutter/material.dart';

import '../../../app/app_strings.dart';
import '../../../app/design/tokens.dart';
import '../application/counterparty_controller.dart';
import '../domain/settlement_models.dart';
import 'counterparty_edit_sheet.dart';

/// Lets the user pick one *active* counterparty, or create one on the spot.
/// Returns the chosen (or newly created) person; null when dismissed.
Future<Counterparty?> showCounterpartyPicker(
  BuildContext context, {
  required CounterpartyController controller,
  String? selectedId,
}) => showModalBottomSheet<Counterparty>(
  context: context,
  isScrollControlled: true,
  builder: (_) =>
      _CounterpartyPicker(controller: controller, selectedId: selectedId),
);

final class _CounterpartyPicker extends StatelessWidget {
  const _CounterpartyPicker({required this.controller, this.selectedId});

  final CounterpartyController controller;
  final String? selectedId;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.8,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Text(
              AppStrings.counterpartyPickerTitle,
              style: AppTypography.title,
            ),
          ),
          ListTile(
            key: const Key('picker-new'),
            minVerticalPadding: AppSpacing.md,
            leading: const Icon(Icons.person_add_alt, color: AppColors.pine),
            title: const Text(
              AppStrings.counterpartyAddAction,
              style: AppTypography.body,
            ),
            onTap: () => _create(context),
          ),
          Flexible(
            child: StreamBuilder<List<Counterparty>>(
              stream: controller.watchAll(),
              builder: (context, snapshot) {
                final people = snapshot.data ?? const <Counterparty>[];
                return ListView(
                  shrinkWrap: true,
                  children: [
                    for (final person in people)
                      ListTile(
                        minVerticalPadding: AppSpacing.md,
                        title: Text(person.name, style: AppTypography.body),
                        trailing: person.id == selectedId
                            ? const Icon(Icons.check, color: AppColors.pine)
                            : null,
                        onTap: () => Navigator.pop(context, person),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    ),
  );

  Future<void> _create(BuildContext context) async {
    final created = await showCounterpartyEditSheet(
      context,
      controller: controller,
    );
    if (created != null && context.mounted) Navigator.pop(context, created);
  }
}
