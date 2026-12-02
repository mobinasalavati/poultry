import 'package:flutter/material.dart';

import '../../../app/app_strings.dart';
import '../../../app/design/tokens.dart';
import '../../../core/date/day_key.dart';
import '../../../core/format/persian_numerals.dart';
import '../domain/farm_models.dart';
import '../domain/farm_overview.dart';
import 'farm_labels.dart';

/// The current farm's name in the home app bar. With a single active farm it
/// is plain text; with two or more it opens a sheet to switch farm, add one
/// or go to farm management.
final class FarmSelectorButton extends StatelessWidget {
  const FarmSelectorButton({
    required this.current,
    required this.overviews,
    required this.onSelect,
    required this.onNewFarm,
    required this.onManage,
    super.key,
  });

  final Farm current;
  final Stream<List<FarmOverview>> overviews;
  final ValueChanged<FarmId> onSelect;
  final VoidCallback onNewFarm;
  final VoidCallback onManage;

  @override
  Widget build(BuildContext context) => StreamBuilder<List<FarmOverview>>(
    stream: overviews,
    builder: (context, snapshot) {
      final active = (snapshot.data ?? const <FarmOverview>[])
          .where((overview) => overview.farm.isActive)
          .toList();
      final name = Text(current.name, overflow: TextOverflow.ellipsis);
      if (active.length <= 1) return name;
      return InkWell(
        onTap: () => _open(context, active),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSpacing.targetMin),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(child: name),
              const SizedBox(width: AppSpacing.xs),
              const Icon(Icons.expand_more),
            ],
          ),
        ),
      );
    },
  );

  Future<void> _open(BuildContext context, List<FarmOverview> active) async {
    final action = await showModalBottomSheet<_SheetAction>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                AppStrings.farmSelectorTitle,
                style: AppTypography.title,
              ),
              const SizedBox(height: AppSpacing.md),
              for (final overview in active)
                ListTile(
                  minVerticalPadding: AppSpacing.md,
                  selected: overview.farm.id == current.id,
                  selectedColor: AppColors.pine,
                  title: Text(overview.farm.name, style: AppTypography.body),
                  subtitle: _Summary(overview: overview),
                  trailing: overview.farm.id == current.id
                      ? const Icon(Icons.check)
                      : null,
                  onTap: () => Navigator.pop(
                    sheetContext,
                    _SheetAction.select(overview.farm.id),
                  ),
                ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.add),
                title: const Text(AppStrings.farmNewAction),
                onTap: () =>
                    Navigator.pop(sheetContext, const _SheetAction.newFarm()),
              ),
              ListTile(
                leading: const Icon(Icons.settings_outlined),
                title: const Text(AppStrings.farmManageAction),
                onTap: () =>
                    Navigator.pop(sheetContext, const _SheetAction.manage()),
              ),
            ],
          ),
        ),
      ),
    );
    if (action == null) return;
    final id = action.farmId;
    if (id != null) {
      onSelect(id);
    } else if (action.isNew) {
      onNewFarm();
    } else {
      onManage();
    }
  }
}

final class _SheetAction {
  const _SheetAction.select(FarmId this.farmId) : isNew = false;
  const _SheetAction.newFarm() : farmId = null, isNew = true;
  const _SheetAction.manage() : farmId = null, isNew = false;

  final FarmId? farmId;
  final bool isNew;
}

final class _Summary extends StatelessWidget {
  const _Summary({required this.overview});

  final FarmOverview overview;

  @override
  Widget build(BuildContext context) {
    final flock = overview.activeFlock;
    final lines = <String>[farmKindLabel(overview.farm.kind)];
    if (flock == null) {
      lines.add(AppStrings.farmNoActiveFlock);
    } else {
      final day =
          utcDayKey(DateTime.now())
              .difference(utcDayKey(flock.arrivalDate))
              .inDays +
          1;
      final birds = overview.liveBirds ?? flock.initialBirds;
      lines
        ..add(flock.name)
        ..add(
          AppStrings.farmDayPrefix +
              toPersianDigits('$day') +
              AppStrings.farmSummarySeparator +
              toPersianDigits(groupThousands('$birds')) +
              AppStrings.farmLiveBirdsSuffix,
        );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final line in lines)
          Text(
            line,
            style: AppTypography.label.copyWith(color: AppColors.inkMuted),
          ),
      ],
    );
  }
}
