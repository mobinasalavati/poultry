import 'package:flutter/material.dart';

import '../../../app/app_strings.dart';
import '../../../app/design/empty_state.dart';
import '../../../app/design/primary_action.dart';
import '../../../app/design/section.dart';
import '../../../app/design/tokens.dart';
import '../../../core/date/jalali_date_service.dart';
import '../../../core/notifications/notification_permissions.dart';
import '../../flocks/domain/flock_models.dart';
import '../application/schedule_controller.dart';
import '../domain/schedule_generator.dart';
import '../domain/schedule_models.dart';

/// A `Navigator.push`ed screen (not an `AppShell` tab) listing the active
/// flock's pending reminders. Overdue items sort first and carry a rust
/// marker; each row has visible `انجام شد` / `لغو` buttons (no swipe, no
/// long-press). `لغو` confirms via an `AlertDialog` first. A persistent
/// banner appears when OS notification permission is denied — reminders
/// still show in-app, just not as system notifications.
final class SchedulesScreen extends StatefulWidget {
  const SchedulesScreen({
    required this.controller,
    required this.flockId,
    this.checkNotificationPermission = requestNotificationPermission,
    super.key,
  });

  final ScheduleController controller;
  final FlockId flockId;

  /// Resolves whether OS notification permission is granted. Defaults to the
  /// real platform query (never throws — `false` off-Android). Injectable so
  /// widget tests can supply a plain `Future` instead of touching the
  /// notification plugin's platform channel.
  final Future<bool> Function() checkNotificationPermission;

  @override
  State<SchedulesScreen> createState() => _SchedulesScreenState();
}

final class _SchedulesScreenState extends State<SchedulesScreen> {
  late final Stream<List<ScheduleItem>> _schedulesStream;
  final _busyIds = <ScheduleItemId>{};
  bool _notificationsDenied = false;

  @override
  void initState() {
    super.initState();
    _schedulesStream = widget.controller.watchActive(widget.flockId);
    _checkNotificationPermission();
  }

  Future<void> _checkNotificationPermission() async {
    // Never throws — resolves to `false` when the platform channel is
    // unavailable (non-Android, or under `flutter test`).
    final granted = await widget.checkNotificationPermission();
    if (mounted) setState(() => _notificationsDenied = !granted);
  }

  /// Stable-partitions overdue items to the front. `watchActive` already
  /// returns pending-only, ascending by `scheduledAt`, so each partition
  /// keeps that order.
  List<ScheduleItem> _ordered(List<ScheduleItem> items) {
    final now = DateTime.now();
    final overdue = <ScheduleItem>[];
    final upcoming = <ScheduleItem>[];
    for (final item in items) {
      (isOverdue(item, now) ? overdue : upcoming).add(item);
    }
    return [...overdue, ...upcoming];
  }

