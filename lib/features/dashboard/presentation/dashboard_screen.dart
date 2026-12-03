import 'dart:async';

import 'package:flutter/material.dart';

import '../../../app/app_strings.dart';
import '../../../app/record_entry.dart';
import '../../../app/design/day_band.dart';
import '../../../app/design/empty_state.dart';
import '../../../app/design/jalali_date_picker.dart';
import '../../../app/design/metric_row.dart';
import '../../../app/design/money_value.dart';
import '../../../app/design/number_field.dart';
import '../../../app/design/section.dart';
import '../../../app/design/tokens.dart';
import '../../../core/date/day_key.dart';
import '../../../core/date/jalali_date_service.dart';
import '../../../core/format/persian_numerals.dart';
import '../../../core/money/money.dart';
import '../../../core/units/farm_units.dart';
import '../../authentication/application/auth_controller.dart';
import '../../backup/application/backup_controller.dart';
import '../../farms/application/farm_controller.dart';
import '../../farms/application/farm_selection_controller.dart';
import '../../farms/domain/farm_models.dart';
import '../../farms/domain/farm_overview.dart';
import '../../farms/presentation/farm_management_screen.dart';
import '../../farms/presentation/farm_selector.dart';
import '../../finance/application/counterparty_controller.dart';
import '../../finance/application/finance_controller.dart';
import '../../finance/application/settlement_controller.dart';
import '../../finance/presentation/counterparty_detail_screen.dart';
import '../../finance/presentation/counterparty_list_screen.dart';
import '../../finance/presentation/finance_screen.dart';
import '../../flocks/application/flock_controller.dart';
import '../../flocks/presentation/flock_create_screen.dart';
import '../../flocks/presentation/flock_closeout_screen.dart';
import '../../flocks/presentation/flock_history_screen.dart';
import '../../sales/application/sales_controller.dart';
import '../../sales/presentation/sales_screen.dart';
import '../../flocks/domain/flock_models.dart';
import '../../schedules/domain/schedule_models.dart';
import '../../schedules/presentation/schedules_screen.dart';
import '../../settings/presentation/settings_screen.dart';
import '../application/dashboard_controller.dart';

final class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    required this.controller,
    required this.backupController,
    required this.authController,
    required this.farmController,
    required this.selection,
    required this.farmId,
    required this.farmName,
    this.currencyUnit = CurrencyUnit.toman,
    this.feedUnit = FeedUnit.kilogram,
    this.waterUnit = WaterUnit.liter,
    this.biometricEnabled = false,
    this.onCurrencyChanged,
    this.onFeedUnitChanged,
    this.onWaterUnitChanged,
    this.onBiometricChanged,
    super.key,
  });

  final DashboardController controller;
  final BackupController backupController;
  final AuthController authController;
  final FarmController farmController;
  final FarmSelectionController selection;
  final FarmId farmId;
  final String farmName;
  final CurrencyUnit currencyUnit;
  final FeedUnit feedUnit;
  final WaterUnit waterUnit;
  final bool biometricEnabled;
  final Future<bool> Function(CurrencyUnit unit)? onCurrencyChanged;
  final Future<bool> Function(FeedUnit unit)? onFeedUnitChanged;
  final Future<bool> Function(WaterUnit unit)? onWaterUnitChanged;
  final Future<bool> Function(bool enabled)? onBiometricChanged;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

