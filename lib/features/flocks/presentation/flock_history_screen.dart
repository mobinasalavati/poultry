import 'package:flutter/material.dart';

import '../../../app/app_strings.dart';
import '../../../app/design/empty_state.dart';
import '../../../app/design/ledger_row.dart';
import '../../../app/design/tokens.dart';
import '../../../core/format/persian_numerals.dart';
import '../data/flock_repository.dart';
import '../domain/flock_models.dart';

final class FlockHistoryScreen extends StatelessWidget {
  const FlockHistoryScreen({required this.repository, super.key});

  final FlockRepository repository;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.flockHistoryTitle)),
      body: FutureBuilder<List<Flock>>(
        future: repository.history(),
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
            itemBuilder: (context, index) {
              final flock = flocks[index];
              return LedgerRow(
                date: flock.arrivalDate,
                cells: [
                  flock.name,
                  '${toPersianDigits('${flock.initialBirds}')}${AppStrings.flockHistoryBirdsCountUnitSuffix}',
                  flock.status == FlockStatus.active
                      ? AppStrings.flockHistoryStatusActive
                      : AppStrings.flockHistoryStatusCompleted,
                ],
              );
            },
          );
        },
      ),
    );
  }
}
