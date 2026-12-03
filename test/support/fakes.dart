import 'dart:async';

import 'package:poultryfarm/core/security/biometric_service.dart';
import 'package:poultryfarm/core/security/key_store.dart';
import 'package:poultryfarm/core/messages.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/features/farms/domain/farm_models.dart';
import 'package:poultryfarm/features/finance/data/counterparty_repository.dart';
import 'package:poultryfarm/features/finance/data/settlement_repository.dart';
import 'package:poultryfarm/features/finance/domain/finance_models.dart';
import 'package:poultryfarm/features/finance/domain/settlement_models.dart';
import 'package:poultryfarm/features/flocks/data/flock_repository.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';
import 'package:poultryfarm/features/sales/data/sales_repository.dart';
import 'package:poultryfarm/features/sales/data/stock_repository.dart';
import 'package:poultryfarm/features/sales/domain/sale_models.dart';

/// In-memory [SecureKeyStore] for tests. Values live only for the test.
final class FakeKeyStore implements SecureKeyStore {
  final _values = <String, String>{};

  @override
  Future<void> delete(String key) async => _values.remove(key);

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> write(String key, String value) async {
    _values[key] = value;
  }
}

/// Fake [BiometricService] with independent flags for whether the device
/// reports biometric hardware ([available]) and whether a prompt succeeds
/// ([authenticateSucceeds]).
final class FakeBiometricService implements BiometricService {
  FakeBiometricService({
    this.available = false,
    this.authenticateSucceeds = false,
  });

  final bool available;
  final bool authenticateSucceeds;

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<bool> authenticate(String localizedReason) async =>
      authenticateSucceeds;
}

/// In-memory [StockRepository] with settable figures. [setSold] pushes a new
/// value to every open [watchSoldBirds] stream.
final class FakeStockRepository implements StockRepository {
  FakeStockRepository({this.live = 0, this.sold = 0});

  int live;
  int sold;
  final _soldChanges = StreamController<int>.broadcast();

  void setSold(int value) {
    sold = value;
    _soldChanges.add(value);
  }

  @override
  Future<int> liveBirds(FlockId flockId) async => live;

  @override
  Future<int> soldBirds(FlockId flockId) async => sold;

  @override
  Stream<int> watchSoldBirds(FlockId flockId) async* {
    yield sold;
    yield* _soldChanges.stream;
  }
}

/// In-memory [SalesRepository] that records every call. Set [error] to make
/// the next write throw it.
final class FakeSalesRepository implements SalesRepository {
  FakeSalesRepository({List<Sale>? sales, List<FinancialEntry>? adoptable})
    : sales = sales ?? <Sale>[],
      adoptable = adoptable ?? <FinancialEntry>[];

  final List<Sale> sales;
  final List<FinancialEntry> adoptable;
  final created = <SaleDraft>[];
  final updated = <(String, SaleDraft)>[];
  final deleted = <String>[];
  Object? error;
  final _changes = StreamController<List<Sale>>.broadcast();
  var _nextId = 1;

  void _maybeThrow() {
    final pending = error;
    if (pending != null) throw pending;
  }

  @override
  Future<Sale> create(SaleDraft draft) async {
    _maybeThrow();
    created.add(draft);
    final sale = Sale(
      id: 'sale-${_nextId++}',
      flockId: draft.flockId,
      date: draft.date,
      birds: draft.birds,
      totalWeightKg: draft.totalWeightKg,
      totalAmount: draft.totalAmount,
      financialEntryId: draft.adoptEntryId ?? 'entry-${_nextId++}',
      entryAdopted: draft.adoptEntryId != null,
      note: draft.note,
    );
    sales.insert(0, sale);
    _changes.add(List.of(sales));
    return sale;
  }

  @override
  Future<void> update(String saleId, SaleDraft draft) async {
    _maybeThrow();
    updated.add((saleId, draft));
  }

  @override
  Future<void> delete(String saleId) async {
    _maybeThrow();
    deleted.add(saleId);
    sales.removeWhere((sale) => sale.id == saleId);
    _changes.add(List.of(sales));
  }

