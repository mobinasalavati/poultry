import 'dart:async';

import 'package:poultryfarm/core/security/biometric_service.dart';
import 'package:poultryfarm/core/security/key_store.dart';
import 'package:poultryfarm/features/finance/domain/finance_models.dart';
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