final class _DashboardScreenState extends State<DashboardScreen>
    with WidgetsBindingObserver {
  late Stream<DashboardState> _dashboardStream;
  late final Stream<List<FarmOverview>> _farmOverviews = widget.farmController
      .watchOverviews();
  final _dayChanges = StreamController<DateTime>.broadcast();
  Timer? _dayTimer;
  bool _openingEntry = false;

  /// Reminder ids with an `انجام شد` tap still in flight — disables that row's
  /// button so a double-tap can't fire `ScheduleController.complete` twice.
  final _completingIds = <ScheduleItemId>{};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _dashboardStream = widget.controller.watchDashboard(
      farmId: widget.farmId,
      dayChanges: _dayChanges.stream,
    );
    if (WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
      _armDayTimer();
    }
  }

  void _armDayTimer() {
    _dayTimer?.cancel();
    final now = DateTime.now().toUtc();
    final nextDay = DateTime.utc(now.year, now.month, now.day + 1);
    _dayTimer = Timer(nextDay.difference(now), () {
      _dayChanges.add(DateTime.now());
      _armDayTimer();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _dayTimer?.cancel();
    if (state == AppLifecycleState.resumed) {
      _dayChanges.add(DateTime.now());
      _armDayTimer();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _dayTimer?.cancel();
    _dayChanges.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: FarmSelectorButton(
          current: Farm(
            id: widget.farmId,
            name: widget.farmName,
            kind: FarmKind.unspecified,
            status: FarmStatus.active,
          ),
          overviews: _farmOverviews,
          onSelect: _selectFarm,
          onNewFarm: () => _openFarmManagement(startWithAdd: true),
          onManage: _openFarmManagement,
        ),
        actions: [
          IconButton(
            tooltip: AppStrings.dashboardCounterpartiesTooltip,
            icon: const Icon(Icons.groups_outlined),
            onPressed: _openCounterparties,
          ),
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
    final dayOfCycle =
        utcDayKey(DateTime.now())
            .difference(utcDayKey(flock.arrivalDate))
            .inDays +
        1;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DayBand(
            dayOfCycle: dayOfCycle,
            cycleLength: defaultBroilerCycleDays,
            farmName: widget.farmName,
            flockName: flock.name,
            loggedToday: state.loggedToday,
            onLogToday: _openDailyEntry,
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Section(
                  title: AppStrings.farmOverview,
                  children: [
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final columns =
                            constraints.maxWidth >= 280 &&
                                MediaQuery.textScalerOf(context).scale(14) <= 18
                            ? 2
                            : 1;
                        final width =
                            (constraints.maxWidth -
                                AppSpacing.lg * (columns - 1)) /
                            columns;
                        return Wrap(
                          spacing: AppSpacing.lg,
                          runSpacing: AppSpacing.lg,
                          children: [
                            SizedBox(
                              width: width,
                              child: MetricRow(
                                label: AppStrings.dashboardLiveBirdsLabel,
                                value: toPersianDigits(
                                  groupThousands(liveBirds.toString()),
                                ),
                              ),
                            ),
                            SizedBox(
                              width: width,
                              child: MetricRow(
                                label: AppStrings
                                    .dashboardCumulativeMortalityLabel,
                                value: toPersianDigits(
                                  groupThousands(
                                    cumulativeMortality.toString(),
                                  ),
                                ),
                                tone: cumulativeMortality > 0
                                    ? MetricTone.negative
                                    : MetricTone.neutral,
                              ),
                            ),
                            SizedBox(
                              width: constraints.maxWidth,
                              child: MetricRow(
                                label: AppStrings.dashboardFeedPerBirdLabel,
                                value: toPersianDigits(
                                  groupThousands(
                                    feedPerLiveBirdKg.toStringAsFixed(1),
                                  ),
                                ),
                                unit: AppStrings.dashboardFeedPerBirdUnitSuffix
                                    .trim(),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${AppStrings.dashboardInitialBirdsLabelPrefix}${toPersianDigits(groupThousands('${flock.initialBirds}'))}',
                            style: AppTypography.body.copyWith(
                              color: AppColors.inkMuted,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: AppStrings.dashboardEditInitialBirdsTooltip,
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () =>
                              _editInitialBirds(flock.id, flock.initialBirds),
                          constraints: const BoxConstraints(
                            minWidth: AppSpacing.targetMin,
                            minHeight: AppSpacing.targetMin,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${AppStrings.dashboardArrivalDateLabelPrefix}${formatJalali(flock.arrivalDate)}',
                            style: AppTypography.body.copyWith(
                              color: AppColors.inkMuted,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: AppStrings.dashboardEditArrivalDateTooltip,
                          icon: const Icon(Icons.edit_calendar_outlined),
                          onPressed: () =>
                              _pickArrivalDate(flock.id, flock.arrivalDate),
                          constraints: const BoxConstraints(
                            minWidth: AppSpacing.targetMin,
                            minHeight: AppSpacing.targetMin,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                  ],
                ),
                if (state.financeSummary != null)
                  Section(
                    title: AppStrings.dashboardFinanceSummarySectionTitle,
                    children: [
                      MoneyValue(
                        amount: state.financeSummary!.profit,
                        unit: widget.currencyUnit,
                        prefix: AppStrings.profitOrLossLabelPrefix(
                          state.financeSummary!.profit.value < 0,
                        ),
                        color: state.financeSummary!.profit.value >= 0
                            ? AppColors.pine
                            : AppColors.rust,
                      ),
                    ],
                  ),
                // Rendered for any active flock (not only when reminders exist)
                // so the "همه یادآوری‌ها" link — the app's one entry into
                // `SchedulesScreen`, where reminders are added — is always
                // reachable. The dashboard stays a summary: at most the first
                // three urgent items show inline.
                if (state.activeFlock != null)
                  Section(
                    title: AppStrings.dashboardRemindersSectionTitle,
                    children: [
                      if (state.urgentSchedules.isEmpty)
                        Text(
                          AppStrings.dashboardRemindersNoneMessage,
                          style: AppTypography.body.copyWith(
                            color: AppColors.inkMuted,
                          ),
                        )
                      else
                        for (final item in state.urgentSchedules.take(3))
                          _reminderRow(item),
                      if (widget.controller.scheduleController != null)
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: SizedBox(
                            height: AppSpacing.targetMin,
                            child: TextButton(
                              onPressed: () =>
                                  _openSchedules(state.activeFlock!.id),
                              child: const Text(
                                AppStrings.dashboardRemindersViewAllAction,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                Section(
                  title: AppStrings.dashboardOperationsSectionTitle,
                  children: [
                    _actionRow(
                      icon: Icons.edit_note,
                      label: AppStrings.dashboardLogTodayAction,
                      onTap: _openDailyEntry,
                    ),
                    _actionRow(
                      icon: Icons.payments_outlined,
                      label: AppStrings.dashboardFinanceAction,
                      onTap: () => _openFinance(flock),
                    ),
                    _actionRow(
                      icon: Icons.flag_outlined,
                      label: AppStrings.dashboardCloseCycleAction,
                      onTap: () => _openCloseout(flock),
                    ),
                    _actionRow(
                      icon: Icons.history,
                      label: AppStrings.dashboardFlockHistoryAction,
                      onTap: _openFlockHistory,
                    ),
                    _actionRow(
                      icon: Icons.add_circle_outline,
                      label: AppStrings.dashboardCreateNewFlockAction,
                      onTap: _openFlockCreation,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// A glove-friendly operation row using shared typography and spacing.
  Widget _actionRow({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool enabled = true,
  }) {
    final color = enabled ? AppColors.ink : AppColors.inkMuted;
    return SizedBox(
      height: AppSpacing.targetPrimary,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: enabled ? onTap : null,
          child: Row(
            children: [
              Icon(icon, color: color),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  label,
                  style: AppTypography.body.copyWith(color: color),
                ),
              ),
              if (enabled)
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
  /// dot so labels still align, then an inline `انجام شد` control that
  /// completes the reminder in place (only when a `ScheduleController` is
  /// wired — it is, in production).
  Widget _reminderRow(ScheduleItem item) {
    final overdue =
        item.status == ScheduleStatus.pending &&
        item.scheduledAt.isBefore(utcDayKey(DateTime.now()));
    final canComplete = widget.controller.scheduleController != null;
    final completing = _completingIds.contains(item.id);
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
          if (canComplete)
            SizedBox(
              height: AppSpacing.targetMin,
              child: TextButton(
                onPressed: completing ? null : () => _completeReminder(item),
                child: const Text(AppStrings.dashboardRemindersCompleteAction),
              ),
            ),
        ],
      ),
    );
  }

  /// Marks a reminder done from the dashboard. Guarded against a double-tap
  /// (the row's button is disabled while its id is in `_completingIds`); the
  /// dashboard stream re-emits the shortened list on its own, so no manual
  /// refresh is needed beyond the belt-and-suspenders `_refreshDashboard`.
  Future<void> _completeReminder(ScheduleItem item) async {
    final scheduleController = widget.controller.scheduleController;
    if (scheduleController == null || _completingIds.contains(item.id)) return;
    setState(() => _completingIds.add(item.id));
    try {
      await scheduleController.complete(item.id);
    } finally {
      if (mounted) {
        setState(() => _completingIds.remove(item.id));
        _refreshDashboard();
      }
    }
  }

  // A farmer installing the app mid-cycle needs to correct the flock's
  // arrival date away from "today" (the default at creation) to when the
  // chicks actually arrived — otherwise day-count/FCR/age-based metrics are
  // wrong for the rest of the cycle. Only the flock row is touched; any
  // reminders already generated from the old date are left as-is (plan
  // scope: fixing the date, not reshuffling schedules).
  Future<void> _pickArrivalDate(
    FlockId flockId,
    DateTime currentArrivalDate,
  ) async {
    final picked = await showJalaliDatePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDate: currentArrivalDate,
    );
    if (picked == null) return;
    try {
      await FlockController(widget.controller.flockRepository)
          .updateArrivalDate(flockId, picked);
    } catch (error) {
      _showEditError(error);
    }
    _refreshDashboard();
  }

  // Corrects a miscounted intake after the fact. `liveBirds`/FCR
  // calculations read `initialBirds` live off the flock record each time, so
  // a correction here flows through everywhere (dashboard, reports, flock
  // history) without further changes.
  Future<void> _editInitialBirds(
    FlockId flockId,
    int currentInitialBirds,
  ) async {
    final updated = await showDialog<int>(
      context: context,
      builder: (_) =>
          _EditInitialBirdsDialog(currentValue: currentInitialBirds),
    );
    if (updated == null) return;
    try {
      await FlockController(widget.controller.flockRepository)
          .updateInitialBirds(flockId, updated);
    } catch (error) {
      _showEditError(error);
    }
    _refreshDashboard();
  }

  /// A rejected correction (fewer birds than already sold or dead, an arrival
  /// date after the first record) explains itself instead of failing silently.
  void _showEditError(Object error) {
    if (!mounted) return;
    final message = switch (error) {
      StateError(:final message) => message,
      ArgumentError(:final message) when message != null => '$message',
      _ => AppStrings.dashboardEditFailed,
    };
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  /// The counterparty ledger is app-global, so it opens from the app bar even
  /// with no active flock.
  Future<void> _openCounterparties() async {
    final counterparties = CounterpartyController(
      widget.controller.counterpartyRepository,
    );
    final settlements = SettlementController(
      widget.controller.settlementRepository,
    );
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (listContext) => CounterpartyListScreen(
          controller: counterparties,
          currencyUnit: widget.currencyUnit,
          onOpen: (person) => Navigator.of(listContext).push<void>(
            MaterialPageRoute(
              builder: (_) => CounterpartyDetailScreen(
                counterparty: person,
                counterparties: counterparties,
                settlements: settlements,
                currencyUnit: widget.currencyUnit,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openSettings() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => SettingsScreen(
          farmName: widget.farmName,
          currencyUnit: widget.currencyUnit,
          feedUnit: widget.feedUnit,
          waterUnit: widget.waterUnit,
          biometricEnabled: widget.biometricEnabled,
          onCurrencyChanged: widget.onCurrencyChanged ?? (_) async => false,
          onFeedUnitChanged: widget.onFeedUnitChanged ?? (_) async => false,
          onWaterUnitChanged: widget.onWaterUnitChanged ?? (_) async => false,
          onBiometricChanged: widget.onBiometricChanged ?? (_) async => false,
          backupController: widget.backupController,
          authController: widget.authController,
          farmController: widget.farmController,
          selection: widget.selection,
        ),
      ),
    );
  }

  Future<void> _selectFarm(FarmId id) async {
    try {
      await widget.selection.select(id);
    } on StateError {
      // The farm was archived or deleted meanwhile; the selection already
      // fell back to another farm.
    }
  }

  Future<void> _openFarmManagement({bool startWithAdd = false}) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => FarmManagementScreen(
          controller: widget.farmController,
          selection: widget.selection,
          startWithAdd: startWithAdd,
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
          farmId: widget.farmId,
          contextLabel: AppStrings.farmContextLabel(widget.farmName),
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
          farmId: widget.farmId,
          currencyUnit: widget.currencyUnit,
          onOpenSales: _openSales,
          onOpenFinance: _openFinance,
        ),
      ),
    );
  }

  Future<void> _openCloseout(Flock flock) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => FlockCloseoutScreen(
          controller: FlockController(widget.controller.flockRepository),
          flock: flock,
          currencyUnit: widget.currencyUnit,
          onOpenSales: () => _openSales(flock),
        ),
      ),
    );
    _refreshDashboard();
  }

  Future<void> _openSales(Flock flock) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => SalesScreen(
          controller: SalesController(
            widget.controller.salesRepository,
            widget.controller.stockRepository,
          ),
          counterparties: CounterpartyController(
            widget.controller.counterpartyRepository,
          ),
          settlements: SettlementController(
            widget.controller.settlementRepository,
          ),
          flockId: flock.id,
          contextLabel: AppStrings.farmContextLabel(
            widget.farmName,
            flock.name,
          ),
          currencyUnit: widget.currencyUnit,
          initialBirds: flock.initialBirds,
          date: DateTime.now(),
        ),
      ),
    );
  }

  Future<void> _openDailyEntry() async {
    if (_openingEntry) return;
    _openingEntry = true;
    try {
      await openRecordEntry(
        context,
        kind: RecordEntryKind.dailyLog,
        farmId: widget.farmId,
        farmName: widget.farmName,
        controller: widget.controller,
        currencyUnit: widget.currencyUnit,
        feedUnit: widget.feedUnit,
        waterUnit: widget.waterUnit,
      );
    } finally {
      _openingEntry = false;
    }
  }

  Future<void> _openFinance(Flock flock) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => FinanceScreen(
          controller: FinanceController(widget.controller.financeRepository),
          counterparties: CounterpartyController(
            widget.controller.counterpartyRepository,
          ),
          settlements: SettlementController(
            widget.controller.settlementRepository,
          ),
          flockId: flock.id,
          date: DateTime.now(),
          currencyUnit: widget.currencyUnit,
          contextLabel: AppStrings.farmContextLabel(
            widget.farmName,
            flock.name,
          ),
        ),
      ),
    );
    _refreshDashboard();
  }

  Future<void> _openSchedules(FlockId flockId) async {
    final scheduleController = widget.controller.scheduleController;
    if (scheduleController == null) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) =>
            SchedulesScreen(controller: scheduleController, flockId: flockId),
      ),
    );
    _refreshDashboard();
  }

  // `watchDashboard()` composes all four underlying Drift streams — including
  // `watchActiveFor()`, so *which* flock is active is itself reactive — and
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

/// Prompts for a corrected initial bird count, prefilled with [currentValue].
/// Pops the parsed positive integer, or null if the farmer cancels.
final class _EditInitialBirdsDialog extends StatefulWidget {
  const _EditInitialBirdsDialog({required this.currentValue});

  final int currentValue;

  @override
  State<_EditInitialBirdsDialog> createState() =>
      _EditInitialBirdsDialogState();
}

final class _EditInitialBirdsDialogState
    extends State<_EditInitialBirdsDialog> {
  late final _controller = TextEditingController(
    text: toPersianDigits(groupThousands('${widget.currentValue}')),
  );
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text(AppStrings.dashboardEditInitialBirdsDialogTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          NumberField(
            label: AppStrings.flockCreateBirdsLabel,
            unit: AppStrings.flockCreateBirdsUnit,
            controller: _controller,
            groupThousands: true,
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: Text(
                _error!,
                style: AppTypography.body.copyWith(color: AppColors.rust),
              ),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(AppStrings.dashboardEditInitialBirdsCancelAction),
        ),
        TextButton(
          onPressed: _submit,
          child: const Text(AppStrings.dashboardEditInitialBirdsSaveAction),
        ),
      ],
    );
  }

  void _submit() {
    final value = tryParsePersianInt(_controller.text);
    if (value == null || value <= 0) {
      setState(() => _error = AppStrings.flockCreateInvalidBirdsError);
      return;
    }
    Navigator.of(context).pop(value);
  }
}
