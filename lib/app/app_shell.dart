import 'package:flutter/material.dart';

import '../core/money/money.dart';
import '../core/units/farm_units.dart';
import '../features/authentication/application/auth_controller.dart';
import '../features/backup/application/backup_controller.dart';
import '../features/dashboard/application/dashboard_controller.dart';
import '../features/dashboard/presentation/dashboard_screen.dart';
import '../features/reports/application/report_controller.dart';
import '../features/reports/presentation/reports_screen.dart';
import '../features/settings/application/settings_controller.dart';
import 'design/tokens.dart';

final class AppShell extends StatefulWidget {
  const AppShell({
    required this.dashboardController,
    required this.reportController,
    required this.settingsController,
    required this.backupController,
    required this.authController,
    this.farmName = 'مزرعه',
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
  final String farmName;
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

  @override
  void initState() {
    super.initState();
    _currencyUnit = widget.currencyUnit;
    _feedUnit = widget.feedUnit;
    _waterUnit = widget.waterUnit;
    _biometricEnabled = widget.biometricEnabled;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          DashboardScreen(
            controller: widget.dashboardController,
            backupController: widget.backupController,
            authController: widget.authController,
            farmName: widget.farmName,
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
              final ok = await widget.settingsController.updateBiometric(enabled);
              if (ok && mounted) setState(() => _biometricEnabled = enabled);
              return ok;
            },
          ),
          ReportsScreen(
            controller: widget.reportController,
            currencyUnit: _currencyUnit,
          ),
        ],
      ),
      // `NavigationBarThemeData` has no native "top border" property (see
      // the NOTE in app_theme.dart), so the plan's 1px top rule is expressed
      // here, on the widget that hosts the NavigationBar, instead.
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.rule, width: 1)),
        ),
        child: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: (index) {
            setState(() => _selectedIndex = index);
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.dashboard_outlined),
              selectedIcon: Icon(Icons.dashboard),
              label: 'داشبورد',
            ),
            NavigationDestination(
              icon: Icon(Icons.assessment_outlined),
              selectedIcon: Icon(Icons.assessment),
              label: 'گزارش‌ها',
            ),
          ],
        ),
      ),
    );
  }
}
