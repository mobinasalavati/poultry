import 'package:flutter/material.dart';

import '../../../app/app_strings.dart';
import '../../../app/design/day_band.dart';
import '../../../app/design/empty_state.dart';
import '../../../app/design/metric_row.dart';
import '../../../app/design/section.dart';
import '../../../app/design/tokens.dart';
import '../../../core/date/day_key.dart';
import '../../../core/format/persian_numerals.dart';
import '../../../core/money/money.dart';
import '../../../core/money/money_format.dart';
import '../../authentication/application/auth_controller.dart';
import '../../backup/application/backup_controller.dart';
import '../../daily_logs/presentation/daily_log_screen.dart';
import '../../finance/application/finance_controller.dart';
import '../../finance/presentation/finance_screen.dart';
import '../../flocks/application/flock_controller.dart';
import '../../flocks/presentation/flock_create_screen.dart';
import '../../flocks/presentation/flock_history_screen.dart';
import '../../flocks/domain/flock_models.dart';
import '../../schedules/domain/schedule_models.dart';
import '../../settings/presentation/settings_screen.dart';
import '../application/dashboard_controller.dart';

final class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    required this.controller,
    required this.backupController,
    required this.authController,
    this.farmName = AppStrings.dashboardDefaultFarmName,
    this.currencyUnit = CurrencyUnit.toman,
    this.biometricEnabled = false,
    this.onCurrencyChanged,
    this.onBiometricChanged,
    super.key,
  });

  final DashboardController controller;
  final BackupController backupController;
  final AuthController authController;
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
        title: const Text(AppStrings.dashboardTitle),
        actions: [
          IconButton(
            tooltip: AppStrings.dashboardAccountTooltip,
            icon: const Icon(Icons.account_circle_outlined),
            onPressed: _openSettings,
          ),
        ],
      ),
      body: StreamBuilder<DashboardState>(
        stream: _dashboardStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text(
                AppStrings.dashboardFetchError,
                style: AppTypography.body,
              ),
            );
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
    // `EmptyState.message` takes a single string, and the existing test
    // asserts the primary sentence as an exact `find.text(...)` match, so it
    // cannot be folded together with the secondary sentence into one Text
    // widget. The secondary sentence is kept as a separate caption below the
    // component instead of being dropped.
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            EmptyState(
              message: AppStrings.dashboardEmptyMessage,
              actionLabel: AppStrings.dashboardCreateFirstFlockAction,
              onAction: _openFlockCreation,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              AppStrings.dashboardEmptyHint,
              textAlign: TextAlign.center,
              style: AppTypography.label.copyWith(color: AppColors.inkMuted),
            ),
          ],
        ),
      ),
    );
  }

  Widget _activeState(DashboardState state) {
    final flock = state.activeFlock!;
    final liveBirds = state.metrics?.liveBirds ?? flock.initialBirds;
    final cumulativeMortality = state.metrics?.cumulativeMortality ?? 0;
    final feedPerLiveBirdKg = state.metrics?.feedPerLiveBirdKg ?? 0.0;
    final dayOfCycle = utcDayKey(DateTime.now())
            .difference(utcDayKey(flock.arrivalDate))
            .inDays +
        1;

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        DayBand(
          dayOfCycle: dayOfCycle,
          cycleLength: defaultBroilerCycleDays,
          // TODO: DashboardState (dashboard_controller.dart) doesn't yet
          // expose whether today's daily log already exists — it would need
          // a new field sourced from DailyLogRepository.forDate(flockId,
          // today), which is an application-layer change out of this
          // screen-rebuild's scope. Wire this to a real value once
          // DashboardController grows that signal.
          loggedToday: false,
          onLogToday: () => _openDailyLog(flock.id, liveBirds),
        ),
        Padding(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Section(
                title: flock.name,
                children: [
                  Text(
                    '${AppStrings.dashboardInitialBirdsLabelPrefix}${toPersianDigits('${flock.initialBirds}')}',
                    style: AppTypography.body.copyWith(color: AppColors.inkMuted),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  MetricRow(
                    label: AppStrings.dashboardLiveBirdsLabel,
                    value: toPersianDigits('$liveBirds'),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  MetricRow(
                    label: AppStrings.dashboardCumulativeMortalityLabel,
                    value: toPersianDigits('$cumulativeMortality'),
                    tone: cumulativeMortality > 0
                        ? MetricTone.negative
                        : MetricTone.neutral,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  MetricRow(
                    label: AppStrings.dashboardFeedPerBirdLabel,
                    value:
                        '${toPersianDigits(feedPerLiveBirdKg.toStringAsFixed(1))}${AppStrings.dashboardFeedPerBirdUnitSuffix}',
                  ),
                ],
              ),
              Section(
                title: AppStrings.dashboardOperationsSectionTitle,
                children: [
                  _actionRow(
                    icon: Icons.edit_note,
                    label: AppStrings.dashboardLogTodayAction,
                    onTap: () => _openDailyLog(flock.id, liveBirds),
                  ),
                  _actionRow(
                    icon: Icons.payments_outlined,
                    label: AppStrings.dashboardFinanceAction,
                    onTap: () => _openFinance(flock.id),
                  ),
                  _actionRow(
                    icon: Icons.history,
                    label: AppStrings.dashboardFlockHistoryAction,
                    onTap: () => _openFlockHistory(liveBirds),
                  ),
                  _actionRow(
                    icon: Icons.add_circle_outline,
                    label: AppStrings.dashboardCreateNewFlockAction,
                    onTap: _openFlockCreation,
                  ),
                ],
              ),
              if (state.urgentSchedules.isNotEmpty)
                Section(
                  title: AppStrings.dashboardRemindersSectionTitle,
                  children: [
                    for (final item in state.urgentSchedules) _reminderRow(item),
                  ],
                ),
              if (state.financeSummary != null)
                Section(
                  title: AppStrings.dashboardFinanceSummarySectionTitle,
                  children: [
                    Text(
                      '${AppStrings.dashboardProfitLabelPrefix}${formatMoney(state.financeSummary!.profit, widget.currencyUnit)}',
                      style: AppTypography.metric.copyWith(
                        color: state.financeSummary!.profit.value >= 0
                            ? AppColors.pine
                            : AppColors.rust,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }

  /// A 64dp tappable menu row for the "عملیات" section. Modelled after
  /// `DayBand`'s own `_LogTodayAction` idiom (`Material(type:
  /// transparency)` + `InkWell`) rather than a `ListTile` — `ListTile`
  /// brings its own Material spacing/typography defaults that aren't wired
  /// to this design system's tokens, whereas this gives full control over
  /// icon colour, label style, and the trailing directional affordance.
  Widget _actionRow({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      height: AppSpacing.targetPrimary,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          child: Row(
            children: [
              Icon(icon, color: AppColors.ink),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  label,
                  style: AppTypography.body.copyWith(color: AppColors.ink),
                ),
              ),
              const Icon(
                Icons.arrow_back,
                color: AppColors.inkMuted,
                size: AppSpacing.xl,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// One row inside "یادآوری‌ها": a rust dot when the item is overdue
  /// (pending and scheduled before today), otherwise an invisible spacer
  /// dot so labels still align.
  Widget _reminderRow(ScheduleItem item) {
    final overdue = item.status == ScheduleStatus.pending &&
        item.scheduledAt.isBefore(utcDayKey(DateTime.now()));
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          Container(
            width: AppSpacing.sm,
            height: AppSpacing.sm,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: overdue ? AppColors.rust : Colors.transparent,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              item.title,
              style: AppTypography.body.copyWith(color: AppColors.ink),
            ),
          ),
        ],
      ),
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
          backupController: widget.backupController,
          authController: widget.authController,
        ),
      ),
    );
  }

  Future<void> _openFlockCreation() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => FlockCreateScreen(
          controller: FlockController(
            widget.controller.flockRepository,
            scheduleController: widget.controller.scheduleController,
          ),
        ),
      ),
    );
    _refreshDashboard();
  }

  Future<void> _openFlockHistory(int currentLiveBirds) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => FlockHistoryScreen(
          repository: widget.controller.flockRepository,
          activeFlockLiveBirds: currentLiveBirds,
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

  // `watchDashboard()` composes all four underlying Drift streams — including
  // `watchActive()`, so *which* flock is active is itself reactive — and
  // re-emits on every write, so the dashboard updates itself while it is on
  // screen even across a completion or a new flock. Rebuilding the stream here
  // is not required. The method and its call sites are kept as a harmless
  // belt-and-suspenders refresh when returning from a sub-screen; a plain
  // `setState` is enough.
  void _refreshDashboard() {
    if (mounted) {
      setState(() {});
    }
  }
}
