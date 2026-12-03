import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/money/money.dart';
import '../core/units/farm_units.dart';
import '../features/daily_logs/presentation/daily_log_screen.dart';
import '../features/farms/domain/farm_models.dart';
import '../features/dashboard/application/dashboard_controller.dart';
import '../features/finance/application/counterparty_controller.dart';
import '../features/finance/application/finance_controller.dart';
import '../features/finance/application/settlement_controller.dart';
import '../features/finance/domain/finance_models.dart';
import '../features/finance/presentation/finance_screen.dart';
import '../features/flocks/application/flock_controller.dart';
import '../features/flocks/presentation/flock_create_screen.dart';
import '../features/sales/application/sales_controller.dart';
import '../features/sales/presentation/sales_screen.dart';
import 'app_strings.dart';
import 'design/tokens.dart';

enum RecordEntryKind { dailyLog, expense, income, sale }

Future<RecordEntryKind?> showRecordEntryPicker(
  BuildContext context,
) => showModalBottomSheet<RecordEntryKind>(
  context: context,
  isScrollControlled: true,
  builder: (context) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(AppStrings.recordTitle, style: AppTypography.title),
          const SizedBox(height: AppSpacing.lg),
          for (final (kind, label, icon) in const [
            (RecordEntryKind.dailyLog, AppStrings.recordDaily, Icons.edit_note),
            (
              RecordEntryKind.expense,
              AppStrings.recordExpense,
              Icons.north_east,
            ),
            (RecordEntryKind.income, AppStrings.recordIncome, Icons.south_west),
            (RecordEntryKind.sale, AppStrings.recordSale, Icons.sell_outlined),
          ])
            ListTile(
              minVerticalPadding: AppSpacing.lg,
              leading: CircleAvatar(
                backgroundColor: AppColors.paper,
                foregroundColor: AppColors.pine,
                child: Icon(icon),
              ),
              title: Text(label, style: AppTypography.body),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.pop(context, kind),
            ),
        ],
      ),
    ),
  ),
);

/// Both home and the central action resolve [farmId]'s active flock at tap
/// time. The pushed form keeps that flock for its lifetime, even if the
/// current farm changes while it is open.
Future<void> openRecordEntry(
  BuildContext context, {
  required RecordEntryKind kind,
  required FarmId farmId,
  required String farmName,
  required DashboardController controller,
  required CurrencyUnit currencyUnit,
  required FeedUnit feedUnit,
  required WaterUnit waterUnit,
}) async {
  try {
    final flock = await controller.flockRepository.activeFor(farmId);
    if (!context.mounted) return;
    if (flock == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(AppStrings.dashboardEmptyHint)),
      );
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => FlockCreateScreen(
            controller: FlockController(
              controller.flockRepository,
              scheduleController: controller.scheduleController,
            ),
            farmId: farmId,
            contextLabel: AppStrings.farmContextLabel(farmName),
          ),
        ),
      );
      return;
    }
    if (kind == RecordEntryKind.dailyLog) {
      final metrics = await controller.dailyLogController
          .watchMetrics(flockId: flock.id, initialBirds: flock.initialBirds)
          .first;
      // The daily-log metrics know about mortality only; birds already sold
      // are no longer on the farm either.
      final sold = await controller.stockRepository.soldBirds(flock.id);
      if (!context.mounted) return;
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => DailyLogScreen(
            controller: controller.dailyLogController,
            flockId: flock.id,
            currentLiveBirds: math.max(0, metrics.liveBirds - sold),
            date: DateTime.now(),
            contextLabel: AppStrings.farmContextLabel(farmName, flock.name),
            feedUnit: feedUnit,
            waterUnit: waterUnit,
          ),
        ),
      );
    } else if (kind == RecordEntryKind.sale) {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => SalesScreen(
            controller: SalesController(
              controller.salesRepository,
              controller.stockRepository,
            ),
            counterparties: CounterpartyController(
              controller.counterpartyRepository,
            ),
            settlements: SettlementController(controller.settlementRepository),
            flockId: flock.id,
            contextLabel: AppStrings.farmContextLabel(farmName, flock.name),
            currencyUnit: currencyUnit,
            initialBirds: flock.initialBirds,
            date: DateTime.now(),
          ),
        ),
      );
    } else {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => FinanceScreen(
            controller: FinanceController(controller.financeRepository),
            counterparties: CounterpartyController(
              controller.counterpartyRepository,
            ),
            settlements: SettlementController(controller.settlementRepository),
            flockId: flock.id,
            date: DateTime.now(),
            currencyUnit: currencyUnit,
            contextLabel: AppStrings.farmContextLabel(farmName, flock.name),
            initialDirection: kind == RecordEntryKind.income
                ? FinanceDirection.income
                : FinanceDirection.expense,
          ),
        ),
      );
    }
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(AppStrings.dashboardFetchError)),
      );
    }
  }
}
