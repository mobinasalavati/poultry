import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart' as db;
import '../../../core/date/day_key.dart';
import '../../../core/messages.dart';
import '../../../core/money/money.dart';
import '../../finance/data/finance_repository.dart'
    show financialEntryFromRow;
import '../../finance/domain/finance_models.dart';
import '../../flocks/domain/flock_models.dart';
import '../domain/sale_models.dart';
import '../domain/sale_validators.dart';
import 'stock_ledger.dart';

abstract interface class SalesRepository {
  /// Records a sale and its income entry in one transaction.
  Future<Sale> create(SaleDraft draft);

  /// Rewrites a sale and its income entry together. The flock of a sale never
  /// changes (`draft.flockId` and `draft.adoptEntryId` are ignored). On a
  /// completed flock only the amount and note may change.
  Future<void> update(String saleId, SaleDraft draft);

  /// Removes a sale and, unless it adopted an existing one, its income entry.
  Future<void> delete(String saleId);

  /// A flock's sales, newest first (date, then creation time).
  Stream<List<Sale>> watchFor(FlockId flockId);

  Future<List<Sale>> listFor(FlockId flockId);

  /// Income entries of the flock that no sale owns — candidates for a sale to
  /// adopt (income that was typed in by hand before sales existed).
  Future<List<FinancialEntry>> adoptableIncomeFor(FlockId flockId);
}

final class DriftSalesRepository implements SalesRepository {
  DriftSalesRepository(this.database, {Uuid? uuid, DateTime Function()? now})
    : _uuid = uuid ?? const Uuid(),
      _now = now ?? DateTime.now;

  final db.AppDatabase database;
  final Uuid _uuid;
  final DateTime Function() _now;

  DateTime get _today => calendarDay(_now());

  @override
  Future<Sale> create(SaleDraft draft) {
    return database.transaction(() async {
      final flock = await _requireFlock(draft.flockId.value);
      if (flock.status != 'active') {
        throw StateError(CoreMessages.errorSaleFlockNotActive);
      }

      db.FinancialEntry? adopted;
      var effective = draft;
      final adoptId = draft.adoptEntryId;
      if (adoptId != null) {
        adopted = await _adoptableEntry(flock.id, adoptId);
        effective = SaleDraft(
          flockId: draft.flockId,
          date: draft.date,
          birds: draft.birds,
          totalWeightKg: draft.totalWeightKg,
          totalAmount: MoneyRial(adopted.amountRial),
          note: draft.note,
        );
      }
      _validate(effective, flock);

      final now = _now().toUtc();
      final saleId = _uuid.v4();
      final entryId = adopted?.id ?? _uuid.v4();
      final day = utcDayKey(effective.date);

      if (adopted == null) {
        await database
            .into(database.financialEntries)
            .insert(
              db.FinancialEntriesCompanion.insert(
                id: entryId,
                flockId: flock.id,
                category: saleIncomeCategory,
                amountRial: effective.totalAmount.value,
                direction: FinanceDirection.income.name,
                entryDate: day,
                paymentMethod: PaymentMethod.cash.name,
                note: Value(_blankToNull(effective.note)),
                createdAt: now,
              ),
            );
      }
      await database
          .into(database.flockSales)
          .insert(
            db.FlockSalesCompanion.insert(
              id: saleId,
              flockId: flock.id,
              saleDate: day,
              birds: effective.birds,
              totalWeightKg: Value(effective.totalWeightKg),
              totalAmountRial: effective.totalAmount.value,
              financialEntryId: entryId,
              entryAdopted: Value(adopted != null),
              note: Value(_blankToNull(effective.note)),
              createdAt: now,
              updatedAt: now,
            ),
          );
      await ensureStockNotNegative(database, flock.id);

      return Sale(
        id: saleId,
        flockId: draft.flockId,
        date: day,
        birds: effective.birds,
        totalWeightKg: effective.totalWeightKg,
        totalAmount: effective.totalAmount,
        financialEntryId: entryId,
        entryAdopted: adopted != null,
        note: _blankToNull(effective.note),
      );
    });
  }

