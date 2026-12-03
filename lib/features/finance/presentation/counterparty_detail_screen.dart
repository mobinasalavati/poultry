import 'package:flutter/material.dart';

import '../../../app/app_strings.dart';
import '../../../app/design/metric_row.dart';
import '../../../app/design/primary_action.dart';
import '../../../app/design/section.dart';
import '../../../app/design/tokens.dart';
import '../../../core/date/day_key.dart';
import '../../../core/date/jalali_date_service.dart';
import '../../../core/format/persian_numerals.dart';
import '../../../core/money/money.dart';
import '../../../core/money/money_format.dart';
import '../application/counterparty_controller.dart';
import '../application/settlement_controller.dart';
import '../domain/finance_models.dart';
import '../domain/settlement_invariants.dart';
import '../domain/settlement_models.dart';
import 'counterparty_edit_sheet.dart';
import 'settlement_screen.dart';

/// One counterparty: what they owe or are owed, the deals still open, the
/// settlement documents, and the actions that record a new one.
final class CounterpartyDetailScreen extends StatefulWidget {
  const CounterpartyDetailScreen({
    required this.counterparty,
    required this.counterparties,
    required this.settlements,
    required this.currencyUnit,
    super.key,
  });

  final Counterparty counterparty;
  final CounterpartyController counterparties;
  final SettlementController settlements;
  final CurrencyUnit currencyUnit;

  @override
  State<CounterpartyDetailScreen> createState() =>
      _CounterpartyDetailScreenState();
}

