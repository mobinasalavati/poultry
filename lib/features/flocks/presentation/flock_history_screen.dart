import 'package:flutter/material.dart';

import '../../../app/app_strings.dart';
import '../../../app/design/empty_state.dart';
import '../../../app/design/ledger_row.dart';
import '../../../app/design/tokens.dart';
import '../../../core/format/persian_numerals.dart';
import '../../../core/money/money.dart';
import '../application/flock_controller.dart';
import '../../farms/domain/farm_models.dart';
import '../data/flock_repository.dart';
import '../domain/flock_models.dart';
import 'flock_closeout_screen.dart';

final class FlockHistoryScreen extends StatefulWidget {
  const FlockHistoryScreen({
    required this.repository,
    required this.farmId,
    required this.onOpenSales,
    required this.onOpenFinance,
    this.currencyUnit = CurrencyUnit.toman,
    super.key,
  });

  final FlockRepository repository;
  final FarmId farmId;
  final CurrencyUnit currencyUnit;

  /// Opens the sales screen of [Flock]: from the close-out screen while birds
  /// remain on the farm, and from a completed row so a wrong sale can still be
  /// corrected after the cycle is closed.
  final Future<void> Function(Flock flock) onOpenSales;

  /// Opens the finance screen of [Flock] from a completed row, so a deal's
  /// settlement status can still be decided after the cycle is closed.
  final Future<void> Function(Flock flock) onOpenFinance;

  @override
  State<FlockHistoryScreen> createState() => _FlockHistoryScreenState();
}

final class _FlockHistoryScreenState extends State<FlockHistoryScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.flockHistoryTitle)),
      body: FutureBuilder<List<Flock>>(
        // Re-runs on every rebuild of this screen (a known, deliberately
        // untouched smell — see the plan) — which is exactly what makes
        // `setState` in `_openCloseout` below serve as a post-completion
        // refresh, now that this widget is a State instead of stateless.
        future: widget.repository.historyFor(widget.farmId),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text(
                AppStrings.flockHistoryFetchError,
                style: AppTypography.body,
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final flocks = snapshot.data!;
          if (flocks.isEmpty) {
            // This is a read-only history view (pushed from the dashboard,
            // which already owns flock creation) with no repository call of
            // its own to offer as a "real" action here — see task-6 brief.
            // The in-scope action is simply returning to the dashboard.
            return Center(
              child: EmptyState(
                message: AppStrings.flockHistoryEmptyMessage,
                actionLabel: AppStrings.flockHistoryBackAction,
                icon: Icons.arrow_back,
                onAction: () => Navigator.of(context).pop(),
              ),
            );
          }
          // A flat list of ledger rows — there's only one grouping here (all
          // flocks), so a `Section` wrapper would add a redundant title with
          // nothing to distinguish it from the AppBar's own title.
          return ListView.builder(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            itemCount: flocks.length,
            itemBuilder: (context, index) => _flockRow(flocks[index]),
          );
        },
      ),
    );
  }

  /// Wraps the plain [LedgerRow] externally with a trailing action/summary,
  /// the same external-wrap pattern plan 012 used for the finance screen's
  /// delete button — no `LedgerRow` API change needed, its 3 cells stay
  /// exactly as they are for every row.
  Widget _flockRow(Flock flock) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        children: [
          Expanded(
            child: LedgerRow(
              date: flock.arrivalDate,
              cells: [
                flock.name,
                '${toPersianDigits(groupThousands('${flock.initialBirds}'))}${AppStrings.flockHistoryBirdsCountUnitSuffix}',
                flock.status == FlockStatus.active
                    ? AppStrings.flockHistoryStatusActive
                    : AppStrings.flockHistoryStatusCompleted,
              ],
            ),
          ),
          flock.status == FlockStatus.active
              ? _completeAction(flock)
              : _completedTrailing(flock),
        ],
      ),
    );
  }

  Widget _completeAction(Flock flock) {
    return TextButton(
      onPressed: () => _openCloseout(flock),
      style: TextButton.styleFrom(
        minimumSize: const Size(0, AppSpacing.targetMin),
      ),
      child: const Text(AppStrings.flockHistoryCompleteFlockAction),
    );
  }

  Widget _completedTrailing(Flock flock) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _closeoutSummary(flock),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextButton(
              onPressed: () => widget.onOpenSales(flock),
              style: TextButton.styleFrom(
                minimumSize: const Size(0, AppSpacing.targetMin),
              ),
              child: const Text(AppStrings.flockHistorySalesAction),
            ),
            TextButton(
              onPressed: () => widget.onOpenFinance(flock),
              style: TextButton.styleFrom(
                minimumSize: const Size(0, AppSpacing.targetMin),
              ),
              child: const Text(AppStrings.flockHistoryFinanceAction),
            ),
          ],
        ),
      ],
    );
  }

  /// Nested per-row [FutureBuilder]: extends the same existing "query
  /// inside build" pattern the plan explicitly says to leave alone (see
  /// `future: widget.repository.historyFor(...)` above) — not a new smell, the
  /// same one, now also reading each completed flock's closeout record.
  Widget _closeoutSummary(Flock flock) {
    return SizedBox(
      height: AppSpacing.targetMin,
      child: FutureBuilder<FlockCloseout?>(
        future: widget.repository.closeoutFor(flock.id),
        builder: (context, snapshot) {
          final closeout = snapshot.data;
          if (closeout == null) return const SizedBox.shrink();
          final soldKg = closeout.soldKg;
          final soldKgText = soldKg == null
              ? ''
              : '${AppStrings.flockHistorySummarySeparator}'
                    '${toPersianDigits(groupThousands(soldKg.toStringAsFixed(1)))}'
                    '${AppStrings.flockHistorySoldKgUnitSuffix}';
          return Center(
            child: Text(
              '${toPersianDigits(groupThousands('${closeout.soldBirds}'))}'
              '${AppStrings.flockHistoryBirdsCountUnitSuffix}'
              '$soldKgText',
              textAlign: TextAlign.center,
              style: AppTypography.label.copyWith(color: AppColors.inkMuted),
            ),
          );
        },
      ),
    );
  }

  Future<void> _openCloseout(Flock flock) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => FlockCloseoutScreen(
          controller: FlockController(widget.repository),
          flock: flock,
          currencyUnit: widget.currencyUnit,
          onOpenSales: () => widget.onOpenSales(flock),
        ),
      ),
    );
    // Refresh regardless of whether the closeout actually completed — the
    // existing `history()`-called-fresh-in-`build()` pattern (left alone
    // per the plan) does the rest once this triggers a rebuild.
    if (mounted) setState(() {});
  }
}