  @override
  Future<void> update(String saleId, SaleDraft draft) {
    return database.transaction(() async {
      final sale = await _requireSale(saleId);
      final flock = await _requireFlock(sale.flockId);
      final note = _blankToNull(draft.note);
      final newDay = utcDayKey(draft.date);
      final now = _now().toUtc();

      if (flock.status == 'active') {
        _validate(draft, flock);
      } else {
        final sameFacts =
            newDay == utcDayKey(sale.saleDate) &&
            draft.birds == sale.birds &&
            draft.totalWeightKg == sale.totalWeightKg;
        if (!sameFacts) {
          throw StateError(CoreMessages.errorSaleCompletedEditLimited);
        }
        if (draft.totalAmount.value <= 0) {
          throw ArgumentError(CoreMessages.errorSaleAmountInvalid);
        }
      }

      await (database.update(
        database.flockSales,
      )..where((row) => row.id.equals(saleId))).write(
        db.FlockSalesCompanion(
          saleDate: Value(newDay),
          birds: Value(draft.birds),
          totalWeightKg: Value(draft.totalWeightKg),
          totalAmountRial: Value(draft.totalAmount.value),
          note: Value(note),
          updatedAt: Value(now),
        ),
      );
      // An adopted entry keeps its own date and note; only its amount follows
      // the sale. An owned entry mirrors the whole sale.
      await (database.update(
        database.financialEntries,
      )..where((row) => row.id.equals(sale.financialEntryId))).write(
        sale.entryAdopted
            ? db.FinancialEntriesCompanion(
                amountRial: Value(draft.totalAmount.value),
              )
            : db.FinancialEntriesCompanion(
                amountRial: Value(draft.totalAmount.value),
                entryDate: Value(newDay),
                note: Value(note),
              ),
      );
      await ensureStockNotNegative(database, sale.flockId);
    });
  }

  @override
  Future<void> delete(String saleId) {
    return database.transaction(() async {
      final sale = await _requireSale(saleId);
      final flock = await _requireFlock(sale.flockId);
      if (flock.status != 'active') {
        throw StateError(CoreMessages.errorSaleFlockNotActive);
      }
      await (database.delete(
        database.flockSales,
      )..where((row) => row.id.equals(saleId))).go();
      if (!sale.entryAdopted) {
        await (database.delete(
          database.financialEntries,
        )..where((row) => row.id.equals(sale.financialEntryId))).go();
      }
    });
  }

  @override
  Stream<List<Sale>> watchFor(FlockId flockId) {
    return _query(flockId).watch().map(_toSales);
  }

  @override
  Future<List<Sale>> listFor(FlockId flockId) async {
    return _toSales(await _query(flockId).get());
  }

  @override
  Future<List<FinancialEntry>> adoptableIncomeFor(FlockId flockId) async {
    final rows =
        await (database.select(database.financialEntries)
              ..where(
                (entry) =>
                    entry.flockId.equals(flockId.value) &
                    entry.direction.equals(FinanceDirection.income.name) &
                    entry.id.isNotInQuery(
                      database.selectOnly(database.flockSales)
                        ..addColumns([database.flockSales.financialEntryId]),
                    ),
              )
              ..orderBy([
                (entry) => OrderingTerm.desc(entry.entryDate),
                (entry) => OrderingTerm.desc(entry.createdAt),
              ]))
            .get();
    return rows.map(financialEntryFromRow).toList(growable: false);
  }

  SimpleSelectStatement<db.$FlockSalesTable, db.FlockSale> _query(
    FlockId flockId,
  ) {
    return database.select(database.flockSales)
      ..where((row) => row.flockId.equals(flockId.value))
      ..orderBy([
        (row) => OrderingTerm.desc(row.saleDate),
        (row) => OrderingTerm.desc(row.createdAt),
      ]);
  }

  List<Sale> _toSales(List<db.FlockSale> rows) =>
      rows.map(_saleFromRow).toList(growable: false);

  Sale _saleFromRow(db.FlockSale row) => Sale(
    id: row.id,
    flockId: FlockId(row.flockId),
    date: row.saleDate.toUtc(),
    birds: row.birds,
    totalWeightKg: row.totalWeightKg,
    totalAmount: MoneyRial(row.totalAmountRial),
    financialEntryId: row.financialEntryId,
    entryAdopted: row.entryAdopted,
    note: row.note,
  );

  void _validate(SaleDraft draft, db.Flock flock) {
    final result = validateSaleDraft(
      draft,
      arrivalDate: flock.arrivalDate,
      today: _today,
    );
    if (!result.isValid) throw ArgumentError(result.errors.first);
  }

  Future<db.Flock> _requireFlock(String flockId) async {
    final flock = await (database.select(
      database.flocks,
    )..where((row) => row.id.equals(flockId))).getSingleOrNull();
    if (flock == null) throw StateError(CoreMessages.errorFlockNotFound);
    return flock;
  }

  Future<db.FlockSale> _requireSale(String saleId) async {
    final sale = await (database.select(
      database.flockSales,
    )..where((row) => row.id.equals(saleId))).getSingleOrNull();
    if (sale == null) throw StateError(CoreMessages.errorSaleNotFound);
    return sale;
  }

  Future<db.FinancialEntry> _adoptableEntry(
    String flockId,
    String entryId,
  ) async {
    final entry = await (database.select(
      database.financialEntries,
    )..where((row) => row.id.equals(entryId))).getSingleOrNull();
    final linked = await (database.select(
      database.flockSales,
    )..where((row) => row.financialEntryId.equals(entryId))).getSingleOrNull();
    if (entry == null ||
        linked != null ||
        entry.flockId != flockId ||
        entry.direction != FinanceDirection.income.name) {
      throw StateError(CoreMessages.errorSaleAdoptInvalid);
    }
    return entry;
  }

  String? _blankToNull(String? text) {
    final trimmed = text?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }
}
