import 'dart:async';

import 'package:poultryfarm/features/farms/application/farm_controller.dart';
import 'package:poultryfarm/features/farms/application/farm_selection_controller.dart';
import 'package:poultryfarm/features/farms/data/farm_repository.dart';
import 'package:poultryfarm/features/farms/data/farm_selection_store.dart';
import 'package:poultryfarm/features/farms/domain/farm_models.dart';
import 'package:poultryfarm/features/farms/domain/farm_overview.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';
import 'package:poultryfarm/features/daily_logs/domain/daily_log_models.dart';
import 'package:poultryfarm/features/finance/domain/finance_models.dart';
import 'package:poultryfarm/features/reports/data/all_farms_report_source.dart';
import 'package:poultryfarm/features/reports/domain/report_event_models.dart';
import 'package:poultryfarm/features/reports/domain/report_financial_models.dart';

/// An in-memory [FarmRepository] for widget/controller tests that must not
/// open a real Drift `.watch()` stream. [setFarms] pushes a new list to every
/// `watchAll` listener, so selection behaviour can be driven from a test.
final class FakeFarmRepository implements FarmRepository {
  FakeFarmRepository(List<Farm> farms) : _farms = List.of(farms);

  List<Farm> _farms;
  final _changes = StreamController<List<Farm>>.broadcast();

  List<Farm> get farms => List.unmodifiable(_farms);

  void setFarms(List<Farm> farms) {
    _farms = List.of(farms);
    _changes.add(farms);
  }

  @override
  Future<List<Farm>> all() async => farms;

  @override
  Stream<List<Farm>> watchAll() async* {
    yield farms;
    yield* _changes.stream;
  }

  @override
  Future<Farm?> byId(FarmId id) async =>
      _farms.where((farm) => farm.id == id).firstOrNull;

  @override
  Future<String?> notificationLabelForFlock(FlockId flockId) async => null;

  @override
  Future<Farm> create(FarmDraft draft) => throw UnimplementedError();

  @override
  Future<void> archive(FarmId id) => throw UnimplementedError();

  @override
  Future<void> delete(FarmId id) => throw UnimplementedError();

  @override
  Future<void> reactivate(FarmId id) => throw UnimplementedError();

  @override
  Future<void> update(FarmId id, {String? name, FarmKind? kind}) =>
      throw UnimplementedError();

  @override
  Stream<List<FarmOverview>> watchOverviews() => Stream.value([
    for (final farm in farms)
      FarmOverview(
        farm: farm,
        activeFlock: null,
        liveBirds: null,
        flockCount: 0,
      ),
  ]);
}

/// A [FarmSelectionStore] that keeps the stored id in memory.
final class FakeFarmSelectionStore implements FarmSelectionStore {
  FakeFarmSelectionStore([this.stored]);

  FarmId? stored;

  @override
  Future<FarmId?> read() async => stored;

  @override
  Future<void> write(FarmId? id) async => stored = id;
}

/// An [AllFarmsReportSource] with fixed rows.
final class FakeAllFarmsReportSource implements AllFarmsReportSource {
  FakeAllFarmsReportSource({
    this.entries = const [],
    this.logs = const [],
    this.allocations = const [],
    this.flockFarms = const [],
    this.sales = const [],
    this.medicationsDone = const [],
    this.closeouts = const [],
  });

  final List<FinancialEntry> entries;
  final List<DailyLog> logs;
  final List<ReportFlockFarm> flockFarms;
  final List<ReportSale> sales;
  final List<ReportMedicationDone> medicationsDone;
  final List<ReportCloseout> closeouts;

  /// The shares a new [watchAllocations] stream starts with.
  List<ReportAllocation> allocations;
  final _allocationUpdates =
      StreamController<List<ReportAllocation>>.broadcast();
  var _openAllocationStreams = 0;

  /// Pushes [allocations] to every open [watchAllocations] stream.
  void setAllocations(List<ReportAllocation> allocations) {
    this.allocations = allocations;
    _allocationUpdates.add(allocations);
  }

  /// True while a [watchAllocations] stream is being listened to.
  bool get hasAllocationListener => _openAllocationStreams > 0;

  @override
  Stream<List<FinancialEntry>> watchEntries() => Stream.value(entries);

  @override
  Stream<List<DailyLog>> watchLogs() => Stream.value(logs);

  @override
  Stream<List<ReportAllocation>> watchAllocations() {
    late final StreamController<List<ReportAllocation>> controller;
    StreamSubscription<List<ReportAllocation>>? updates;
    controller = StreamController<List<ReportAllocation>>(
      onListen: () {
        _openAllocationStreams++;
        controller.add(allocations);
        updates = _allocationUpdates.stream.listen(controller.add);
      },
      onCancel: () async {
        _openAllocationStreams--;
        await updates?.cancel();
      },
    );
    return controller.stream;
  }

  @override
  Stream<List<ReportFlockFarm>> watchFlockFarms() => Stream.value(flockFarms);

  @override
  Stream<List<ReportSale>> watchSales() => Stream.value(sales);

  @override
  Stream<List<ReportMedicationDone>> watchMedicationsDone() =>
      Stream.value(medicationsDone);

  @override
  Stream<List<ReportCloseout>> watchCloseouts() => Stream.value(closeouts);
}

Farm fakeFarm(
  String id, {
  String? name,
  FarmKind kind = FarmKind.owned,
  FarmStatus status = FarmStatus.active,
}) => Farm(
  id: FarmId(id),
  name: name ?? 'مرغداری $id',
  kind: kind,
  status: status,
);

/// A [FarmController] over [FakeFarmRepository] for screens that only pass it
/// on (mutations throw).
FarmController fakeFarmController([List<Farm>? farms]) =>
    FarmController(FakeFarmRepository(farms ?? [fakeFarm('farm-1')]));

/// An unstarted [FarmSelectionController] over fakes; call `start()` inside
/// `tester.runAsync` when a test needs a current farm.
FarmSelectionController fakeSelection([List<Farm>? farms]) =>
    FarmSelectionController(
      farms: FakeFarmRepository(farms ?? [fakeFarm('farm-1')]),
      store: FakeFarmSelectionStore(),
    );