  Future<void> _openAddSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
        ),
        child: _AddReminderForm(
          controller: widget.controller,
          flockId: widget.flockId,
        ),
      ),
    );
  }

  Future<void> _complete(ScheduleItem item) async {
    if (_busyIds.contains(item.id)) return;
    setState(() => _busyIds.add(item.id));
    try {
      await widget.controller.complete(item.id);
    } finally {
      if (mounted) setState(() => _busyIds.remove(item.id));
    }
  }

  Future<void> _confirmCancel(ScheduleItem item) async {
    if (_busyIds.contains(item.id)) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(AppStrings.schedulesCancelConfirmTitle),
        content: Text(
          '${AppStrings.schedulesCancelConfirmMessagePrefix}${item.title}'
          '${AppStrings.schedulesCancelConfirmMessageSuffix}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text(AppStrings.schedulesCancelDismissAction),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(AppStrings.schedulesCancelConfirmAction),
          ),
        ],
      ),
    );
    if (!(confirmed ?? false) || !mounted) return;
    setState(() => _busyIds.add(item.id));
    try {
      await widget.controller.cancel(item.id);
    } finally {
      if (mounted) setState(() => _busyIds.remove(item.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.schedulesTitle)),
      body: Column(
        children: [
          if (_notificationsDenied) _permissionBanner(),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.screenPadding),
              children: [
                StreamBuilder<List<ScheduleItem>>(
                  stream: _schedulesStream,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Text(
                        AppStrings.schedulesFetchError,
                        style: AppTypography.body
                            .copyWith(color: AppColors.rust),
                      );
                    }
                    if (snapshot.connectionState == ConnectionState.waiting &&
                        !snapshot.hasData) {
                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.all(AppSpacing.xl),
                          child: CircularProgressIndicator(),
                        ),
                      );
                    }
                    final items =
                        _ordered(snapshot.data ?? const <ScheduleItem>[]);
                    if (items.isEmpty) {
                      return EmptyState(
                        message: AppStrings.schedulesEmptyMessage,
                        actionLabel: AppStrings.schedulesAddAction,
                        onAction: _openAddSheet,
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        PrimaryAction(
                          label: AppStrings.schedulesAddAction,
                          icon: Icons.add,
                          onPressed: _openAddSheet,
                        ),
                        const SizedBox(height: AppSpacing.xl),
                        Section(
                          title: AppStrings.schedulesListSectionTitle,
                          children: [
                            for (var i = 0; i < items.length; i++) ...[
                              if (i > 0)
                                const Divider(
                                  height: AppSpacing.lg,
                                  color: AppColors.rule,
                                ),
                              _scheduleRow(items[i]),
                            ],
                          ],
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _permissionBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: const BoxDecoration(
        color: AppColors.paperRaised,
        border: Border(bottom: BorderSide(color: AppColors.rule)),
      ),
      child: Row(
        children: [
          const Icon(Icons.notifications_off_outlined, color: AppColors.rust),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              AppStrings.schedulesNotificationsDeniedBanner,
              style: AppTypography.label.copyWith(color: AppColors.inkMuted),
            ),
          ),
        ],
      ),
    );
  }

  /// One reminder row: a rust dot when overdue (else a same-size invisible
  /// spacer so labels still align — mirrors `dashboard_screen`'s
  /// `_reminderRow`), the Jalali date, the title, then the two action
  /// buttons on the line below.
  Widget _scheduleRow(ScheduleItem item) {
    final overdue = isOverdue(item, DateTime.now());
    final busy = _busyIds.contains(item.id);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                key: overdue ? const Key('schedule-overdue-marker') : null,
                width: AppSpacing.sm,
                height: AppSpacing.sm,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: overdue ? AppColors.rust : Colors.transparent,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                formatJalali(item.scheduledAt),
                style: AppTypography.label.copyWith(
                  color: overdue ? AppColors.rust : AppColors.inkMuted,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  item.title,
                  style: AppTypography.body.copyWith(color: AppColors.ink),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              SizedBox(
                height: AppSpacing.targetMin,
                child: OutlinedButton(
                  onPressed: busy ? null : () => _complete(item),
                  child: const Text(AppStrings.schedulesCompleteAction),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              SizedBox(
                height: AppSpacing.targetMin,
                child: TextButton(
                  onPressed: busy ? null : () => _confirmCancel(item),
                  child: const Text(AppStrings.schedulesCancelAction),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The add-reminder bottom-sheet body. Kept in this file (a private widget)
/// per the brief; its own state holds the draft title / kind / date and the
/// inline validation error.
final class _AddReminderForm extends StatefulWidget {
  const _AddReminderForm({required this.controller, required this.flockId});

  final ScheduleController controller;
  final FlockId flockId;

  @override
  State<_AddReminderForm> createState() => _AddReminderFormState();
}

final class _AddReminderFormState extends State<_AddReminderForm> {
  final _titleController = TextEditingController();
  ScheduleKind _kind = ScheduleKind.health;
  DateTime _date = DateTime.now().add(const Duration(days: 1));
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    // TODO(plan-008): Flutter's Material showDatePicker has no Jalali calendar; the
    // farmer still picks on a Gregorian grid. Proper fix is a Jalali picker
    // (package or custom on jalali_date_service). Deferred — see plan 008 maintenance notes.
    final picked = await showDatePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      initialDate: _date,
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _submit() async {
    setState(() => _busy = true);
    try {
      await widget.controller.add(
        ScheduleDraft(
          flockId: widget.flockId,
          kind: _kind,
          title: _titleController.text,
          scheduledAt:
              DateTime(_date.year, _date.month, _date.day).toUtc(),
        ),
      );
      if (mounted) Navigator.of(context).pop();
    } on ArgumentError catch (error) {
      if (mounted) {
        setState(() {
          _error = error.message?.toString() ??
              AppStrings.errorScheduleTitleRequired;
          _busy = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppStrings.schedulesAddSheetTitle,
              style: AppTypography.title.copyWith(color: AppColors.ink),
            ),
            const SizedBox(height: AppSpacing.lg),
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: AppStrings.schedulesAddTitleLabel,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            _kindSelector(),
            const SizedBox(height: AppSpacing.md),
            OutlinedButton(
              onPressed: _pickDate,
              child: Text(
                '${AppStrings.schedulesAddDateLabel}: ${formatJalali(_date)}',
              ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.md),
                child: Text(
                  _error!,
                  style: AppTypography.body.copyWith(color: AppColors.rust),
                ),
              ),
            const SizedBox(height: AppSpacing.lg),
            PrimaryAction(
              label: AppStrings.schedulesAddSubmitAction,
              icon: Icons.add,
              onPressed: _submit,
              busy: _busy,
            ),
          ],
        ),
      ),
    );
  }

  Widget _kindSelector() {
    return SegmentedButton<ScheduleKind>(
      showSelectedIcon: false,
      multiSelectionEnabled: false,
      style: SegmentedButton.styleFrom(
        minimumSize: const Size.fromHeight(AppSpacing.targetSecondary),
        textStyle: AppTypography.label,
      ),
      segments: const [
        ButtonSegment(
          value: ScheduleKind.health,
          label: Text(AppStrings.schedulesKindHealth),
        ),
        ButtonSegment(
          value: ScheduleKind.medication,
          label: Text(AppStrings.schedulesKindMedication),
        ),
        ButtonSegment(
          value: ScheduleKind.payment,
          label: Text(AppStrings.schedulesKindPayment),
        ),
        ButtonSegment(
          value: ScheduleKind.custom,
          label: Text(AppStrings.schedulesKindCustom),
        ),
      ],
      selected: {_kind},
      onSelectionChanged: (selection) =>
          setState(() => _kind = selection.first),
    );
  }
}
