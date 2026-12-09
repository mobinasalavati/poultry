import 'package:flutter/material.dart';

import '../core/money/money.dart';
import '../core/units/farm_units.dart';
import '../features/authentication/application/auth_controller.dart';
import '../features/backup/application/backup_controller.dart';
import '../features/farms/application/farm_controller.dart';
import '../features/farms/application/farm_selection_controller.dart';
import '../features/farms/domain/farm_models.dart';
import '../features/flocks/domain/flock_models.dart';
import '../features/dashboard/application/dashboard_controller.dart';
import '../features/dashboard/presentation/dashboard_screen.dart';
import '../features/farms/presentation/farm_management_screen.dart';
import '../features/reports/application/report_controller.dart';
import '../features/reports/presentation/reports_screen.dart';
import '../features/settings/application/settings_controller.dart';
import 'design/tokens.dart';
import 'app_strings.dart';
import 'record_entry.dart';

final class AppShell extends StatefulWidget {
  const AppShell({
    required this.dashboardController,
    required this.reportController,
    required this.settingsController,
    required this.backupController,
    required this.authController,
    required this.selection,
    required this.farmController,
    this.currencyUnit = CurrencyUnit.toman,
    this.feedUnit = FeedUnit.kilogram,
    this.waterUnit = WaterUnit.liter,
    this.biometricEnabled = false,
    super.key,
  });

  final DashboardController dashboardController;
  final ReportController reportController;
  final SettingsController settingsController;
  final BackupController backupController;
  final AuthController authController;

  /// Which farm the user is working in. Home and Reports are rebuilt (new
  /// state, new subscriptions) whenever it changes farm.
  final FarmSelectionController selection;
  final FarmController farmController;
  final CurrencyUnit currencyUnit;
  final FeedUnit feedUnit;
  final WaterUnit waterUnit;
  final bool biometricEnabled;

  @override
  State<AppShell> createState() => _AppShellState();
}

final class _AppShellState extends State<AppShell> {
  var _selectedIndex = 0;
  late CurrencyUnit _currencyUnit;
  late FeedUnit _feedUnit;
  late WaterUnit _waterUnit;
  late bool _biometricEnabled;
  late final Stream<Farm?> _farms;
  late final Stream<List<Farm>> _allFarms;

  @override
  void initState() {
    super.initState();
    _farms = widget.selection.watchCurrent();
    _allFarms = widget.farmController.watchAll();
    _currencyUnit = widget.currencyUnit;
    _feedUnit = widget.feedUnit;
    _waterUnit = widget.waterUnit;
    _biometricEnabled = widget.biometricEnabled;
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Farm?>(
      initialData: widget.selection.current,
      stream: _farms,
      builder: (context, snapshot) {
        final farm = snapshot.data;
        // No current farm means every farm is archived (the selection falls
        // back to the next active farm by itself otherwise).
        if (farm == null) {
          return FarmManagementScreen(
            controller: widget.farmController,
            selection: widget.selection,
            emptyState: true,
          );
        }
        return _scaffold(farm);
      },
    );
  }

  Widget _scaffold(Farm farm) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          DashboardScreen(
            key: ValueKey('home-${farm.id.value}'),
            controller: widget.dashboardController,
            backupController: widget.backupController,
            authController: widget.authController,
            farmController: widget.farmController,
            selection: widget.selection,
            farmId: farm.id,
            farmName: farm.name,
            currencyUnit: _currencyUnit,
            feedUnit: _feedUnit,
            waterUnit: _waterUnit,
            biometricEnabled: _biometricEnabled,
            onCurrencyChanged: (unit) async {
              final ok = await widget.settingsController.updateCurrency(unit);
              if (ok && mounted) setState(() => _currencyUnit = unit);
              return ok;
            },
            onFeedUnitChanged: (unit) async {
              final ok = await widget.settingsController.updateFeedUnit(unit);
              if (ok && mounted) setState(() => _feedUnit = unit);
              return ok;
            },
            onWaterUnitChanged: (unit) async {
              final ok = await widget.settingsController.updateWaterUnit(unit);
              if (ok && mounted) setState(() => _waterUnit = unit);
              return ok;
            },
            onBiometricChanged: (enabled) async {
              final ok = await widget.settingsController.updateBiometric(
                enabled,
              );
              if (ok && mounted) setState(() => _biometricEnabled = enabled);
              return ok;
            },
          ),
          ReportsScreen(
            key: ValueKey('reports-${farm.id.value}'),
            controller: widget.reportController,
            currencyUnit: _currencyUnit,
            farmId: farm.id,
            farmName: farm.name,
            farms: _allFarms,
            cyclesFor: _cyclesFor,
          ),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: FloatingActionButton(
        tooltip: AppStrings.record,
        onPressed: () => _openRecordPicker(farm),
        child: const Icon(Icons.add),
      ),
      bottomNavigationBar: BottomAppBar(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        color: AppColors.paperRaised,
        shape: const CircularNotchedRectangle(),
        notchMargin: AppSpacing.sm,
        child: Row(
          children: [
            Expanded(
              child: _destination(0, Icons.home_outlined, AppStrings.home),
            ),
            const SizedBox(width: AppSpacing.targetPrimary + AppSpacing.lg),
            Expanded(
              child: _destination(
                1,
                Icons.assessment_outlined,
                AppStrings.reportsTitle,
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool _openingEntry = false;

  /// A farm's cycles for the reports filter: its active flock, then its
  /// closed ones.
  Future<List<Flock>> _cyclesFor(FarmId farmId) async {
    final flocks = widget.reportController.flockRepository;
    final active = await flocks.activeFor(farmId);
    return [?active, ...await flocks.historyFor(farmId)];
  }

  Widget _destination(int index, IconData icon, String label) => TextButton(
    onPressed: () => setState(() => _selectedIndex = index),
    style: TextButton.styleFrom(
      foregroundColor: _selectedIndex == index
          ? AppColors.pine
          : AppColors.inkMuted,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: AppSpacing.xs,
      ),
      minimumSize: const Size(AppSpacing.targetMin, AppSpacing.targetMin),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon),
        const SizedBox(height: AppSpacing.xs),
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              softWrap: false,
              style: AppTypography.label,
            ),
          ),
        ),
      ],
    ),
  );

  Future<void> _openRecordPicker(Farm farm) async {
    if (_openingEntry) return;
    _openingEntry = true;
    try {
      final kind = await showRecordEntryPicker(context);
      if (kind == null || !mounted) return;
      await openRecordEntry(
        context,
        kind: kind,
        farmId: farm.id,
        farmName: farm.name,
        controller: widget.dashboardController,
        currencyUnit: _currencyUnit,
        feedUnit: _feedUnit,
        waterUnit: _waterUnit,
      );
    } finally {
      _openingEntry = false;
    }
  }
}
