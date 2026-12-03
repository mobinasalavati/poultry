import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/database/app_database.dart' as db;
import 'package:poultryfarm/core/messages.dart';
import 'package:poultryfarm/features/finance/data/counterparty_repository.dart';
import 'package:poultryfarm/features/finance/domain/finance_models.dart';
import 'package:poultryfarm/features/finance/domain/settlement_models.dart';

import '../../../support/database.dart';
import '../../../support/ledger_seed.dart';

void main() {
  late db.AppDatabase database;
  late DriftCounterpartyRepository repository;
  late String flockId;

  setUp(() async {
    database = newTestDatabase();
    addTearDown(database.close);
    repository = DriftCounterpartyRepository(database);
    flockId = await seedActiveFlock(database);
  });

  Future<Counterparty> person(String name) =>
      repository.create(CounterpartyDraft(name: name));

  test('creates, renames and archives a counterparty and keeps the row',
      () async {
    final created = await repository.create(
      const CounterpartyDraft(name: 'علی', phone: '0912', note: 'عمده'),
    );
    expect(created.name, 'علی');
    expect(created.archived, isFalse);

    await repository.update(
      created.id,
      const CounterpartyDraft(name: 'علی رضایی'),
    );
    var all = await repository.watchAll().first;
    expect(all.single.name, 'علی رضایی');
    expect(all.single.phone, isNull);

    await repository.setArchived(created.id, true);
    expect(await repository.watchAll().first, isEmpty);
    all = await repository.watchAll(includeArchived: true).first;
    expect(all.single.archived, isTrue);
    expect(await database.select(database.counterparties).get(), hasLength(1));
  });

  test('a blank name is rejected', () async {
    await expectLater(
      repository.create(const CounterpartyDraft(name: '   ')),
      throwsA(
        isA<ArgumentError>().having(
          (e) => e.message,
          'message',
          CoreMessages.errorCounterpartyNameRequired,
        ),
      ),
    );
    expect(await database.select(database.counterparties).get(), isEmpty);
  });

  test('two counterparties may share a name', () async {
    await person('علی');
    await person('علی');
    expect(await repository.watchAll().first, hasLength(2));
  });

  test('archived counterparties leave the default list but stay with '
      'includeArchived', () async {
    final a = await person('الف');
    await person('ب');
    await repository.setArchived(a.id, true);
    expect((await repository.watchAll().first).map((c) => c.name), ['ب']);
    expect(
      (await repository.watchAll(includeArchived: true).first).map(
        (c) => c.name,
      ),
      ['الف', 'ب'],
    );
  });

  test('watchBalances sums only tracked deals: 100 sale, 30 received → '
      'receivable 70', () async {
    final c = await person('علی');
    final deal = await seedDeal(
      database,
      flockId: flockId,
      amountRial: 100,
      counterpartyId: c.id,
    );
    await seedAllocation(database, entryId: deal, amountRial: 30);
    final balance = (await repository.watchBalances().first).single;
    expect(balance.counterparty.id, c.id);
    expect(balance.receivable.value, 70);
    expect(balance.payable.value, 0);
  });

  test('an unreviewed deal never appears in a balance', () async {
    final c = await person('علی');
    await seedDeal(
      database,
      flockId: flockId,
      amountRial: 100,
      counterpartyId: c.id,
      state: EntrySettlementState.unreviewed,
    );
    final balance = (await repository.watchBalances().first).single;
    expect(balance.receivable.value, 0);
    expect(balance.payable.value, 0);
  });

  test('receivable and payable are kept apart for one person', () async {
    final c = await person('علی');
    await seedDeal(
      database,
      flockId: flockId,
      amountRial: 100,
      counterpartyId: c.id,
    );
    await seedDeal(
      database,
      flockId: flockId,
      amountRial: 40,
      direction: FinanceDirection.expense,
      counterpartyId: c.id,
    );
    final balance = (await repository.watchBalances().first).single;
    expect(balance.receivable.value, 100);
    expect(balance.payable.value, 40);
  });

  test('an archived counterparty with a balance stays in the balance list; '
      'one without does not', () async {
    final owing = await person('بدهکار');
    final clear = await person('تسویه');
    await seedDeal(
      database,
      flockId: flockId,
      amountRial: 100,
      counterpartyId: owing.id,
    );
    await repository.setArchived(owing.id, true);
    await repository.setArchived(clear.id, true);
    final names = (await repository.watchBalances().first).map(
      (b) => b.counterparty.name,
    );
    expect(names, ['بدهکار']);
  });

  test('the unreviewed count counts unreviewed entries and drops when one is '
      'set to tracked directly in the table', () async {
    final a = await seedDeal(
      database,
      flockId: flockId,
      state: EntrySettlementState.unreviewed,
    );
    await seedDeal(
      database,
      flockId: flockId,
      state: EntrySettlementState.unreviewed,
    );
    await seedDeal(database, flockId: flockId);
    expect(await repository.watchUnreviewedDealCount().first, 2);

    await (database.update(database.financialEntries)
          ..where((row) => row.id.equals(a)))
        .write(
      db.FinancialEntriesCompanion(
        settlementState: Value(EntrySettlementState.tracked.name),
      ),
    );
    expect(await repository.watchUnreviewedDealCount().first, 1);
  });
}
