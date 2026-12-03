import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/database/app_database.dart' as db;
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/features/finance/application/finance_controller.dart';
import 'package:poultryfarm/features/finance/data/finance_repository.dart';
import 'package:poultryfarm/features/finance/domain/finance_models.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';

import '../../../support/database.dart';

void main() {
  late db.AppDatabase database;
  late FinanceController controller;
  const flockId = FlockId('flock-1');

  setUp(() async {
    database = newTestDatabase();
    addTearDown(database.close);
    controller = FinanceController(DriftFinanceRepository(database));
    await seedActiveFlock(database);
  });

  FinancialEntryDraft picked(DateTime date, {DateTime? due}) =>
      FinancialEntryDraft(
        flockId: flockId,
        category: 'فروش',
        amount: const MoneyRial(100),
        direction: FinanceDirection.income,
        entryDate: date,
        dueDate: due,
        settlement: const DealSettlement(paid: MoneyRial(100)),
      );

  // A Jalali pick is local midnight. On a UTC+3:30 host that is the previous
  // UTC day; on a UTC host `utcDayKey` and `calendarDay` agree, so these pass
  // without a RED there (the pure dealDay tests carry it).
  test('an entry picked at local midnight produces a document on the same '
      'calendar day', () async {
    await controller.saveFinancialEntry(
      picked(DateTime(2026, 1, 10), due: DateTime(2026, 1, 20)),
    );
    final entry = await database.select(database.financialEntries).getSingle();
    expect(entry.entryDate.toUtc(), DateTime.utc(2026, 1, 10));
    expect(entry.dueDate!.toUtc(), DateTime.utc(2026, 1, 20));
    final doc = await database.select(database.settlements).getSingle();
    expect(doc.settledOn.toUtc(), DateTime.utc(2026, 1, 10));
  });

  test('saveAll applies calendarDay to every draft', () async {
    await controller.saveAllFinancialEntries([
      picked(DateTime(2026, 1, 10)),
      picked(DateTime(2026, 1, 11)),
    ]);
    final days = (await database.select(database.financialEntries).get())
        .map((e) => e.entryDate.toUtc())
        .toSet();
    expect(days, {DateTime.utc(2026, 1, 10), DateTime.utc(2026, 1, 11)});
  });

  test('an update picked at local midnight lands on the picked day',
      () async {
    await controller.saveFinancialEntry(picked(DateTime(2026, 1, 10)));
    final id = (await database.select(database.financialEntries).getSingle()).id;
    await controller.updateFinancialEntry(id, picked(DateTime(2026, 1, 12)));
    final doc = await database.select(database.settlements).getSingle();
    expect(doc.settledOn.toUtc(), DateTime.utc(2026, 1, 12));
  });

  test('a draft whose dates already are day keys passes through untouched',
      () async {
    final repository = _Capture();
    final draft = picked(DateTime.utc(2026, 1, 10));
    await FinanceController(repository).saveFinancialEntry(draft);
    expect(repository.saved, same(draft));
  });
}

final class _Capture implements FinanceRepository {
  FinancialEntryDraft? saved;

  @override
  Future<void> save(FinancialEntryDraft draft) async => saved = draft;

  @override
  Future<void> saveAll(List<FinancialEntryDraft> drafts) async {}

  @override
  Future<void> update(String id, FinancialEntryDraft draft) async {}

  @override
  Stream<FinanceSummary> watchSummary(
    FlockId flockId, {
    DateTime? start,
    DateTime? end,
  }) => const Stream.empty();

  @override
  Stream<List<FinancialEntry>> watchEntries(FlockId flockId) =>
      const Stream.empty();

  @override
  Future<void> delete(String id) async {}
}
