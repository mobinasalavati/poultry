import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app_strings.dart';
import 'package:poultryfarm/app/record_entry.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/core/units/farm_units.dart';
import 'package:poultryfarm/features/daily_logs/application/daily_log_controller.dart';
import 'package:poultryfarm/features/daily_logs/data/daily_log_repository.dart';
import 'package:poultryfarm/features/daily_logs/domain/daily_log_models.dart';
import 'package:poultryfarm/features/daily_logs/presentation/daily_log_screen.dart';
import 'package:poultryfarm/features/dashboard/application/dashboard_controller.dart';
import 'package:poultryfarm/features/farms/domain/farm_models.dart';
import 'package:poultryfarm/features/finance/data/finance_repository.dart';
import 'package:poultryfarm/features/finance/domain/finance_models.dart';
import 'package:poultryfarm/features/flocks/data/flock_repository.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';
import 'package:poultryfarm/features/flocks/presentation/flock_create_screen.dart';
import 'package:poultryfarm/features/sales/presentation/sales_screen.dart';
import 'package:poultryfarm/features/schedules/data/schedule_repository.dart';
import 'package:poultryfarm/features/schedules/domain/schedule_models.dart';
import '../support/fakes.dart';

void main() {
  for (final choice in {
    AppStrings.recordDaily: RecordEntryKind.dailyLog,
    AppStrings.recordExpense: RecordEntryKind.expense,
    AppStrings.recordIncome: RecordEntryKind.income,
    AppStrings.recordSale: RecordEntryKind.sale,
  }.entries) {
    testWidgets('record picker returns ${choice.value}', (tester) async {
      RecordEntryKind? result;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  result = await showRecordEntryPicker(context);
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(choice.key));
      await tester.pumpAndSettle();
      expect(result, choice.value);
    });
  }
  testWidgets('dismissing the picker does not choose an entry', (tester) async {
    RecordEntryKind? result;
    var completed = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await showRecordEntryPicker(context);
                completed = true;
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(completed, isTrue);
    expect(result, isNull);
  });
  group('openRecordEntry is scoped to the given farm', () {
    const farmA = FarmId('farm-a');
    const farmB = FarmId('farm-b');

    Future<void> open(
      WidgetTester tester,
      _Flocks flocks,
      FarmId farmId, {
      RecordEntryKind kind = RecordEntryKind.dailyLog,
    }) async {
      final controller = DashboardController(
      stockRepository: FakeStockRepository(),
      salesRepository: FakeSalesRepository(),
      counterpartyRepository: FakeCounterpartyRepository(),
      settlementRepository: FakeSettlementRepository(),
        flockRepository: flocks,
        dailyLogController: DailyLogController(_Logs()),
        financeRepository: _Finance(),
        scheduleRepository: _Schedules(),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => openRecordEntry(
                  farmName: 'مرغداری آزمون',
                  context,
                  kind: kind,
                  farmId: farmId,
                  controller: controller,
                  currencyUnit: CurrencyUnit.toman,
                  feedUnit: FeedUnit.kilogram,
                  waterUnit: WaterUnit.liter,
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    Flock flockOf(FarmId farm, String id) => Flock(
      farmId: farm,
      id: FlockId(id),
      name: id,
      initialBirds: 100,
      arrivalDate: DateTime.utc(2026, 1, 1),
      status: FlockStatus.active,
    );

    testWidgets('farm B opens the daily log of its own flock, not farm A', (
      tester,
    ) async {
      final flocks = _Flocks({
        farmA: flockOf(farmA, 'flock-a'),
        farmB: flockOf(farmB, 'flock-b'),
      });
      await open(tester, flocks, farmB);

      final screen = tester.widget<DailyLogScreen>(find.byType(DailyLogScreen));
      expect(screen.flockId, const FlockId('flock-b'));
      expect(screen.contextLabel, 'مرغداری آزمون · flock-b');
    });

    testWidgets('the sale kind opens the sales screen of that farm flock', (
      tester,
    ) async {
      final flocks = _Flocks({
        farmA: flockOf(farmA, 'flock-a'),
        farmB: flockOf(farmB, 'flock-b'),
      });
      await open(tester, flocks, farmB, kind: RecordEntryKind.sale);

      final screen = tester.widget<SalesScreen>(find.byType(SalesScreen));
      expect(screen.flockId, const FlockId('flock-b'));
      expect(screen.contextLabel, 'مرغداری آزمون · flock-b');
      expect(screen.initialBirds, 100);
    });

    testWidgets('a farm without an active flock opens flock creation whose '
        'saved flock belongs to that farm', (tester) async {
      final flocks = _Flocks({farmA: flockOf(farmA, 'flock-a')});
      await open(tester, flocks, farmB);

      expect(find.byType(FlockCreateScreen), findsOneWidget);
      expect(find.text('مرغداری آزمون'), findsOneWidget);
      await tester.enterText(find.byType(TextField).at(0), 'گله تازه');
      await tester.enterText(find.byType(TextField).at(1), '500');
      await tester.tap(find.widgetWithText(FilledButton, 'ایجاد گله'));
      await tester.pumpAndSettle();

      expect(flocks.created.single.farmId, farmB);
    });
  });
}

final class _Flocks implements FlockRepository {
  _Flocks(this.byFarm);

  final Map<FarmId, Flock> byFarm;
  final created = <FlockDraft>[];

  @override
  Future<Flock?> activeFor(FarmId farmId) async => byFarm[farmId];
  @override
  Stream<Flock?> watchActiveFor(FarmId farmId) => Stream.value(byFarm[farmId]);
  @override
  Future<List<Flock>> historyFor(FarmId farmId) async => const [];
  @override
  Future<Flock?> byId(FlockId id) async => null;
  @override
  Stream<Flock?> watchById(FlockId id) => Stream.value(null);
  @override
  Future<Flock> create(FlockDraft draft) async {
    created.add(draft);
    return Flock(
      farmId: draft.farmId,
      id: const FlockId('new'),
      name: draft.name,
      initialBirds: draft.initialBirds,
      arrivalDate: draft.arrivalDate ?? DateTime.utc(2026, 1, 1),
      status: FlockStatus.active,
    );
  }

  @override
  Future<void> complete(FlockId flockId, DateTime closedAt) async {}
  @override
  Future<CloseoutPreview> closeoutPreview(FlockId flockId) async =>
      throw UnimplementedError();
  @override
  Future<void> updateArrivalDate(FlockId flockId, DateTime arrivalDate) async {}
  @override
  Future<void> updateInitialBirds(FlockId flockId, int initialBirds) async {}
  @override
  Future<FlockCloseout?> closeoutFor(FlockId flockId) async => null;
}

final class _Logs implements DailyLogRepository {
  @override
  Future<DailyLog?> forDate(FlockId flockId, DateTime date) async => null;
  @override
  Future<void> upsert(DailyLogDraft draft) async {}
  @override
  Stream<List<DailyLog>> watch(
    FlockId flockId, {
    DateTime? start,
    DateTime? end,
  }) => Stream.value(const []);
}

final class _Finance implements FinanceRepository {
  @override
  Future<void> save(FinancialEntryDraft draft) async {}
  @override
  Future<void> saveAll(List<FinancialEntryDraft> drafts) async {}
  @override
  Future<void> update(String id, FinancialEntryDraft draft) async {}
  @override
  Stream<FinanceSummary> watchSummary(
    FlockId flockId, {
    DateTime? start,
    DateTime? end,
  }) => Stream.value(
    const FinanceSummary(
      totalExpenses: MoneyRial(0),
      totalIncome: MoneyRial(0),
    ),
  );
  @override
  Stream<List<FinancialEntry>> watchEntries(FlockId flockId) =>
      Stream.value(const []);
  @override
  Future<void> delete(String id) async {}
}

final class _Schedules implements ScheduleRepository {
  @override
  Future<ScheduleItem> save(ScheduleDraft draft) async =>
      throw UnimplementedError();
  @override
  Stream<List<ScheduleItem>> watchActive(FlockId flockId) =>
      Stream.value(const []);
  @override
  Future<void> complete(ScheduleItemId id) async {}
  @override
  Future<void> cancel(ScheduleItemId id) async {}
}