final class _CounterpartyDetailScreenState
    extends State<CounterpartyDetailScreen> {
  late final Stream<List<Counterparty>> _everyone = widget.counterparties
      .watchAll(includeArchived: true);
  late final Stream<List<CounterpartyBalance>> _balances = widget.counterparties
      .watchBalances();
  late final Stream<List<Settlement>> _documents = widget.settlements.watchFor(
    widget.counterparty.id,
  );
  List<OpenDeal>? _deals;
  bool _loadFailed = false;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  /// Open deals are queried, not streamed, so they are re-read after every
  /// save, edit or delete returns.
  Future<void> _reload() async {
    try {
      final id = widget.counterparty.id;
      final receivable = await widget.settlements.openDealsFor(
        id,
        SettlementDirection.receipt,
      );
      final payable = await widget.settlements.openDealsFor(
        id,
        SettlementDirection.payment,
      );
      if (mounted) {
        setState(() {
          _deals = [...receivable, ...payable];
          _loadFailed = false;
        });
      }
    } on Object {
      if (mounted) setState(() => _loadFailed = true);
    }
  }

  Future<void> _openSettlement(
    SettlementDirection direction, {
    Settlement? editing,
    required Counterparty person,
  }) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => SettlementScreen(
          controller: widget.settlements,
          counterparty: person,
          direction: direction,
          currencyUnit: widget.currencyUnit,
          editing: editing,
        ),
      ),
    );
    await _reload();
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<List<Counterparty>>(
    stream: _everyone,
    builder: (context, people) {
      final person = (people.data ?? const <Counterparty>[]).firstWhere(
        (candidate) => candidate.id == widget.counterparty.id,
        orElse: () => widget.counterparty,
      );
      return Scaffold(
        appBar: AppBar(title: Text(person.name)),
        body: SafeArea(
          child: StreamBuilder<List<CounterpartyBalance>>(
            stream: _balances,
            builder: (context, balances) {
              final row = (balances.data ?? const <CounterpartyBalance>[])
                  .where((b) => b.counterparty.id == person.id)
                  .firstOrNull;
              // A Column (not a lazy list): the sections below keep their
              // element, and so their stream subscriptions, when a button
              // above them appears or goes away.
              return SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.screenPadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _header(person, row),
                    if ((row?.receivable.value ?? 0) > 0) ...[
                      PrimaryAction(
                        label: AppStrings.settlementReceiptTitle,
                        icon: Icons.south_west,
                        onPressed: () => _openSettlement(
                          SettlementDirection.receipt,
                          person: person,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    if ((row?.payable.value ?? 0) > 0) ...[
                      PrimaryAction(
                        label: AppStrings.settlementPaymentTitle,
                        icon: Icons.north_east,
                        onPressed: () => _openSettlement(
                          SettlementDirection.payment,
                          person: person,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    const SizedBox(height: AppSpacing.sm),
                    _dealsSection(),
                    _documentsSection(person),
                  ],
                ),
              );
            },
          ),
        ),
      );
    },
  );

  Widget _header(Counterparty person, CounterpartyBalance? row) {
    MetricRow metric(String label, MoneyRial amount) => MetricRow(
      label: label,
      value: toPersianDigits(
        groupThousandsDigits(
          rialToDisplay(amount, widget.currencyUnit).abs().toString(),
        ),
      ),
      unit: currencyLabel(widget.currencyUnit),
    );
    return Section(
      title: person.name,
      children: [
        if (person.phone != null)
          Text(toPersianDigits(person.phone!), style: AppTypography.body),
        if (person.note != null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Text(
              person.note!,
              style: AppTypography.label.copyWith(color: AppColors.inkMuted),
            ),
          ),
        const SizedBox(height: AppSpacing.md),
        metric(
          AppStrings.counterpartyReceivableLabel,
          row?.receivable ?? const MoneyRial(0),
        ),
        const SizedBox(height: AppSpacing.md),
        metric(
          AppStrings.counterpartyPayableLabel,
          row?.payable ?? const MoneyRial(0),
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton(
            key: const Key('counterparty-edit'),
            onPressed: () => showCounterpartyEditSheet(
              context,
              controller: widget.counterparties,
              existing: person,
            ),
            child: const Text(AppStrings.counterpartyEditAction),
          ),
        ),
      ],
    );
  }

  Widget _dealsSection() {
    final deals = _deals;
    final today = calendarDay(DateTime.now());
    return Section(
      key: const ValueKey('open-deals'),
      title: AppStrings.counterpartyOpenDealsTitle,
      children: [
        if (_loadFailed)
          Text(
            AppStrings.settlementLoadError,
            style: AppTypography.body.copyWith(color: AppColors.rust),
          )
        else if (deals == null)
          const Center(child: CircularProgressIndicator())
        else if (deals.isEmpty)
          Text(
            AppStrings.counterpartyNoOpenDeals,
            style: AppTypography.body.copyWith(color: AppColors.inkMuted),
          )
        else
          for (final deal in deals) _dealRow(deal, today),
      ],
    );
  }

  Widget _dealRow(OpenDeal deal, DateTime today) {
    final due = deal.entry.dueDate;
    final overdue = due != null && dealDay(due).isBefore(today);
    final unit = widget.currencyUnit;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.rule)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Flexible(
                child: Text(
                  '${deal.entry.category} · ${deal.farmName} · '
                  '${deal.flockName}',
                  style: AppTypography.body,
                ),
              ),
              if (overdue) ...[
                const SizedBox(width: AppSpacing.sm),
                Text(
                  AppStrings.dealOverdueBadge,
                  style: AppTypography.label.copyWith(color: AppColors.rust),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${AppStrings.dealAmountLabel}'
            '${formatMoney(deal.entry.amount, unit)}',
            style: AppTypography.label.copyWith(color: AppColors.inkMuted),
          ),
          Text(
            '${AppStrings.dealRemainingLabel}'
            '${formatMoney(deal.remaining, unit)}',
            style: AppTypography.label.copyWith(color: AppColors.ink),
          ),
          if (due != null)
            Text(
              '${AppStrings.dealDueLabel}${formatJalali(due)}',
              style: AppTypography.label.copyWith(color: AppColors.inkMuted),
            ),
        ],
      ),
    );
  }

  Widget _documentsSection(Counterparty person) => Section(
    key: const ValueKey('documents'),
    title: AppStrings.counterpartySettlementsTitle,
    children: [
      StreamBuilder<List<Settlement>>(
        stream: _documents,
        builder: (context, snapshot) {
          final documents = snapshot.data ?? const <Settlement>[];
          if (documents.isEmpty) {
            return Text(
              AppStrings.counterpartyNoSettlements,
              style: AppTypography.body.copyWith(color: AppColors.inkMuted),
            );
          }
          return Column(
            children: [
              for (final document in documents)
                InkWell(
                  onTap: () => _openSettlement(
                    document.direction,
                    editing: document,
                    person: person,
                  ),
                  child: _documentRow(document),
                ),
            ],
          );
        },
      ),
    ],
  );

  Widget _documentRow(Settlement document) {
    final direction = document.direction == SettlementDirection.receipt
        ? AppStrings.settlementDirectionReceipt
        : AppStrings.settlementDirectionPayment;
    final method = switch (document.method) {
      SettlementMethod.cash => AppStrings.settlementMethodCash,
      SettlementMethod.transfer => AppStrings.settlementMethodTransfer,
      SettlementMethod.check => AppStrings.settlementMethodCheck,
      SettlementMethod.other => AppStrings.settlementMethodOther,
    };
    return Container(
      constraints: const BoxConstraints(minHeight: AppSpacing.targetMin),
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.rule)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$direction · $method', style: AppTypography.body),
          const SizedBox(height: AppSpacing.xs),
          Text(
            formatJalali(document.date),
            style: AppTypography.label.copyWith(color: AppColors.inkMuted),
          ),
          Text(
            formatMoney(document.amount, widget.currencyUnit),
            style: AppTypography.amount,
          ),
        ],
      ),
    );
  }
}