  @override
  Stream<List<Sale>> watchFor(FlockId flockId) async* {
    yield List.of(sales);
    yield* _changes.stream;
  }

  @override
  Future<List<Sale>> listFor(FlockId flockId) async => List.of(sales);

  @override
  Future<List<FinancialEntry>> adoptableIncomeFor(FlockId flockId) async =>
      List.of(adoptable);
}

/// In-memory [FlockRepository] for the close-out tests: the preview is set by
/// the test, and every [complete] call is recorded. Set [completeFuture] to
/// hold the call open, or [completeError] to make it throw.
final class FakeFlockRepository implements FlockRepository {
  FakeFlockRepository({
    this.preview,
    this.completeFuture,
    this.completeError,
    List<Flock>? flocks,
    Map<String, FlockCloseout>? closeouts,
  }) : flocks = flocks ?? <Flock>[],
       closeouts = closeouts ?? <String, FlockCloseout>{};

  CloseoutPreview? preview;
  final Future<void> Function()? completeFuture;
  Object? completeError;
  final List<Flock> flocks;
  final Map<String, FlockCloseout> closeouts;
  final completeCalls = <({FlockId flockId, DateTime closedAt})>[];

  @override
  Future<CloseoutPreview> closeoutPreview(FlockId flockId) async =>
      preview ?? (throw StateError('no preview set'));

  @override
  Future<void> complete(FlockId flockId, DateTime closedAt) async {
    completeCalls.add((flockId: flockId, closedAt: closedAt));
    final error = completeError;
    if (error != null) throw error;
    if (completeFuture != null) return completeFuture!();
  }

  @override
  Future<Flock?> activeFor(FarmId farmId) async => null;

  @override
  Stream<Flock?> watchActiveFor(FarmId farmId) => Stream.value(null);

  @override
  Future<Flock> create(FlockDraft draft) async => throw UnimplementedError();

  @override
  Future<List<Flock>> historyFor(FarmId farmId) async => flocks;

  @override
  Future<Flock?> byId(FlockId id) async =>
      flocks.where((flock) => flock.id == id).firstOrNull;

  @override
  Stream<Flock?> watchById(FlockId id) => Stream.fromFuture(byId(id));

  @override
  Future<void> updateArrivalDate(FlockId flockId, DateTime arrivalDate) async {}

  @override
  Future<void> updateInitialBirds(FlockId flockId, int initialBirds) async {}

  @override
  Future<FlockCloseout?> closeoutFor(FlockId flockId) async =>
      closeouts[flockId.value];
}

/// In-memory [CounterpartyRepository]: the list, balances and the unreviewed
/// count are set by the test; every write is recorded. Streams are plain
/// controllers, never a Drift `.watch()`.
final class FakeCounterpartyRepository implements CounterpartyRepository {
  FakeCounterpartyRepository({
    List<Counterparty>? people,
    List<CounterpartyBalance>? balances,
    int unreviewed = 0,
  }) : people = people ?? <Counterparty>[],
       balances = balances ?? <CounterpartyBalance>[],
       unreviewedCount = unreviewed;

  final List<Counterparty> people;
  List<CounterpartyBalance> balances;
  int unreviewedCount;
  final created = <CounterpartyDraft>[];
  final updated = <(String, CounterpartyDraft)>[];
  final archivedCalls = <(String, bool)>[];
  final _changes = StreamController<void>.broadcast();
  var _nextId = 1;

  /// Pushes the current state to every open stream.
  void notify() => _changes.add(null);

  @override
  Stream<List<Counterparty>> watchAll({bool includeArchived = false}) async* {
    List<Counterparty> current() => [
      for (final person in people)
        if (includeArchived || !person.archived) person,
    ];
    yield current();
    await for (final _ in _changes.stream) {
      yield current();
    }
  }

  @override
  Future<Counterparty> create(CounterpartyDraft draft) async {
    if (draft.name.trim().isEmpty) {
      throw ArgumentError(CoreMessages.errorCounterpartyNameRequired);
    }
    created.add(draft);
    final person = Counterparty(
      id: 'cp-${_nextId++}',
      name: draft.name,
      phone: draft.phone,
      note: draft.note,
    );
    people.add(person);
    balances = [
      ...balances,
      CounterpartyBalance(
        counterparty: person,
        receivable: const MoneyRial(0),
        payable: const MoneyRial(0),
      ),
    ];
    _changes.add(null);
    return person;
  }

