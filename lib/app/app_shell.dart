import 'package:flutter/material.dart';

import '../features/dashboard/application/dashboard_controller.dart';
import '../features/dashboard/presentation/dashboard_screen.dart';
import '../features/reports/application/report_controller.dart';
import '../features/reports/presentation/reports_screen.dart';

final class AppShell extends StatefulWidget {
  const AppShell({
    required this.dashboardController,
    required this.reportController,
    this.farmName = 'مزرعه',
    super.key,
  });

  final DashboardController dashboardController;
  final ReportController reportController;
  final String farmName;

  @override
  State<AppShell> createState() => _AppShellState();
}

final class _AppShellState extends State<AppShell> {
  var _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          DashboardScreen(
            controller: widget.dashboardController,
            farmName: widget.farmName,
          ),
          ReportsScreen(controller: widget.reportController),
        ],
      ),
      bottomNavigationBar: NavigationBar(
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
    );
  }
}
