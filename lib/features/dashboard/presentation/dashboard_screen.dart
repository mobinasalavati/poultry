import 'package:flutter/material.dart';

import '../../daily_logs/presentation/daily_log_screen.dart';
import '../../finance/application/finance_controller.dart';
import '../../finance/presentation/finance_screen.dart';
import '../../flocks/application/flock_controller.dart';
import '../../flocks/presentation/flock_create_screen.dart';
import '../../flocks/presentation/flock_history_screen.dart';
import '../../flocks/domain/flock_models.dart';
import '../../settings/presentation/settings_screen.dart';
import '../../../core/format/persian_numerals.dart';
import '../../../core/money/money.dart';
import '../../../core/money/money_format.dart';
import '../application/dashboard_controller.dart';

final class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    required this.controller,
    this.farmName = 'مزرعه',
    this.currencyUnit = CurrencyUnit.toman,
    this.biometricEnabled = false,
    this.onCurrencyChanged,
    this.onBiometricChanged,
    super.key,
  });

  final DashboardController controller;
  final String farmName;
  final CurrencyUnit currencyUnit;
  final bool biometricEnabled;
  final Future<bool> Function(CurrencyUnit unit)? onCurrencyChanged;
  final Future<bool> Function(bool enabled)? onBiometricChanged;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

final class _DashboardScreenState extends State<DashboardScreen> {
  late Stream<DashboardState> _dashboardStream;

  @override
  void initState() {
    super.initState();
    _dashboardStream = widget.controller.watchDashboard();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('داشبورد'),
        actions: [
          IconButton(
            tooltip: 'حساب مزرعه',
            icon: const Icon(Icons.account_circle_outlined),
            onPressed: _openSettings,
          ),
        ],
      ),
      body: StreamBuilder<DashboardState>(
        stream: _dashboardStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('خطا در دریافت اطلاعات'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final state = snapshot.data!;
          if (state.activeFlock == null) {
            return _emptyState();
          }
          return _activeState(state);
        },
      ),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'هنوز گله‌ای ثبت نشده است',
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            const Text(
              'برای شروع، اولین گله خود را ثبت کنید.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _openFlockCreation,
              icon: const Icon(Icons.add),
              label: const Text('ایجاد اولین گله'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _activeState(DashboardState state) {
    final flock = state.activeFlock!;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _card(
          context,
          title: flock.name,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('پرندگان اولیه: ${toPersianDigits('${flock.initialBirds}')}'),
              const SizedBox(height: 4),
              Text('پرندگان زنده: ${toPersianDigits('${state.metrics?.liveBirds ?? flock.initialBirds}')}'),
              const SizedBox(height: 4),
              Text('تلفات: ${toPersianDigits('${state.metrics?.cumulativeMortality ?? 0}')}'),
            ],
          ),
        ),
        _card(
          context,
          title: 'عملیات سریع',
          child: Column(
            children: [
              _actionTile(
                icon: Icons.edit_note,
                title: 'ثبت روزانه',
                onTap: () => _openDailyLog(flock.id, state.metrics?.liveBirds ?? flock.initialBirds),
              ),
              _actionTile(
                icon: Icons.payments_outlined,
                title: 'مالی',
                onTap: () => _openFinance(flock.id),
              ),
              _actionTile(
                icon: Icons.history,
                title: 'تاریخچه گله‌ها',
                onTap: _openFlockHistory,
              ),
              _actionTile(
                icon: Icons.add_circle_outline,
                title: 'ایجاد گله جدید',
                onTap: _openFlockCreation,
              ),
            ],
          ),
        ),
        ...state.urgentSchedules.map(
          (item) => _card(
            context,
            title: 'یادآوری',
            child: Text(item.title),
          ),
        ),
        if (state.financeSummary != null)
          _card(
            context,
            title: 'خلاصه مالی',
            child: Text(
              'سود: ${formatMoney(state.financeSummary!.profit, widget.currencyUnit)}',
            ),
          ),
      ],
    );
  }

  Widget _actionTile({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      trailing: const Icon(Icons.chevron_left),
      onTap: onTap,
    );
  }

  Future<void> _openSettings() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => SettingsScreen(
          farmName: widget.farmName,
          currencyUnit: widget.currencyUnit,
          biometricEnabled: widget.biometricEnabled,
          onCurrencyChanged:
              widget.onCurrencyChanged ?? (_) async => false,
          onBiometricChanged:
              widget.onBiometricChanged ?? (_) async => false,
        ),
      ),
    );
  }

  Future<void> _openFlockCreation() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => FlockCreateScreen(
          controller: FlockController(widget.controller.flockRepository),
        ),
      ),
    );
    _refreshDashboard();
  }

  Future<void> _openFlockHistory() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => FlockHistoryScreen(
          repository: widget.controller.flockRepository,
        ),
      ),
    );
  }

  Future<void> _openDailyLog(FlockId flockId, int currentLiveBirds) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => DailyLogScreen(
          controller: widget.controller.dailyLogController,
          flockId: flockId,
          currentLiveBirds: currentLiveBirds,
          date: DateTime.now(),
          onSaved: _refreshDashboard,
        ),
      ),
    );
    _refreshDashboard();
  }

  Future<void> _openFinance(FlockId flockId) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => FinanceScreen(
          controller: FinanceController(widget.controller.financeRepository),
          flockId: flockId,
          date: DateTime.now(),
          currencyUnit: widget.currencyUnit,
        ),
      ),
    );
    _refreshDashboard();
  }

  // `watchDashboard()` now composes all three underlying Drift streams and
  // re-emits on every write, so the dashboard updates itself while it is on
  // screen — rebuilding the stream here is no longer required. The method and
  // its call sites are kept as a harmless belt-and-suspenders refresh when
  // returning from a sub-screen; a plain `setState` is enough.
  void _refreshDashboard() {
    if (mounted) {
      setState(() {});
    }
  }

  Widget _card(
    BuildContext context, {
    required String title,
    required Widget child,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            child,
          ],
        ),
      ),
    );
  }
}