  @override
  Future<void> update(String id, CounterpartyDraft draft) async {
    if (draft.name.trim().isEmpty) {
      throw ArgumentError(CoreMessages.errorCounterpartyNameRequired);
    }
    updated.add((id, draft));
  }

  @override
  Future<void> setArchived(String id, bool archived) async {
    archivedCalls.add((id, archived));
    final index = people.indexWhere((person) => person.id == id);
    if (index >= 0) {
      final old = people[index];
      people[index] = Counterparty(
        id: old.id,
        name: old.name,
        phone: old.phone,
        note: old.note,
        archived: archived,
      );
      _changes.add(null);
    }
  }

  @override
  Stream<List<CounterpartyBalance>> watchBalances() async* {
    yield List.of(balances);
    await for (final _ in _changes.stream) {
      yield List.of(balances);
    }
  }

  @override
  Stream<int> watchUnreviewedDealCount() async* {
    yield unreviewedCount;
    await for (final _ in _changes.stream) {
      yield unreviewedCount;
    }
  }
}

/// In-memory [SettlementRepository] that records every call.
final class FakeSettlementRepository implements SettlementRepository {
  FakeSettlementRepository({
    List<Settlement>? settlements,
    List<OpenDeal>? openDeals,
  }) : settlements = settlements ?? <Settlement>[],
       openDeals = openDeals ?? <OpenDeal>[];

  final List<Settlement> settlements;
  List<OpenDeal> openDeals;
  final created = <SettlementDraft>[];
  final updated = <(String, SettlementDraft)>[];
  final deleted = <String>[];

  /// Runs after a successful [create] (lets a test change [openDeals] the way
  /// the real ledger would).
  void Function(SettlementDraft draft)? onCreate;
  final legacySettled = <(String, DealSettlement, DateTime?, DateTime?)>[];
  Object? error;
  final _changes = StreamController<void>.broadcast();
  var _nextId = 1;

  void _maybeThrow() {
    final pending = error;
    if (pending != null) throw pending;
  }

  @override
  Future<Settlement> create(SettlementDraft draft) async {
    _maybeThrow();
    created.add(draft);
    final settlement = Settlement(
      id: 'st-${_nextId++}',
      direction: draft.direction,
      counterpartyId: draft.counterpartyId,
      date: draft.date,
      amount: draft.amount,
      method: draft.method,
      note: draft.note,
      allocations: [
        for (final share in draft.allocations)
          SettlementAllocation(entryId: share.entryId, amount: share.amount),
      ],
    );
    settlements.add(settlement);
    onCreate?.call(draft);
    _changes.add(null);
    return settlement;
  }

  @override
  Future<void> update(String settlementId, SettlementDraft draft) async {
    _maybeThrow();
    updated.add((settlementId, draft));
  }

  @override
  Future<void> delete(String settlementId) async {
    _maybeThrow();
    deleted.add(settlementId);
    settlements.removeWhere((settlement) => settlement.id == settlementId);
    _changes.add(null);
  }

  @override
  Stream<List<Settlement>> watchFor(String counterpartyId) async* {
    List<Settlement> current() => [
      for (final settlement in settlements)
        if (settlement.counterpartyId == counterpartyId) settlement,
    ];
    yield current();
    await for (final _ in _changes.stream) {
      yield current();
    }
  }

  @override
  Future<List<OpenDeal>> openDealsFor(
    String counterpartyId,
    SettlementDirection direction, {
    String? includingSettlementId,
  }) async => [
    for (final deal in openDeals)
      if (deal.entry.direction == direction.entryDirection) deal,
  ];

  @override
  Future<void> settleLegacyEntry(
    String entryId,
    DealSettlement settlement, {
    DateTime? paidOn,
    DateTime? dueDate,
  }) async {
    _maybeThrow();
    legacySettled.add((entryId, settlement, paidOn, dueDate));
  }
}
