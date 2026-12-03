import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart' as db;
import '../../../core/messages.dart';
import '../../../core/money/money.dart';
import '../domain/settlement_models.dart';

abstract interface class CounterpartyRepository {
  /// Active counterparties by name; with [includeArchived] the archived ones
  /// too (so a name can still be shown on an old row).
  Stream<List<Counterparty>> watchAll({bool includeArchived = false});

  Future<Counterparty> create(CounterpartyDraft draft);

  Future<void> update(String id, CounterpartyDraft draft);

  Future<void> setArchived(String id, bool archived);

  /// Every active counterparty, plus archived ones that still have a balance.
  /// Only tracked deals count; unreviewed entries never do.
  Stream<List<CounterpartyBalance>> watchBalances();

  /// How many entries are still `unreviewed` (outside every balance).
  Stream<int> watchUnreviewedDealCount();
}

final class DriftCounterpartyRepository implements CounterpartyRepository {
  DriftCounterpartyRepository(
    this.database, {
    Uuid? uuid,
    DateTime Function()? now,
  })  : _uuid = uuid ?? const Uuid(),
        _now = now ?? DateTime.now;

  final db.AppDatabase database;
  final Uuid _uuid;
  final DateTime Function() _now;

  @override
  Stream<List<Counterparty>> watchAll({bool includeArchived = false}) {
    final query = database.select(database.counterparties);
    if (!includeArchived) {
      query.where((row) => row.status.equals('active'));
    }
    return query.watch().map((rows) {
      final list = rows.map(_toDomain).toList()
        ..sort((a, b) => a.name.compareTo(b.name));
      return list;
    });
  }

  @override
  Future<Counterparty> create(CounterpartyDraft draft) async {
    final name = _requireName(draft);
    final id = _uuid.v4();
    final now = _now().toUtc();
    await database.into(database.counterparties).insert(
          db.CounterpartiesCompanion.insert(
            id: id,
            name: name,
            phone: Value(draft.phone),
            note: Value(draft.note),
            status: 'active',
            createdAt: now,
            updatedAt: now,
          ),
        );
    return Counterparty(
      id: id,
      name: name,
      phone: draft.phone,
      note: draft.note,
    );
  }

  @override
  Future<void> update(String id, CounterpartyDraft draft) async {
    final name = _requireName(draft);
    final changed = await (database.update(database.counterparties)
          ..where((row) => row.id.equals(id)))
        .write(
      db.CounterpartiesCompanion(
        name: Value(name),
        phone: Value(draft.phone),
        note: Value(draft.note),
        updatedAt: Value(_now().toUtc()),
      ),
    );
    if (changed == 0) throw StateError(CoreMessages.errorCounterpartyNotFound);
  }

  @override
  Future<void> setArchived(String id, bool archived) async {
    final changed = await (database.update(database.counterparties)
          ..where((row) => row.id.equals(id)))
        .write(
      db.CounterpartiesCompanion(
        status: Value(archived ? 'archived' : 'active'),
        updatedAt: Value(_now().toUtc()),
      ),
    );
    if (changed == 0) throw StateError(CoreMessages.errorCounterpartyNotFound);
  }

  @override
  Stream<List<CounterpartyBalance>> watchBalances() {
    return database
        .customSelect(
          'SELECT c.id AS id, c.name AS name, c.phone AS phone, '
          'c.note AS note, c.status AS status, '
          "COALESCE(SUM(CASE WHEN e.direction = 'income' "
          'THEN e.amount_rial - COALESCE(a.paid, 0) END), 0) AS receivable, '
          "COALESCE(SUM(CASE WHEN e.direction = 'expense' "
          'THEN e.amount_rial - COALESCE(a.paid, 0) END), 0) AS payable '
          'FROM counterparties c '
          'LEFT JOIN financial_entries e ON e.counterparty_id = c.id '
          "AND e.settlement_state = 'tracked' "
          'LEFT JOIN (SELECT financial_entry_id, SUM(amount_rial) AS paid '
          'FROM settlement_allocations GROUP BY financial_entry_id) a '
          'ON a.financial_entry_id = e.id '
          'GROUP BY c.id',
          readsFrom: {
            database.counterparties,
            database.financialEntries,
            database.settlementAllocations,
          },
        )
        .watch()
        .map((rows) {
      final balances = <CounterpartyBalance>[];
      for (final row in rows) {
        final receivable = row.read<int>('receivable');
        final payable = row.read<int>('payable');
        final archived = row.read<String>('status') == 'archived';
        if (archived && receivable == 0 && payable == 0) continue;
        balances.add(
          CounterpartyBalance(
            counterparty: Counterparty(
              id: row.read<String>('id'),
              name: row.read<String>('name'),
              phone: row.readNullable<String>('phone'),
              note: row.readNullable<String>('note'),
              archived: archived,
            ),
            receivable: MoneyRial(receivable),
            payable: MoneyRial(payable),
          ),
        );
      }
      balances.sort((a, b) => a.counterparty.name.compareTo(b.counterparty.name));
      return balances;
    });
  }

  @override
  Stream<int> watchUnreviewedDealCount() {
    return database
        .customSelect(
          'SELECT COUNT(*) AS c FROM financial_entries '
          "WHERE settlement_state = 'unreviewed'",
          readsFrom: {database.financialEntries},
        )
        .watchSingle()
        .map((row) => row.read<int>('c'));
  }

  String _requireName(CounterpartyDraft draft) {
    final name = draft.name.trim();
    if (name.isEmpty) {
      throw ArgumentError(CoreMessages.errorCounterpartyNameRequired);
    }
    return name;
  }

  Counterparty _toDomain(db.Counterparty row) => Counterparty(
        id: row.id,
        name: row.name,
        phone: row.phone,
        note: row.note,
        archived: row.status == 'archived',
      );
}
