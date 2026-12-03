import 'package:flutter/material.dart';

import '../../../app/app_strings.dart';
import '../../../app/design/money_value.dart';
import '../../../app/design/primary_action.dart';
import '../../../app/design/tokens.dart';
import '../../../core/format/persian_numerals.dart';
import '../../../core/money/money.dart';
import '../application/counterparty_controller.dart';
import '../domain/settlement_models.dart';
import 'counterparty_edit_sheet.dart';

/// Every counterparty with what they owe or are owed. A person with a zero
/// balance shows no balance line; unreviewed entries are outside every figure,
/// and a single line says how many there are.
final class CounterpartyListScreen extends StatefulWidget {
  const CounterpartyListScreen({
    required this.controller,
    required this.currencyUnit,
    required this.onOpen,
    super.key,
  });

  final CounterpartyController controller;
  final CurrencyUnit currencyUnit;
  final Future<void> Function(Counterparty) onOpen;

  @override
  State<CounterpartyListScreen> createState() => _CounterpartyListScreenState();
}

final class _CounterpartyListScreenState extends State<CounterpartyListScreen> {
  late final Stream<List<CounterpartyBalance>> _balances = widget.controller
      .watchBalances();
  late final Stream<int> _unreviewed = widget.controller
      .watchUnreviewedDealCount();
  late final Stream<List<Counterparty>> _everyone = widget.controller.watchAll(
    includeArchived: true,
  );
  bool _showArchived = false;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(AppStrings.counterpartyListTitle)),
    body: SafeArea(
      child: Column(
        children: [
          StreamBuilder<int>(
            stream: _unreviewed,
            builder: (context, snapshot) {
              final count = snapshot.data ?? 0;
              if (count <= 0) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.md,
                  AppSpacing.lg,
                  0,
                ),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    '${toPersianDigits('$count')}'
                    '${AppStrings.counterpartyUnreviewedNoteSuffix}',
                    style: AppTypography.label.copyWith(
                      color: AppColors.inkMuted,
                    ),
                  ),
                ),
              );
            },
          ),
          SwitchListTile(
            key: const Key('counterparty-show-archived'),
            title: const Text(
              AppStrings.counterpartyShowArchived,
              style: AppTypography.body,
            ),
            value: _showArchived,
            onChanged: (value) => setState(() => _showArchived = value),
          ),
          Expanded(
            child: StreamBuilder<List<CounterpartyBalance>>(
              stream: _balances,
              builder: (context, balances) => _showArchived
                  ? StreamBuilder<List<Counterparty>>(
                      stream: _everyone,
                      builder: (context, everyone) =>
                          _list(balances.data, everyone.data),
                    )
                  : _list(balances.data, null),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: PrimaryAction(
              key: const Key('counterparty-add'),
              label: AppStrings.counterpartyAddAction,
              icon: Icons.person_add_alt,
              onPressed: () => showCounterpartyEditSheet(
                context,
                controller: widget.controller,
              ),
            ),
          ),
        ],
      ),
    ),
  );

  /// The rows: every balance entry (active people, plus archived people that
  /// still have a balance, so a debt is never hidden) and, with the toggle,
  /// archived people with nothing owed.
  Widget _list(
    List<CounterpartyBalance>? balances,
    List<Counterparty>? everyone,
  ) {
    if (balances == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final rows = [...balances];
    if (everyone != null) {
      final listed = {for (final row in rows) row.counterparty.id};
      for (final person in everyone) {
        if (!listed.contains(person.id)) {
          rows.add(
            CounterpartyBalance(
              counterparty: person,
              receivable: const MoneyRial(0),
              payable: const MoneyRial(0),
            ),
          );
        }
      }
    }
    if (rows.isEmpty) {
      return const Center(
        child: Text(AppStrings.counterpartyEmpty, style: AppTypography.body),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      itemCount: rows.length,
      separatorBuilder: (_, _) =>
          const Divider(height: 1, color: AppColors.rule),
      itemBuilder: (context, index) => _row(rows[index]),
    );
  }

  Widget _row(CounterpartyBalance row) {
    final person = row.counterparty;
    return InkWell(
      onTap: () => widget.onOpen(person),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSpacing.targetMin),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(child: Text(person.name, style: AppTypography.body)),
                  if (person.archived) ...[
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      AppStrings.counterpartyArchivedBadge,
                      style: AppTypography.label.copyWith(
                        color: AppColors.inkMuted,
                      ),
                    ),
                  ],
                ],
              ),
              if (person.phone != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  toPersianDigits(person.phone!),
                  style: AppTypography.label.copyWith(
                    color: AppColors.inkMuted,
                  ),
                ),
              ],
              if (row.receivable.value > 0)
                _balanceLine(
                  AppStrings.counterpartyReceivableLabel,
                  row.receivable,
                ),
              if (row.payable.value > 0)
                _balanceLine(AppStrings.counterpartyPayableLabel, row.payable),
            ],
          ),
        ),
      ),
    );
  }

  Widget _balanceLine(String label, MoneyRial amount) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.xs),
    child: Row(
      children: [
        Text(
          label,
          style: AppTypography.label.copyWith(color: AppColors.inkMuted),
        ),
        const SizedBox(width: AppSpacing.sm),
        Flexible(
          child: MoneyValue(
            amount: amount,
            unit: widget.currencyUnit,
            style: AppTypography.amount,
          ),
        ),
      ],
    ),
  );
}
