import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/database/app_database.dart' as db;
import 'package:poultryfarm/features/finance/application/counterparty_controller.dart';
import 'package:poultryfarm/features/finance/data/counterparty_repository.dart';
import 'package:poultryfarm/features/finance/domain/settlement_models.dart';

import '../../../support/database.dart';

void main() {
  late db.AppDatabase database;
  late CounterpartyController controller;

  setUp(() {
    database = newTestDatabase();
    addTearDown(database.close);
    controller = CounterpartyController(DriftCounterpartyRepository(database));
  });

  test('trims the name and turns a blank phone into null', () async {
    final created = await controller.create(
      const CounterpartyDraft(name: '  علی  ', phone: '   ', note: ' '),
    );
    expect(created.name, 'علی');
    expect(created.phone, isNull);
    expect(created.note, isNull);

    await controller.update(
      created.id,
      const CounterpartyDraft(name: ' رضا ', phone: ' 0912 '),
    );
    final stored = (await controller.watchAll().first).single;
    expect(stored.name, 'رضا');
    expect(stored.phone, '0912');
  });
}
